import 'package:llamadart/llamadart.dart';

/// Handles local AI inference for the Todo Assistant.
///
/// The model is loaded only when generateResponse() is first called.
/// No external AI API or inference server is used.
class LocalAiService {
  static const String _modelSource =
      'hf://QuantFactory/Qwen3-0.6B-GGUF/'
      'Qwen3-0.6B.Q4_K_M.gguf';

  static const int _contextSize = 2048;
  static const int _maxResponseTokens = 64;

  static const String _systemPrompt = '''
You are a concise AI assistant inside a Todo application.

Your responsibilities:
- Help users understand task-management features.
- Give short, practical answers.
- Use simple, beginner-friendly language.
- Do not claim to have created, edited or deleted tasks.
- Never invent task information.
- Keep answers under 50 words whenever possible.
- Do not use lengthy reasoning or explanations.
''';

  LlamaEngine? _engine;

  Future<LlamaEngine>? _loadingFuture;

  bool _isDisposed = false;

  bool get isLoaded => _engine != null;

  /// Loads the model once and reuses it for later requests.
  Future<void> initialize() async {
    if (_isDisposed) {
      throw StateError('LocalAiService has been disposed.');
    }

    if (_engine != null) return;

    _loadingFuture ??= _loadModel();

    try {
      _engine = await _loadingFuture!;
    } finally {
      _loadingFuture = null;
    }
  }

  Future<LlamaEngine> _loadModel() async {
    return LlamaEngine.load(
      LlamaModel(ModelSource.parse(_modelSource)),
      params: const ModelParams(contextSize: _contextSize),
    );
  }

  /// Generates a concise response using the local model.
  Future<String> generateResponse(String userMessage) async {
    final message = userMessage.trim();

    if (message.isEmpty) {
      return 'Please enter a message.';
    }

    if (_isDisposed) {
      throw StateError('LocalAiService has been disposed.');
    }

    await initialize();

    final engine = _engine;

    if (engine == null) {
      throw StateError('The local AI model could not be loaded.');
    }

    final completion = await engine.complete(
      [
        LlamaChatMessage.fromText(
          role: LlamaChatRole.system,
          text: _systemPrompt,
        ),
        LlamaChatMessage.fromText(role: LlamaChatRole.user, text: message),
      ],
      params: const GenerationParams(
        maxTokens: _maxResponseTokens,
        temp: 0.4,
        topP: 0.8,
      ),
      enableThinking: false,
    );

    final response = completion.text.trim();

    if (response.isEmpty) {
      return 'I could not generate a response. Please try again.';
    }

    return response;
  }

  /// Releases the model and its allocated resources.
  Future<void> dispose() async {
    if (_isDisposed) return;

    _isDisposed = true;

    final engine = _engine;
    _engine = null;

    if (engine != null) {
      await engine.dispose();
    }
  }
}
