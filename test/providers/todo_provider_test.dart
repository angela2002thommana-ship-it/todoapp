import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:todoapp/services/pending_sync_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todoapp/models/todo.dart';
import 'package:todoapp/providers/todo_provider.dart';
import 'package:todoapp/repositories/todo_repository.dart';

Future<void> waitUntil(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final stopwatch = Stopwatch()..start();

  while (!condition()) {
    if (stopwatch.elapsed > timeout) {
      throw TimeoutException('Condition was not met within $timeout');
    }

    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  late TodoProvider provider;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    provider = TodoProvider.forTesting(userId: 'test-user');
  });
  tearDown(() {
    provider.dispose();
  });

  group('TodoProvider tests', () {
    test('initially contains no tasks', () {
      expect(provider.todos, isEmpty);
      expect(provider.isLoading, isFalse);
    });

    test('adds a new task', () {
      final todo = Todo(id: '1', title: 'Complete Flutter project');

      provider.addTodo(todo);

      expect(provider.todos.length, 1);
      expect(provider.todos.first.title, 'Complete Flutter project');
    });

    test('updates an existing task', () {
      final todo = Todo(id: '1', title: 'Original title');

      provider.addTodo(todo);

      final updatedTodo = todo.copyWith(title: 'Updated title');

      provider.updateTodo(updatedTodo);

      expect(provider.todos.first.title, 'Updated title');
    });

    test('deletes a task', () {
      final todo = Todo(id: '1', title: 'Delete this task');

      provider.addTodo(todo);
      provider.deleteTodo(todo);

      expect(provider.todos, isEmpty);
    });

    test('marks a task as completed', () {
      final todo = Todo(id: '1', title: 'Test completion');

      provider.addTodo(todo);
      provider.toggleTodo(todo);

      expect(provider.todos.first.done, isTrue);
    });

    test('toggles task importance', () {
      final todo = Todo(id: '1', title: 'Important task');

      provider.addTodo(todo);
      provider.toggleImportant(todo);

      expect(provider.todos.first.important, isTrue);
    });

    test('toggles task pin status', () {
      final todo = Todo(id: '1', title: 'Pinned task');

      provider.addTodo(todo);
      provider.togglePin(todo);

      expect(provider.todos.first.pinned, isTrue);
    });
  });

  group('Firestore reconnection tests', () {
    test('reconnects after a stream error', () async {
      final repository = FakeTodoRepository();

      final reconnectProvider = TodoProvider.forTesting(
        userId: 'test-user',
        repository: repository,
        reconnectBaseDelay: Duration.zero,
      );

      try {
        final loading = reconnectProvider.loadTodos();

        await waitUntil(() => repository.controllers.length == 1);

        repository.controllers[0].add([]);

        await loading;

        repository.controllers[0].addError(
          Exception('Simulated connection failure'),
        );

        await waitUntil(() => repository.controllers.length == 2);

        final recoveredTodo = Todo(id: '2', title: 'Recovered task');

        repository.controllers[1].add([recoveredTodo]);

        await waitUntil(() => reconnectProvider.todos.length == 1);

        expect(reconnectProvider.todos.first.title, 'Recovered task');

        expect(reconnectProvider.reconnectAttempts, 0);
      } finally {
        reconnectProvider.dispose();
        await repository.close();
      }
    });

    test('does not reconnect after provider is disposed', () async {
      final repository = FakeTodoRepository();

      final reconnectProvider = TodoProvider.forTesting(
        userId: 'test-user',
        repository: repository,
        reconnectBaseDelay: const Duration(milliseconds: 20),
      );

      final loading = reconnectProvider.loadTodos();

      await waitUntil(() => repository.controllers.length == 1);

      repository.controllers[0].add([]);

      await loading;

      repository.controllers[0].addError(
        Exception('Simulated connection failure'),
      );

      await waitUntil(() => reconnectProvider.isReconnecting);

      reconnectProvider.dispose();

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(repository.controllers.length, 1);

      await repository.close();
    });
  });

  group('Firestore retry tests', () {
    test('retries a failed task save', () async {
      final repository = FakeTodoRepository()..failSaveAttempts = 2;

      final retryProvider = TodoProvider.forTesting(
        userId: 'test-user',
        repository: repository,
      );

      try {
        final todo = Todo(id: 'save-1', title: 'Retry this save');

        retryProvider.addTodo(todo);

        await waitUntil(
          () =>
              repository.savedTodos.any((item) => item.id == 'save-1') &&
              !retryProvider.isSaving,
        );

        expect(repository.saveAttempts, 3);
        expect(retryProvider.failedSyncCount, 0);
        expect(retryProvider.hasSyncError, isFalse);
      } finally {
        retryProvider.dispose();
      }
    });

    test('retries a failed task deletion', () async {
      final repository = FakeTodoRepository();

      final retryProvider = TodoProvider.forTesting(
        userId: 'test-user',
        repository: repository,
      );

      try {
        final todo = Todo(id: 'delete-1', title: 'Delete after retry');

        retryProvider.addTodo(todo);

        await waitUntil(
          () =>
              repository.savedTodos.any((item) => item.id == 'delete-1') &&
              !retryProvider.isSaving,
        );

        repository.failDeleteAttempts = 2;

        retryProvider.deleteTodo(todo);

        await waitUntil(
          () =>
              repository.deletedTodoIds.contains('delete-1') &&
              !retryProvider.isSaving,
        );

        expect(repository.deleteAttempts, 3);
        expect(repository.deletedTodoIds, contains('delete-1'));
        expect(retryProvider.failedSyncCount, 0);
      } finally {
        retryProvider.dispose();
      }
    });

    test('eventually saves the latest task version', () async {
      final repository = FakeTodoRepository()..blockFirstSave = true;

      final retryProvider = TodoProvider.forTesting(
        userId: 'test-user',
        repository: repository,
      );

      try {
        final originalTodo = Todo(id: 'latest-1', title: 'Original version');

        retryProvider.addTodo(originalTodo);

        await repository.firstSaveStarted.future;

        final updatedTodo = originalTodo.copyWith(title: 'Latest version');

        retryProvider.updateTodo(updatedTodo);

        repository.releaseFirstSave.complete();

        await waitUntil(
          () =>
              repository.savedTodos.any(
                (item) =>
                    item.id == 'latest-1' && item.title == 'Latest version',
              ) &&
              !retryProvider.isSaving,
        );

        expect(retryProvider.todos.first.title, 'Latest version');

        expect(repository.savedTodos.last.title, 'Latest version');

        expect(retryProvider.failedSyncCount, 0);
      } finally {
        if (!repository.releaseFirstSave.isCompleted) {
          repository.releaseFirstSave.complete();
        }

        retryProvider.dispose();
      }
    });

    test('tracks failed saves and retries them manually', () async {
      final repository = FakeTodoRepository()..failSaveAttempts = 4;

      final retryProvider = TodoProvider.forTesting(
        userId: 'test-user',
        repository: repository,
      );

      try {
        final todo = Todo(id: 'manual-1', title: 'Manually retry this task');

        retryProvider.addTodo(todo);

        await waitUntil(
          () => retryProvider.failedSyncCount == 1 && !retryProvider.isSaving,
        );

        expect(retryProvider.hasSyncError, isTrue);
        expect(retryProvider.failedSyncCount, 1);

        repository.failSaveAttempts = repository.saveAttempts;

        await retryProvider.retryFailedSync();

        expect(repository.saveAttempts, 5);
        expect(retryProvider.failedSyncCount, 0);
        expect(retryProvider.hasSyncError, isFalse);

        expect(
          repository.savedTodos.any((item) => item.id == 'manual-1'),
          isTrue,
        );
      } finally {
        retryProvider.dispose();
      }
    });
  });

  group('Pending sync recovery tests', () {
    test('restores a pending save after provider recreation', () async {
      final repository = FakeTodoRepository()..failSaveAttempts = 4;
      final storage = PendingSyncStorage();

      final firstProvider = TodoProvider.forTesting(
        userId: 'test-user',
        repository: repository,
        pendingSyncStorage: storage,
        retryBaseDelay: Duration.zero,
      );

      final todo = Todo(id: 'recovery-save-1', title: 'Recover this task');

      firstProvider.addTodo(todo);

      await waitUntil(
        () => firstProvider.failedSyncCount == 1 && !firstProvider.isSaving,
      );

      firstProvider.dispose();

      final secondProvider = TodoProvider.forTesting(
        userId: 'test-user',
        repository: repository,
        pendingSyncStorage: storage,
      );

      try {
        final loading = secondProvider.loadTodos();

        await waitUntil(() => repository.controllers.isNotEmpty);

        repository.controllers.last.add([]);

        await loading;

        expect(secondProvider.todos.length, 1);
        expect(secondProvider.todos.first.id, 'recovery-save-1');
        expect(secondProvider.todos.first.title, 'Recover this task');
        expect(secondProvider.failedSyncCount, 1);
      } finally {
        secondProvider.dispose();
        await repository.close();
      }
    });

    test('restores a pending deletion after provider recreation', () async {
      final repository = FakeTodoRepository()..failDeleteAttempts = 4;
      final storage = PendingSyncStorage();

      final todo = Todo(
        id: 'recovery-delete-1',
        title: 'Task waiting for deletion',
      );

      final firstProvider = TodoProvider.forTesting(
        userId: 'test-user',
        initialTodos: [todo],
        repository: repository,
        pendingSyncStorage: storage,
        retryBaseDelay: Duration.zero,
      );

      firstProvider.deleteTodo(todo);

      await waitUntil(
        () => firstProvider.failedSyncCount == 1 && !firstProvider.isSaving,
      );

      firstProvider.dispose();

      final secondProvider = TodoProvider.forTesting(
        userId: 'test-user',
        repository: repository,
        pendingSyncStorage: storage,
      );

      try {
        final loading = secondProvider.loadTodos();

        await waitUntil(() => repository.controllers.isNotEmpty);

        // Firestore still contains the task, but its deletion
        // is waiting in local storage.
        repository.controllers.last.add([todo]);

        await loading;

        expect(secondProvider.todos, isEmpty);
        expect(secondProvider.failedSyncCount, 1);
      } finally {
        secondProvider.dispose();
        await repository.close();
      }
    });
  });
}

