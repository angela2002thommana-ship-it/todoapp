import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/todo.dart';
import '../repositories/todo_repository.dart';
import '../services/pending_sync_storage.dart';
import '../utils/todo_utils.dart';

class TodoProvider extends ChangeNotifier {
  factory TodoProvider({
    required String userId,
    TodoRepository? repository,
    PendingSyncStorage? pendingSyncStorage,
    Duration reconnectBaseDelay = const Duration(seconds: 1),
    Duration retryBaseDelay = const Duration(milliseconds: 500),
  }) {
    return TodoProvider._internal(
      userId: userId,
      repository: repository ?? FirestoreTodoRepository.instance,
      pendingSyncStorage: pendingSyncStorage ?? PendingSyncStorage(),
      reconnectBaseDelay: reconnectBaseDelay,
      retryBaseDelay: retryBaseDelay,
    );
  }

  TodoProvider._internal({
    required this.userId,
    required this._repository,
    required this._pendingSyncStorage,
    required this._reconnectBaseDelay,
    required this._retryBaseDelay,
  }) {
    _initializeDynamicIslandBridge();
    unawaited(loadTodos());
  }
  TodoProvider.forTesting({
    required this.userId,
    List<Todo> initialTodos = const [],
    this._repository,
    this._pendingSyncStorage,
    this._reconnectBaseDelay = Duration.zero,
    this._retryBaseDelay = Duration.zero,
  }) : _isLoading = false {
    _todos.addAll(initialTodos.map(_copyTodo));
    _updateTimerTicker();
  }

  final String userId;
  final TodoRepository? _repository;
  final PendingSyncStorage? _pendingSyncStorage;
  final Duration _reconnectBaseDelay;
  final Duration _retryBaseDelay;

  static const MethodChannel _dynamicIslandChannel = MethodChannel(
    'com.example.todoapp/dynamic_island',
  );

  final List<Todo> _todos = [];

  final Map<String, PendingSyncOperation> _pendingOperations = {};
  final Set<String> _failedSyncIds = {};

  StreamSubscription<List<Todo>>? _todosSubscription;
  Timer? _reconnectTimer;
  Timer? _timerTicker;

  bool _isLoading = true;
  bool _disposed = false;
  bool _hasRestoredPendingOperations = false;
  bool _hasInitialisedSortOrder = false;

  int _pendingWrites = 0;
  int _reconnectAttempts = 0;
  int _connectionGeneration = 0;

  Object? _lastSyncError;

  Future<void> _saveQueue = Future<void>.value();

  Todo? _lastTimerTodo;
  Map<String, String>? _pendingIslandAction;

  static const int _maxRetries = 3;
  static const int _maxReconnectDelayMultiplier = 32;

  List<Todo> get todos => List.unmodifiable(_todos.map(_copyTodo));

  bool get isLoading => _isLoading;

  bool get isSaving => _pendingWrites > 0;

  bool get hasSyncError => _lastSyncError != null;

  Object? get lastSyncError => _lastSyncError;

  int get failedSyncCount => _failedSyncIds.length;

  int get reconnectAttempts => _reconnectAttempts;

  bool get isReconnecting => _reconnectTimer != null;

  int get completed => _todos.where((todo) => todo.done).length;

  int get pending => _todos.where((todo) => !todo.done).length;

  int get pinned => _todos.where((todo) => todo.pinned).length;

  int get overdue {
    return _todos.where((todo) {
      return !todo.done &&
          todo.completionDate != null &&
          daysLeft(todo.completionDate!) < 0;
    }).length;
  }

  double get progress {
    if (_todos.isEmpty) return 0;
    return completed / _todos.length;
  }

  Todo? get runningTodo {
    for (final todo in _todos) {
      if (todo.isTimerRunning && !todo.done) {
        return todo;
      }
    }
    return null;
  }

  int get completedToday {
    final now = DateTime.now();

    return _todos.where((todo) {
      final date = todo.actualCompletionDate;

      return todo.done &&
          date != null &&
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }).length;
  }

  int get totalTrackedSeconds {
    return _todos.fold<int>(
      0,
      (total, todo) => total + todo.elapsedWorkSeconds,
    );
  }

  int get trackedMinutes => (totalTrackedSeconds / 60).round();

