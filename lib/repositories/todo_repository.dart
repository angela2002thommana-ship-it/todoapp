import '../models/todo.dart';
import '../services/firestore_todo_service.dart';

abstract class TodoRepository {
  Future<List<Todo>> loadTodos(String userId);

  Stream<List<Todo>> watchTodos(String userId);

  Future<void> saveTodo(String userId, Todo todo);

  Future<void> saveTodos(String userId, List<Todo> todos);

  Future<void> deleteTodo(String userId, String todoId);
}

class FirestoreTodoRepository implements TodoRepository {
  FirestoreTodoRepository({FirestoreTodoService? firestoreService})
    : _firestoreService = firestoreService ?? FirestoreTodoService.instance;

  static final FirestoreTodoRepository instance = FirestoreTodoRepository();

  final FirestoreTodoService _firestoreService;

  @override
  Future<List<Todo>> loadTodos(String userId) {
    return _firestoreService.loadTodos(userId);
  }

  @override
  Stream<List<Todo>> watchTodos(String userId) {
    return _firestoreService.watchTodos(userId);
  }

  @override
  Future<void> saveTodo(String userId, Todo todo) {
    return _firestoreService.saveTodo(userId, todo);
  }

  @override
  Future<void> saveTodos(String userId, List<Todo> todos) {
    return _firestoreService.saveTodos(userId, todos);
  }

  @override
  Future<void> deleteTodo(String userId, String todoId) {
    return _firestoreService.deleteTodo(userId, todoId);
  }
}
