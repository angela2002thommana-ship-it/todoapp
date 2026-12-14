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

  bool _isInitialized = false;
  Future<void>? _initializationFuture;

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
      // Initialize local commands.
      if (!_isInitialized) {
        onStatus?.call('Checking your request...');
        await initialize();
      }

      // PATH 1: JSON command matching.
      debugPrint('USER INPUT: $input');

      final AssistantCommand? command = _matcher.match(input);

      debugPrint('JSON MATCH RESULT: ${command?.intent ?? "NO MATCH"}');
      if (command != null) {
        onStatus?.call('Managing your tasks...');

        return _actionHandler.execute(command: command, provider: provider);
      }

      // PATH 2: Reject unrelated questions locally.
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
      onStatus?.call('Connecting to Gemini...');

      final response = await _chat.sendMessage(Content.text(input));

      final answer = response.text?.trim() ?? '';

      if (answer.isEmpty) {
        return const AssistantActionResult(
          intent: 'ai_response',
          response: 'I could not generate a response. Please try again.',
        );
      }

      return AssistantActionResult(intent: 'ai_response', response: answer);
    } catch (error, stackTrace) {
      debugPrint('ASSISTANT ERROR: $error');
      debugPrint('ASSISTANT STACK TRACE: $stackTrace');

      return AssistantActionResult(
        intent: 'ai_error',
        response: 'Debug error: $error',
      );
    }
  }

  Future<void> dispose() async {}
}