class FakeTodoRepository implements TodoRepository {
  final List<StreamController<List<Todo>>> controllers = [];

  final List<Todo> savedTodos = [];
  final List<String> deletedTodoIds = [];

  int saveAttempts = 0;
  int deleteAttempts = 0;

  int failSaveAttempts = 0;
  int failDeleteAttempts = 0;

  bool blockFirstSave = false;

  final Completer<void> firstSaveStarted = Completer<void>();
  final Completer<void> releaseFirstSave = Completer<void>();

  @override
  Stream<List<Todo>> watchTodos(String userId) {
    final controller = StreamController<List<Todo>>();

    controllers.add(controller);

    return controller.stream;
  }

  @override
  Future<List<Todo>> loadTodos(String userId) async {
    return [];
  }

  @override
  Future<void> saveTodo(String userId, Todo todo) async {
    saveAttempts++;

    if (blockFirstSave && saveAttempts == 1) {
      firstSaveStarted.complete();

      await releaseFirstSave.future;

      throw Exception('Simulated first save failure');
    }

    if (saveAttempts <= failSaveAttempts) {
      throw Exception('Simulated save failure');
    }

    savedTodos.add(todo);
  }

  @override
  Future<void> saveTodos(String userId, List<Todo> todos) async {}

  @override
  Future<void> deleteTodo(String userId, String todoId) async {
    deleteAttempts++;

    if (deleteAttempts <= failDeleteAttempts) {
      throw Exception('Simulated delete failure');
    }

    deletedTodoIds.add(todoId);
  }

  Future<void> close() async {
    for (final controller in controllers) {
      if (!controller.isClosed) {
        await controller.close();
      }
    }
  }
}
