import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/todo.dart';

class FirestoreTodoService {
  FirestoreTodoService._();

  static final FirestoreTodoService instance = FirestoreTodoService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _todosCollection(String uid) {
    return _firestore.collection('users').doc(uid).collection('todos');
  }

  // New document ID: based only on the task's unique ID.
  // Changing the title will not change this document ID.
  String _documentIdFor(Todo todo) {
    final encodedId = base64Url
        .encode(utf8.encode(todo.id))
        .replaceAll('=', '');

    return 'todo_$encodedId';
  }

  // Previous document ID format, retained for migration.
  String _legacyDocumentIdFor(Todo todo) {
    var titleSlug = todo.title
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');

    if (titleSlug.isEmpty) {
      titleSlug = 'task';
    }

    if (titleSlug.length > 80) {
      titleSlug = titleSlug.substring(0, 80);
      titleSlug = titleSlug.replaceAll(RegExp(r'-+$'), '');
    }

    final uniqueSuffix = base64Url
        .encode(utf8.encode(todo.id))
        .replaceAll('=', '');

    return '$titleSlug--$uniqueSuffix';
  }

  Future<List<Todo>> loadTodos(String uid) async {
    final snapshot = await _todosCollection(uid).get();

    return snapshot.docs.map((document) {
      final data = document.data();

      return Todo.fromJson({...data, 'id': data['id'] ?? document.id});
    }).toList();
  }

  // Real-time task updates.
  Stream<List<Todo>> watchTodos(String uid) {
    return _todosCollection(uid).snapshots().map((snapshot) {
      return snapshot.docs.map((document) {
        final data = document.data();

        return Todo.fromJson({...data, 'id': data['id'] ?? document.id});
      }).toList();
    });
  }

  // Finds documents using the stored task ID.
  // Also checks the old document path for legacy records.
  Future<List<DocumentSnapshot<Map<String, dynamic>>>> _findTodoDocuments(
    CollectionReference<Map<String, dynamic>> collection,
    Todo todo,
  ) async {
    final matchingDocuments = await collection
        .where('id', isEqualTo: todo.id)
        .get();

    final documents = <DocumentSnapshot<Map<String, dynamic>>>[
      ...matchingDocuments.docs,
    ];

    final legacyReference = collection.doc(_legacyDocumentIdFor(todo));

    final legacyDocument = await legacyReference.get();

    if (legacyDocument.exists &&
        !documents.any((document) => document.id == legacyDocument.id)) {
      final legacyData = legacyDocument.data();

      final storedId = legacyData?['id'] ?? legacyDocument.id;

      if (storedId == todo.id) {
        documents.add(legacyDocument);
      }
    }

    return documents;
  }

  Future<void> saveTodo(String uid, Todo todo) async {
    final collection = _todosCollection(uid);

    final existingDocuments = await _findTodoDocuments(collection, todo);

    final newDocumentId = _documentIdFor(todo);

    final batch = _firestore.batch();

    var operationCount = 1;

    // Remove old documents for this task.
    // The stable document is kept and updated.
    for (final document in existingDocuments) {
      if (document.id != newDocumentId) {
        batch.delete(document.reference);
        operationCount++;
      }
    }

    if (operationCount > 500) {
      throw StateError('Too many documents to migrate in one batch.');
    }

    batch.set(collection.doc(newDocumentId), todo.toJson());

    await batch.commit();
  }

  // Safe upsert: saves the supplied tasks without deleting
  // other tasks that might not be present in this list.
  Future<void> saveTodos(String uid, List<Todo> todos) async {
    for (final todo in todos) {
      await saveTodo(uid, todo);
    }
  }

  Future<void> deleteTodo(String uid, String todoId) async {
    final collection = _todosCollection(uid);

    final matchingDocuments = await collection
        .where('id', isEqualTo: todoId)
        .get();

    final documents = <DocumentSnapshot<Map<String, dynamic>>>[
      ...matchingDocuments.docs,
    ];

    // Compatibility with older documents.
    // The old document ID included the title, so search is
    // performed using the stored task ID when available.
    if (documents.isEmpty) {
      final snapshot = await collection.get();

      for (final document in snapshot.docs) {
        final data = document.data();
        final storedId = data['id'] ?? document.id;

        if (storedId == todoId) {
          documents.add(document);
        }
      }
    }

    if (documents.isEmpty) return;

    if (documents.length > 500) {
      throw StateError('Too many documents to delete in one batch.');
    }

    final batch = _firestore.batch();

    for (final document in documents) {
      batch.delete(document.reference);
    }

    await batch.commit();
  }
}