  String get dailyAchievementSummary {
    final finished = completedToday;
    final total = _todos.length;
    final time = _formatDuration(totalTrackedSeconds);

    if (total == 0) {
      return 'A fresh start! Add a task and begin your progress.';
    }

    if (finished == 0) {
      return 'You have tracked $time of focused work. '
          'Keep going — every small step counts!';
    }

    if (finished == 1) {
      return 'You completed 1 task today and tracked $time. '
          'A great step forward!';
    }

    return 'You completed $finished tasks today and tracked '
        '$time. You are making meaningful progress!';
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Todo _copyTodo(Todo todo) {
    return Todo.fromJson(todo.toJson());
  }

  List<Todo> _snapshot() {
    return _todos.map(_copyTodo).toList();
  }

  /// Gives legacy tasks a stable, unique manual order.
  ///
  /// Older Firestore documents do not have sortOrder, so they deserialize as
  /// zero. When duplicate positions are found, preserve a predictable
  /// chronological order and return the migrated tasks for cloud persistence.
  List<Todo> _normaliseSortOrders(List<Todo> source) {
    final positions = <int>{};
    final hasDuplicatePositions = source.any(
      (todo) => !positions.add(todo.sortOrder),
    );

    if (!hasDuplicatePositions) return source;

    final chronological = List<Todo>.of(source)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    return [
      for (var index = 0; index < chronological.length; index++)
        chronological[index].copyWith(sortOrder: index),
    ];
  }

  Todo? _findTodo(String id) {
    for (final todo in _todos) {
      if (todo.id == id) return todo;
    }
    return null;
  }

  void _initializeDynamicIslandBridge() {
    _dynamicIslandChannel.setMethodCallHandler(_handleDynamicIslandMethodCall);

    unawaited(_consumePendingIslandAction());
  }

  Future<dynamic> _handleDynamicIslandMethodCall(MethodCall call) async {
    if (call.method != 'onIslandAction') return null;

    final args = call.arguments;

    if (args is! Map) return null;

    final action = args['action']?.toString();
    final taskId = args['taskId']?.toString() ?? '';

    if (action == null || action.isEmpty) return null;

    await _executeIslandAction({'action': action, 'taskId': taskId});

    return null;
  }

  Future<void> _consumePendingIslandAction() async {
    if (_disposed) return;

    try {
      final result = await _dynamicIslandChannel
          .invokeMapMethod<dynamic, dynamic>('consumePendingIslandAction');

      if (result == null || _disposed) return;

      final action = result['action']?.toString();
      final taskId = result['taskId']?.toString() ?? '';

      if (action == null || action.isEmpty) return;

      await _executeIslandAction({'action': action, 'taskId': taskId});
    } on PlatformException catch (error) {
      debugPrint('Island action error: ${error.message}');
    } on MissingPluginException {
      // Native bridge not available.
    }
  }

  Future<void> _executeIslandAction(Map<String, String> data) async {
    if (_disposed) return;

    final action = data['action'];
    final taskId = data['taskId'] ?? '';

    final task = taskId.isNotEmpty
        ? _findTodo(taskId)
        : runningTodo ?? _lastTimerTodo;

    if (task == null && _isLoading) {
      _pendingIslandAction = data;
      return;
    }

    if (task == null) return;

    switch (action) {
      case 'pause':
        pauseTimer(task);
        break;
      case 'resume':
        resumeTimer(task);
        break;
      case 'reset':
        resetTimer(task);
        break;
      case 'complete':
        completeTodo(task);
        break;
    }
  }

  Future<void> _processPendingIslandAction() async {
    final action = _pendingIslandAction;

    if (action == null || _disposed) return;

    _pendingIslandAction = null;
    await _executeIslandAction(action);
  }

  bool _replaceTodo(Todo updatedTodo) {
    final index = _todos.indexWhere((todo) => todo.id == updatedTodo.id);

    if (index == -1) return false;

    _todos[index] = updatedTodo;
    return true;
  }

  // ------------------------------------------------------------
  // DYNAMIC ISLAND TIMER SYNCHRONIZATION
  // ------------------------------------------------------------

  void _updateTimerTicker() {
    if (_disposed) return;

    if (runningTodo != null) {
      _timerTicker ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (_disposed) return;

        final task = runningTodo;

        if (task == null) {
          _stopTimerTicker();
          unawaited(_syncDynamicIsland());
          return;
        }

        _lastTimerTodo = task;

        // Refresh Flutter widgets that display elapsedWorkSeconds.
        _notify();

        // Send the actual provider timer value to Android.
        unawaited(_syncDynamicIsland(task: task, isRunning: true));
      });
    } else {
      _stopTimerTicker();
    }
  }

  void _stopTimerTicker() {
    _timerTicker?.cancel();
    _timerTicker = null;
  }

  String _formatTimerForIsland(int seconds) {
    final safeSeconds = seconds < 0 ? 0 : seconds;

    final hours = safeSeconds ~/ 3600;
    final minutes = (safeSeconds % 3600) ~/ 60;
    final remainingSeconds = safeSeconds % 60;

    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Future<void> _syncDynamicIsland({Todo? task, bool? isRunning}) async {
    if (_disposed) return;

    final activeTask = task ?? runningTodo ?? _lastTimerTodo;
    final currentlyRunning = isRunning ?? (runningTodo != null);

    if (activeTask == null) {
      try {
        await _dynamicIslandChannel.invokeMethod<void>('updateOverlayState', {
          'taskId': '',
          'task': '',
          'timer': '00:00:00',
          'isRunning': false,
        });
      } on PlatformException catch (error) {
        debugPrint('Dynamic Island sync failed: ${error.message}');
      } on MissingPluginException {
        // Native synchronization is not available on this platform.
      } catch (error) {
        debugPrint('Dynamic Island sync error: $error');
      }

      return;
    }

    final timerText = _formatTimerForIsland(activeTask.elapsedWorkSeconds);

    try {
      await _dynamicIslandChannel.invokeMethod<void>('updateOverlayState', {
        // Essential: Android needs this ID to identify the correct task.
        'taskId': activeTask.id,
        'task': activeTask.title,
        'timer': timerText,
        'isRunning': currentlyRunning,
      });
    } on PlatformException catch (error) {
      debugPrint('Dynamic Island sync failed: ${error.message}');
    } on MissingPluginException {
      // Native synchronization is not available on this platform.
    } catch (error) {
      debugPrint('Dynamic Island sync error: $error');
    }
  }

  // ------------------------------------------------------------
  // PENDING OPERATION RESTORATION
  // ------------------------------------------------------------

  Future<void> _restorePendingOperations() async {
    if (_hasRestoredPendingOperations || _disposed) return;

    final storage = _pendingSyncStorage;

    if (storage == null) {
      _hasRestoredPendingOperations = true;
      return;
    }

    try {
      final operations = await storage.loadOperations(userId);

      if (_disposed) return;

      for (final operation in operations) {
        _pendingOperations[operation.todoId] = operation;
        _failedSyncIds.add(operation.todoId);

        if (operation.isDelete) {
          _todos.removeWhere((todo) => todo.id == operation.todoId);
        } else {
          final todo = operation.todo;

          if (todo != null) {
            final index = _todos.indexWhere(
              (item) => item.id == operation.todoId,
            );

            if (index == -1) {
              _todos.add(_copyTodo(todo));
            } else {
              _todos[index] = _copyTodo(todo);
            }
          }
        }
      }

      _hasRestoredPendingOperations = true;

      debugPrint(
        'Restored ${operations.length} pending sync operations '
        'for user $userId.',
      );

      _notify();
    } catch (error, stackTrace) {
      _lastSyncError = error;

      debugPrint('Failed to restore pending operations: $error');
      debugPrint('Stack trace: $stackTrace');

      _hasRestoredPendingOperations = true;
      _notify();
    }
  }

  // ------------------------------------------------------------
  // FIRESTORE CONNECTION
  // ------------------------------------------------------------

  Future<void> loadTodos() async {
    if (_disposed || _repository == null) return;

    _cancelReconnect();
    _reconnectAttempts = 0;

    _isLoading = true;
    _notify();

    await _restorePendingOperations();

    if (_disposed) return;

    await _connectToFirestore(waitForFirstSnapshot: true);
  }

  Future<void> reloadTodos() => loadTodos();

  Future<void> _connectToFirestore({bool waitForFirstSnapshot = false}) async {
    final repository = _repository;

    if (repository == null || _disposed) return;

    final generation = ++_connectionGeneration;

    final previousSubscription = _todosSubscription;
    _todosSubscription = null;

    await previousSubscription?.cancel();

    if (_disposed || generation != _connectionGeneration) return;

    final firstSnapshot = Completer<void>();

    void completeFirstSnapshot() {
      if (!firstSnapshot.isCompleted) {
        firstSnapshot.complete();
      }
    }

    try {
      final stream = repository.watchTodos(userId);

      final subscription = stream.listen(
        (cloudTodos) {
          if (_disposed || generation != _connectionGeneration) return;

          final cloudTasks = <String, Todo>{
            for (final todo in cloudTodos) todo.id: _copyTodo(todo),
          };

          for (final operation in _pendingOperations.values) {
            if (operation.isDelete) {
              cloudTasks.remove(operation.todoId);
            } else {
              final todo = operation.todo;

              if (todo != null) {
                cloudTasks[operation.todoId] = _copyTodo(todo);
              }
            }
          }

          final incomingTasks = cloudTasks.values.toList();
          final normalisedTasks = _hasInitialisedSortOrder
              ? incomingTasks
              : _normaliseSortOrders(incomingTasks);
          _hasInitialisedSortOrder = true;

          _todos
            ..clear()
            ..addAll(normalisedTasks);

          final correctedTasks = _correctLoadedTimers();

          // Persist migrated sortOrder values only on the initial snapshot.
          for (final todo in normalisedTasks) {
            final cloudTodo = cloudTasks[todo.id];
            if (cloudTodo == null || cloudTodo.sortOrder != todo.sortOrder) {
              _persistTodo(todo);
            }
          }

          _reconnectAttempts = 0;
          _cancelReconnect();

          if (_failedSyncIds.isEmpty) {
            _lastSyncError = null;
          }

          _isLoading = false;

          _updateTimerTicker();
          _notify();

          unawaited(_syncDynamicIsland());
          unawaited(_processPendingIslandAction());

          for (final todo in correctedTasks) {
            _persistTodo(todo);
          }

          completeFirstSnapshot();
        },
        onError: (Object error, StackTrace stackTrace) {
          if (_disposed || generation != _connectionGeneration) return;

          _handleStreamFailure(error, stackTrace, generation);
          completeFirstSnapshot();
        },
        onDone: () {
          if (_disposed || generation != _connectionGeneration) return;

          _handleStreamFailure(
            StateError('Firestore task stream was closed.'),
            StackTrace.current,
            generation,
          );

          completeFirstSnapshot();
        },
      );

      if (_disposed || generation != _connectionGeneration) {
        await subscription.cancel();
        completeFirstSnapshot();
        return;
      }

      _todosSubscription = subscription;
    } catch (error, stackTrace) {
      if (!_disposed && generation == _connectionGeneration) {
        _handleStreamFailure(error, stackTrace, generation);
      }

      completeFirstSnapshot();
    }

    if (waitForFirstSnapshot) {
      await firstSnapshot.future;
    }
  }

  void _handleStreamFailure(
    Object error,
    StackTrace stackTrace,
    int generation,
  ) {
    if (_disposed || generation != _connectionGeneration) return;

    _lastSyncError = error;
    _isLoading = false;

    debugPrint('Firestore stream error: $error');
    debugPrint('Stack trace: $stackTrace');

    final subscription = _todosSubscription;
    _todosSubscription = null;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    _notify();
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_disposed || _repository == null || _reconnectTimer != null) {
      return;
    }

    _reconnectAttempts++;

    final multiplier = _reconnectAttempts > 6
        ? _maxReconnectDelayMultiplier
        : 1 << (_reconnectAttempts - 1);

    final delay = Duration(
      milliseconds: _reconnectBaseDelay.inMilliseconds * multiplier,
    );

    debugPrint(
      'Firestore reconnect scheduled in ${delay.inMilliseconds} ms. '
      'Attempt: $_reconnectAttempts',
    );

    _reconnectTimer = Timer(delay, () {
      _reconnectTimer = null;

      if (_disposed) return;

      _isLoading = true;
      _notify();

      unawaited(_connectToFirestore());
    });

    _notify();
  }

  void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  // ------------------------------------------------------------
  // TIMER CALCULATIONS
  // ------------------------------------------------------------

  Todo _pauseTaskTimer(Todo task) {
    final startedAt = task.timerStartedAt;

    if (startedAt == null) return task;

    final elapsed = DateTime.now().difference(startedAt).inSeconds;

    return task.copyWith(
      trackedSeconds: task.trackedSeconds + (elapsed > 0 ? elapsed : 0),
      timerStartedAt: null,
    );
  }

  List<Todo> _correctLoadedTimers() {
    final correctedTasks = <Todo>[];

    for (var i = 0; i < _todos.length; i++) {
      final todo = _todos[i];

      if (todo.done && todo.timerStartedAt != null) {
        final correctedTodo = _pauseTaskTimer(todo);

        _todos[i] = correctedTodo;
        correctedTasks.add(correctedTodo);
      }
    }

    final runningTasks =
        _todos
            .where((todo) => !todo.done && todo.timerStartedAt != null)
            .toList()
          ..sort((a, b) => b.timerStartedAt!.compareTo(a.timerStartedAt!));

    for (var i = 1; i < runningTasks.length; i++) {
      final correctedTodo = _pauseTaskTimer(runningTasks[i]);

      _replaceTodo(correctedTodo);
      correctedTasks.add(correctedTodo);
    }

    return correctedTasks;
  }

  // ------------------------------------------------------------
  // FIRESTORE SAVE QUEUE AND RETRIES
  // ------------------------------------------------------------

  Future<void> _executeWithRetry(
    TodoRepository repository,
    PendingSyncOperation operation,
  ) async {
    for (var attempt = 0; attempt <= _maxRetries; attempt++) {
      try {
        if (operation.isDelete) {
          await repository.deleteTodo(userId, operation.todoId);
        } else {
          final todo = operation.todo;
          if (todo == null) return;

          await repository.saveTodo(userId, todo);
        }

        return;
      } catch (error) {
        if (attempt == _maxRetries) rethrow;

        final delayMilliseconds =
            _retryBaseDelay.inMilliseconds * (1 << attempt);

        debugPrint(
          'Sync attempt ${attempt + 1} failed for '
          '${operation.todoId}. Retrying in '
          '$delayMilliseconds ms. Error: $error',
        );

        await Future.delayed(Duration(milliseconds: delayMilliseconds));
      }
    }
  }

  Future<void> _scheduleSync(String todoId) {
    final repository = _repository;

    if (repository == null || _disposed) {
      return Future<void>.value();
    }

    _pendingWrites++;
    _notify();

    _saveQueue = _saveQueue.then((_) async {
      try {
        final operation = _pendingOperations[todoId];

        if (operation == null) return;

        await _executeWithRetry(repository, operation);

        if (identical(_pendingOperations[todoId], operation)) {
          final storage = _pendingSyncStorage;

          if (storage != null) {
            await storage.removeOperation(userId, todoId);
          }

          if (identical(_pendingOperations[todoId], operation)) {
            _pendingOperations.remove(todoId);
            _failedSyncIds.remove(todoId);
          } else {
            final latestOperation = _pendingOperations[todoId];

            if (storage != null && latestOperation != null) {
              await storage.saveOperation(userId, latestOperation);
            }
          }
        }

        if (_failedSyncIds.isEmpty) {
          _lastSyncError = null;
        }
      } catch (error, stackTrace) {
        if (_pendingOperations.containsKey(todoId)) {
          _failedSyncIds.add(todoId);
        }

        _lastSyncError = error;

        debugPrint('Firestore synchronization failed: $error');
        debugPrint('Stack trace: $stackTrace');
      } finally {
        _pendingWrites--;
        _notify();
      }
    });

    return _saveQueue;
  }

  Future<void> _persistTodo(Todo todo) async {
    if (_disposed || _repository == null) {
      return;
    }

    final snapshot = _copyTodo(todo);
    final operation = PendingSyncOperation.save(snapshot);

    _pendingOperations[todo.id] = operation;
    _failedSyncIds.remove(todo.id);

    final storage = _pendingSyncStorage;

    if (storage != null) {
      try {
        await storage.saveOperation(userId, operation);
      } catch (error, stackTrace) {
        _failedSyncIds.add(todo.id);
        _lastSyncError = error;

        debugPrint('Failed to store pending save locally: $error');
        debugPrint('Stack trace: $stackTrace');

        _notify();
        return;
      }
    }

    await _scheduleSync(todo.id);
  }

  Future<void> _deleteCloudTodo(String todoId) async {
    if (_disposed || _repository == null) {
      return;
    }

    final operation = PendingSyncOperation.delete(todoId);

    _pendingOperations[todoId] = operation;
    _failedSyncIds.remove(todoId);

    final storage = _pendingSyncStorage;

    if (storage != null) {
      try {
        await storage.saveOperation(userId, operation);
      } catch (error, stackTrace) {
        _failedSyncIds.add(todoId);
        _lastSyncError = error;

        debugPrint('Failed to store pending delete locally: $error');
        debugPrint('Stack trace: $stackTrace');

        _notify();
        return;
      }
    }

    await _scheduleSync(todoId);
  }

  Future<void> retryFailedSync() async {
    if (_disposed || _repository == null) return;

    final failedIds = _failedSyncIds.toList();

    if (failedIds.isEmpty) return;

    for (final id in failedIds) {
      _failedSyncIds.remove(id);
      await _scheduleSync(id);
    }
  }

  // ------------------------------------------------------------
  // GENERAL TODO OPERATIONS
  // ------------------------------------------------------------

  void refresh() {
    if (_disposed) return;

    _notify();

    for (final todo in _snapshot()) {
      _persistTodo(todo);
    }
  }

  void addTodo(Todo todo) {
    if (_disposed) return;

    if (_todos.any((item) => item.id == todo.id)) return;

    final nextOrder = _todos.isEmpty
        ? 0
        : _todos.map((item) => item.sortOrder).reduce((a, b) => a > b ? a : b) +
              1;

    // New tasks are appended to the end of the user's manual sequence.
    final newTodo = _copyTodo(todo.copyWith(sortOrder: nextOrder));

    _todos.add(newTodo);

    _notify();
    _persistTodo(newTodo);
  }

  /// Replaces the manual sequence using task IDs from the visible grid.
  ///
  /// Any task omitted by a caller is appended in its existing relative order,
  /// preventing accidental loss when a list is refreshed during a reorder.
  void reorderTodos(List<String> orderedIds) {
    if (_disposed || _todos.length < 2) return;

    final byId = {for (final todo in _todos) todo.id: todo};
    final reordered = <Todo>[];
    final includedIds = <String>{};

    for (final id in orderedIds) {
      final todo = byId[id];
      if (todo != null && includedIds.add(id)) {
        reordered.add(todo);
      }
    }

    for (final todo in _todos) {
      if (includedIds.add(todo.id)) {
        reordered.add(todo);
      }
    }

    var changed = false;
    final updated = <Todo>[];

    for (var index = 0; index < reordered.length; index++) {
      final todo = reordered[index];
      final next = todo.copyWith(sortOrder: index);
      updated.add(next);
      if (next.sortOrder != todo.sortOrder) changed = true;
    }

    if (!changed) return;

    _todos
      ..clear()
      ..addAll(updated);

    _notify();

    // Each task is queued through the existing offline/retry sync pipeline.
    for (final todo in updated) {
      unawaited(_persistTodo(todo));
    }
  }

  void updateTodo(Todo updatedTodo) {
    if (_disposed) return;

    final index = _todos.indexWhere((todo) => todo.id == updatedTodo.id);

    if (index == -1) return;

    // Editing task details must not reset its separately managed manual order.
    final updatedSnapshot = _copyTodo(
      updatedTodo.copyWith(sortOrder: _todos[index].sortOrder),
    );

    _todos[index] = updatedSnapshot;

    _updateTimerTicker();
    _notify();

    if (updatedSnapshot.isTimerRunning) {
      _lastTimerTodo = updatedSnapshot;
      unawaited(_syncDynamicIsland(task: updatedSnapshot, isRunning: true));
    }

    _persistTodo(updatedSnapshot);
  }

  // ------------------------------------------------------------
  // TIMER CONTROLS
  // ------------------------------------------------------------

  void startTimer(Todo todo) {
    if (_disposed) return;

    final task = _findTodo(todo.id);

    if (task == null || task.done || task.timerStartedAt != null) {
      return;
    }

    for (final other in List<Todo>.from(_todos)) {
      if (other.id != task.id && other.timerStartedAt != null) {
        final pausedTask = _pauseTaskTimer(other);

        _replaceTodo(pausedTask);
        _persistTodo(pausedTask);
      }
    }

    final updatedTask = task.copyWith(timerStartedAt: DateTime.now());

    _replaceTodo(updatedTask);
    _lastTimerTodo = updatedTask;

    _updateTimerTicker();
    _notify();

    unawaited(_syncDynamicIsland(task: updatedTask, isRunning: true));

    _persistTodo(updatedTask);
  }

  void pauseTimer(Todo todo) {
    if (_disposed) return;

    final task = _findTodo(todo.id);

    if (task == null || task.timerStartedAt == null) return;

    final updatedTask = _pauseTaskTimer(task);

    _replaceTodo(updatedTask);
    _lastTimerTodo = updatedTask;

    _updateTimerTicker();
    _notify();

    unawaited(_syncDynamicIsland(task: updatedTask, isRunning: false));

    _persistTodo(updatedTask);
  }

  void resumeTimer(Todo todo) {
    startTimer(todo);
  }

  void resetTimer(Todo todo) {
    if (_disposed) return;

    final task = _findTodo(todo.id);

    if (task == null) return;

    final updatedTask = task.copyWith(trackedSeconds: 0, timerStartedAt: null);

    _replaceTodo(updatedTask);
    _lastTimerTodo = updatedTask;

    _updateTimerTicker();
    _notify();

    unawaited(_syncDynamicIsland(task: updatedTask, isRunning: false));

    _persistTodo(updatedTask);
  }

  void completeTodo(Todo todo) {
    if (_disposed) return;

    final task = _findTodo(todo.id);

    if (task == null || task.done) return;

    final pausedTask = _pauseTaskTimer(task);

    final updatedTask = pausedTask.copyWith(
      done: true,
      actualCompletionDate: DateTime.now(),
    );

    _replaceTodo(updatedTask);
    _lastTimerTodo = updatedTask;

    _updateTimerTicker();
    _notify();

    unawaited(_syncDynamicIsland(task: updatedTask, isRunning: false));

    _persistTodo(updatedTask);
  }

  void toggleTodo(Todo todo) {
    if (_disposed) return;

    final task = _findTodo(todo.id);

    if (task == null) return;

    late final Todo updatedTask;

    if (!task.done) {
      final pausedTask = _pauseTaskTimer(task);

      updatedTask = pausedTask.copyWith(
        done: true,
        actualCompletionDate: DateTime.now(),
      );
    } else {
      updatedTask = task.copyWith(done: false, actualCompletionDate: null);
    }

    _replaceTodo(updatedTask);
    _lastTimerTodo = updatedTask;

    _updateTimerTicker();
    _notify();

    unawaited(_syncDynamicIsland(task: updatedTask, isRunning: false));

    _persistTodo(updatedTask);
  }

  // ------------------------------------------------------------
  // PIN AND IMPORTANT
  // ------------------------------------------------------------

  void togglePin(Todo todo) {
    if (_disposed) return;

    final task = _findTodo(todo.id);

    if (task == null) return;

    final updatedTask = task.copyWith(pinned: !task.pinned);

    _replaceTodo(updatedTask);

    _notify();
    _persistTodo(updatedTask);
  }

  void toggleImportant(Todo todo) {
    if (_disposed) return;

    final task = _findTodo(todo.id);

    if (task == null) return;

    final updatedTask = task.copyWith(important: !task.important);

    _replaceTodo(updatedTask);

    _notify();
    _persistTodo(updatedTask);
  }

  // ------------------------------------------------------------
  // DELETE AND RESTORE
  // ------------------------------------------------------------

  int deleteTodo(Todo todo) {
    if (_disposed) return -1;

    final index = _todos.indexWhere((item) => item.id == todo.id);

    if (index == -1) return -1;

    final deletedTodo = _todos.removeAt(index);

    if (_lastTimerTodo?.id == deletedTodo.id) {
      _lastTimerTodo = null;
    }

    _updateTimerTicker();
    _notify();

    unawaited(_syncDynamicIsland());
    unawaited(_deleteCloudTodo(todo.id));

    return index;
  }

  void restoreTodo(Todo todo, int index) {
    if (_disposed) return;

    if (_todos.any((item) => item.id == todo.id)) return;

    final safeIndex = index.clamp(0, _todos.length).toInt();
    final restoredTodo = _copyTodo(todo);

    _todos.insert(safeIndex, restoredTodo);

    _updateTimerTicker();
    _notify();
    unawaited(_syncDynamicIsland());

    if (_todos.length > 1) {
      reorderTodos(_todos.map((item) => item.id).toList());
    } else {
      _persistTodo(restoredTodo);
    }
  }

  // ------------------------------------------------------------
  // FORMATTING
  // ------------------------------------------------------------

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }

    return '${minutes}m';
  }

  // ------------------------------------------------------------
  // DISPOSE
  // ------------------------------------------------------------

  @override
  void dispose() {
    _disposed = true;

    _connectionGeneration++;

    _stopTimerTicker();
    _cancelReconnect();

    final subscription = _todosSubscription;
    _todosSubscription = null;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    super.dispose();
  }
}
