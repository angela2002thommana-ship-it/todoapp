import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/todo.dart';

class PendingSyncOperation {
  final String todoId;
  final Todo? todo;
  final bool isDelete;

  const PendingSyncOperation({
    required this.todoId,
    this.todo,
    required this.isDelete,
  });

  factory PendingSyncOperation.save(Todo todo) {
    return PendingSyncOperation(todoId: todo.id, todo: todo, isDelete: false);
  }

  factory PendingSyncOperation.delete(String todoId) {
    return PendingSyncOperation(todoId: todoId, isDelete: true);
  }

  Map<String, dynamic> toJson() {
    return {'todoId': todoId, 'isDelete': isDelete, 'todo': todo?.toJson()};
  }

  factory PendingSyncOperation.fromJson(Map<String, dynamic> json) {
    final isDelete = json['isDelete'] as bool? ?? false;
    final todoData = json['todo'];

    return PendingSyncOperation(
      todoId: json['todoId'] as String,
      isDelete: isDelete,
      todo: todoData == null
          ? null
          : Todo.fromJson(Map<String, dynamic>.from(todoData as Map)),
    );
  }
}

class PendingSyncStorage {
  static const String _keyPrefix = 'pending_sync_operations_';

  Future<void> _writeQueue = Future<void>.value();

  String _getKey(String userId) {
    return '$_keyPrefix$userId';
  }

  Future<List<PendingSyncOperation>> loadOperations(String userId) async {
    await _writeQueue;

    final preferences = await SharedPreferences.getInstance();
    final storedData = preferences.getString(_getKey(userId));

    if (storedData == null || storedData.isEmpty) {
      return [];
    }

    final decodedData = jsonDecode(storedData);

    if (decodedData is! List) {
      throw const FormatException('Invalid pending sync queue format.');
    }

    return decodedData.map((item) {
      return PendingSyncOperation.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  Future<void> saveOperation(String userId, PendingSyncOperation operation) {
    return _enqueue(() async {
      final operations = await _loadOperationsInternal(userId);

      operations.removeWhere((item) => item.todoId == operation.todoId);

      operations.add(operation);

      await _saveOperationsInternal(userId, operations);
    });
  }

  Future<void> removeOperation(String userId, String todoId) {
    return _enqueue(() async {
      final operations = await _loadOperationsInternal(userId);

      operations.removeWhere((item) => item.todoId == todoId);

      await _saveOperationsInternal(userId, operations);
    });
  }

  Future<void> clearOperations(String userId) {
    return _enqueue(() async {
      final preferences = await SharedPreferences.getInstance();

      await preferences.remove(_getKey(userId));
    });
  }

  Future<List<PendingSyncOperation>> _loadOperationsInternal(
    String userId,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final storedData = preferences.getString(_getKey(userId));

    if (storedData == null || storedData.isEmpty) {
      return [];
    }

    final decodedData = jsonDecode(storedData);

    if (decodedData is! List) {
      throw const FormatException('Invalid pending sync queue format.');
    }

    return decodedData.map((item) {
      return PendingSyncOperation.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  Future<void> _saveOperationsInternal(
    String userId,
    List<PendingSyncOperation> operations,
  ) async {
    final preferences = await SharedPreferences.getInstance();

    if (operations.isEmpty) {
      await preferences.remove(_getKey(userId));
      return;
    }

    final encodedData = jsonEncode(
      operations.map((operation) => operation.toJson()).toList(),
    );

    await preferences.setString(_getKey(userId), encodedData);
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final operation = _writeQueue.catchError((_) {}).then((_) => action());

    _writeQueue = operation;

    return operation;
  }
}
