import '../../providers/todo_provider.dart';
import '../models/assistant_command.dart';
import 'assistant_action_handler.dart';
import 'command_matcher.dart';
import 'local_ai_service.dart';

class AssistantController {
  final CommandMatcher _matcher = CommandMatcher();
  final AssistantActionHandler _actionHandler = AssistantActionHandler();
  final LocalAiService _localAiService = LocalAiService();

  bool _isInitialized = false;
  Future<void>? _initializationFuture;

  /// Initializes the JSON command matcher.
  ///
  /// The AI model is deliberately NOT loaded here.
  /// It will load only when an unrecognised message needs it.
  Future<void> initialize() async {
    if (_isInitialized) return;

    _initializationFuture ??= _matcher.initialize();

    try {
      await _initializationFuture!;
      _isInitialized = true;
    } finally {
      _initializationFuture = null;
    }
  }

  /// Processes a message using the hybrid architecture:
  ///
  /// 1. Try the local JSON command matcher.
  /// 2. Execute recognised task commands.
  /// 3. Use the local AI model for other questions.
  Future<AssistantActionResult> processMessage({
    required String message,
    required TodoProvider provider,
  }) async {
    if (message.trim().isEmpty) {
      return const AssistantActionResult(
        intent: 'empty',
        response: 'Please enter a message.',
      );
    }

    try {
      if (!_isInitialized) {
        await initialize();
      }

      final AssistantCommand? command = _matcher.match(message);

      // Existing task commands retain priority.
      if (command != null) {
        return _actionHandler.execute(command: command, provider: provider);
      }

      // Only unrecognised messages reach the local AI.
      try {
        final String response = await _localAiService.generateResponse(message);

        return AssistantActionResult(intent: 'ai_response', response: response);
      } catch (error) {
        return const AssistantActionResult(
          intent: 'ai_error',
          response:
              'I could not start the local AI assistant. '
              'Please check your connection for the initial model download '
              'and try again.',
        );
      }
    } catch (error) {
      return const AssistantActionResult(
        intent: 'assistant_error',
        response:
            'Something went wrong while processing your request. '
            'Please try again.',
      );
    }
  }

  /// Releases local model resources when the assistant screen closes.
  Future<void> dispose() async {
    await _localAiService.dispose();
  }
}
