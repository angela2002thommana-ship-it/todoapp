import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:todoapp/models/todo.dart';
import 'package:todoapp/services/pending_sync_storage.dart';

void main() {
  late PendingSyncStorage storage;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    storage = PendingSyncStorage();
  });

  Todo createTodo({String id = 'task-1', String title = 'Study Flutter'}) {
    return Todo(
      id: id,
      title: title,
      description: '',
      done: false,
      important: false,
      pinned: false,
      priority: Priority.none,
      category: Category.study,
      repeat: Repeat.none,
      subtasks: [],
      completionDate: null,
      actualCompletionDate: null,
      createdAt: DateTime(2026, 12, 2),
      estimatedMinutes: 30,
      colorIndex: 0,
      trackedSeconds: 0,
      timerStartedAt: null,
    );
  }

  test('stores and retrieves a pending save operation', () async {
    final todo = createTodo();

    await storage.saveOperation('user-1', PendingSyncOperation.save(todo));

    final operations = await storage.loadOperations('user-1');

    expect(operations.length, 1);
    expect(operations.first.todoId, 'task-1');
    expect(operations.first.isDelete, false);
    expect(operations.first.todo?.title, 'Study Flutter');
  });

  test('stores and retrieves a pending delete operation', () async {
    await storage.saveOperation(
      'user-1',
      PendingSyncOperation.delete('task-1'),
    );

    final operations = await storage.loadOperations('user-1');

    expect(operations.length, 1);
    expect(operations.first.todoId, 'task-1');
    expect(operations.first.isDelete, true);
    expect(operations.first.todo, isNull);
  });

  test('keeps only the latest operation for a task', () async {
    await storage.saveOperation(
      'user-1',
      PendingSyncOperation.save(createTodo(title: 'First title')),
    );

    await storage.saveOperation(
      'user-1',
      PendingSyncOperation.save(createTodo(title: 'Latest title')),
    );

    final operations = await storage.loadOperations('user-1');

    expect(operations.length, 1);
    expect(operations.first.todo?.title, 'Latest title');
  });

  test('a delete replaces a pending save for the same task', () async {
    await storage.saveOperation(
      'user-1',
      PendingSyncOperation.save(createTodo()),
    );

    await storage.saveOperation(
      'user-1',
      PendingSyncOperation.delete('task-1'),
    );

    final operations = await storage.loadOperations('user-1');

    expect(operations.length, 1);
    expect(operations.first.isDelete, true);
  });

  test('removes a completed operation', () async {
    await storage.saveOperation(
      'user-1',
      PendingSyncOperation.save(createTodo()),
    );

    await storage.removeOperation('user-1', 'task-1');

    final operations = await storage.loadOperations('user-1');

    expect(operations, isEmpty);
  });

  test('keeps different users queues separate', () async {
    await storage.saveOperation(
      'user-1',
      PendingSyncOperation.save(createTodo()),
    );

    final userOneOperations = await storage.loadOperations('user-1');
    final userTwoOperations = await storage.loadOperations('user-2');

    expect(userOneOperations.length, 1);
    expect(userTwoOperations, isEmpty);
  });

  test('preserves the queue across storage instances', () async {
    await storage.saveOperation(
      'user-1',
      PendingSyncOperation.save(createTodo()),
    );

    final newStorageInstance = PendingSyncStorage();

    final operations = await newStorageInstance.loadOperations('user-1');

    expect(operations.length, 1);
    expect(operations.first.todo?.title, 'Study Flutter');
  });

  test('clears all pending operations for one user', () async {
    await storage.saveOperation(
      'user-1',
      PendingSyncOperation.save(createTodo()),
    );

    await storage.saveOperation(
      'user-2',
      PendingSyncOperation.save(createTodo()),
    );

    await storage.clearOperations('user-1');

    expect(await storage.loadOperations('user-1'), isEmpty);
    expect(await storage.loadOperations('user-2'), hasLength(1));
  });
}
