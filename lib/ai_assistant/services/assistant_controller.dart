import 'dart:async';
import 'dart:math';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../../providers/todo_provider.dart';
import '../models/assistant_command.dart';
import 'assistant_action_handler.dart';
import 'command_matcher.dart';
import 'task_relevance_filter.dart';

class AssistantController {
  final CommandMatcher _matcher = CommandMatcher();
  final AssistantActionHandler _actionHandler = AssistantActionHandler();
  final TaskRelevanceFilter _relevanceFilter = TaskRelevanceFilter();

  static const int _maxAttempts = 3;

  bool _isInitialized = false;
  bool _isAiRequestInProgress = false;

  Future<void>? _initializationFuture;

  late final GenerativeModel _model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-4-hydrogen',
    systemInstruction: Content.system(
      'You are a specialised AI assistant inside a Todo application. '
      'You must ONLY answer questions related to task management, '
      'task planning, prioritisation, productivity, deadlines, '
      'time management, reminders, and organising work. '
      'Do not answer general knowledge, programming, entertainment, '
      'or unrelated questions. '
      'If a question is outside task management, politely refuse. '
      'Never claim that you have created, edited, deleted, or completed '
      'a task. Actual task operations are handled by the application. '
      'Give practical, clear and concise answers.',
    ),
  );

  late final ChatSession _chat = _model.startChat();

  Future<void> initialize() async {
    if (_isInitialized) return;

    _initializationFuture ??= _matcher.initialize();

    try {
      await _initializationFuture!;

      _isInitialized = true;
      debugPrint('COMMAND MATCHER INITIALIZED SUCCESSFULLY');
    } catch (error, stackTrace) {
      debugPrint('COMMAND INITIALIZATION ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } finally {
      _initializationFuture = null;
    }
  }

  Future<AssistantActionResult> processMessage({
    required String message,
    required TodoProvider provider,
    void Function(String status)? onStatus,
  }) async {
    final input = message.trim();

    if (input.isEmpty) {
      return const AssistantActionResult(
        intent: 'empty',
        response: 'Please enter a message.',
      );
    }

    try {
      // Initialise local commands.
      if (!_isInitialized) {
        onStatus?.call('Checking your request...');
        await initialize();
      }

      debugPrint('USER INPUT: $input');

      // PATH 1: Local JSON command matching.
      final AssistantCommand? command = _matcher.match(input);

      debugPrint('JSON MATCH RESULT: ${command?.intent ?? "NO MATCH"}');

      if (command != null) {
        onStatus?.call('Managing your tasks...');

        return _actionHandler.execute(command: command, provider: provider);
      }

      // PATH 2: Local rejection of unrelated questions.
      if (!_relevanceFilter.isTaskRelated(input)) {
        return const AssistantActionResult(
          intent: 'unsupported',
          response:
              'I am designed specifically for task management. '
              'Please ask me about your tasks, priorities, '
              'deadlines, productivity or daily planning.',
        );
      }

      // PATH 3: Gemini handles relevant questions.
      if (_isAiRequestInProgress) {
        return const AssistantActionResult(
          intent: 'ai_busy',
          response:
              'Another AI request is already being processed. '
              'Please wait a moment and try again.',
        );
      }

      _isAiRequestInProgress = true;

      try {
        final answer = await _sendToGeminiWithRetry(input, onStatus: onStatus);

        if (answer == null || answer.isEmpty) {
          return const AssistantActionResult(
            intent: 'ai_response',
            response: 'Gemini could not generate a response. Please try again.',
          );
        }

        return AssistantActionResult(intent: 'ai_response', response: answer);
      } finally {
        _isAiRequestInProgress = false;
      }
    } catch (error, stackTrace) {
      debugPrint('ASSISTANT ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);

      return AssistantActionResult(
        intent: 'ai_error',
        response: _friendlyError(error),
      );
    }
  }

  Future<String?> _sendToGeminiWithRetry(
    String input, {
    void Function(String status)? onStatus,
  }) async {
    for (int attempt = 1; attempt <= _maxAttempts; attempt++) {
      try {
        debugPrint('GEMINI REQUEST ATTEMPT: $attempt/$_maxAttempts');

        onStatus?.call(
          attempt == 1
              ? 'Connecting to Gemini...'
              : 'Gemini is busy. Retrying ($attempt/$_maxAttempts)...',
        );

        final response = await _chat.sendMessage(Content.text(input));

        debugPrint('GEMINI RESPONSE RECEIVED');

        return response.text?.trim();
      } on FirebaseAIException catch (error) {
        debugPrint('GEMINI API ERROR: ${error.message}');

        if (!_isTemporaryServerError(error) || attempt == _maxAttempts) {
          rethrow;
        }

        // Exponential backoff with small random jitter.
        final delaySeconds = 1 << (attempt - 1);
        final jitterMilliseconds = Random().nextInt(400);

        final delay = Duration(
          seconds: delaySeconds,
          milliseconds: jitterMilliseconds,
        );

        debugPrint('RETRYING GEMINI IN ${delay.inMilliseconds}ms');

        await Future<void>.delayed(delay);
      }
    }

    return null;
  }

  bool _isTemporaryServerError(FirebaseAIException error) {
    final message = error.message.toLowerCase();

    return message.contains('503') ||
        message.contains('unavailable') ||
        message.contains('deadline expired') ||
        message.contains('overloaded') ||
        message.contains('temporarily unavailable') ||
        message.contains('internal server error') ||
        error is ServerException;
  }

  String _friendlyError(Object error) {
    if (error is FirebaseAIException) {
      final message = error.message.toLowerCase();

      if (_isTemporaryServerError(error)) {
        return 'Gemini is temporarily unavailable or overloaded. '
            'I tried reconnecting, but the service did not respond. '
            'Please wait a little and try again.';
      }

      if (message.contains('quota') ||
          message.contains('429') ||
          error is QuotaExceeded) {
        return 'Gemini request limit reached. Please wait before '
            'sending another AI request.';
      }

      if (message.contains('api key') || error is InvalidApiKey) {
        return 'There is a problem with the Gemini API configuration. '
            'Please check your Firebase AI setup.';
      }

      if (message.contains('app check') ||
          message.contains('403') ||
          message.contains('permission denied')) {
        return 'Firebase rejected the AI request. '
            'Please check your App Check configuration.';
      }
    }

    return 'Something went wrong while contacting Gemini. '
        'Please try again later.';
  }

  Future<void> dispose() async {}
}
