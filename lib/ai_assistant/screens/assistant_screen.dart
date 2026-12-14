import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'dart:async';

import '../../models/todo.dart';
import '../../providers/todo_provider.dart';
import '../services/assistant_action_handler.dart';
import '../services/assistant_controller.dart';
import '../services/speech_service.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final AssistantController _controller = AssistantController();
  final SpeechService _speechService = SpeechService();

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<_ChatMessage> _messages = [];

  bool _isLoading = false;
  bool _isListening = false;

  String _loadingMessage = 'Processing your request...';
  String _speechBaseText = '';

  static const List<String> _suggestionLabels = [
    'Show pending tasks',
    'Show completed tasks',
    'Show overdue tasks',
    'Show today\'s tasks',
  ];

  @override
  void initState() {
    super.initState();

    _messages.add(
      const _ChatMessage(
        text:
            'Hello! I am your Task Assistant.\n\n'
            'I can help you find and organise your tasks. '
            'What would you like to do?',
        isUser: false,
      ),
    );

    unawaited(_controller.initialize());
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();

    _speechService.cancelListening();

    unawaited(_controller.dispose());

    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_isLoading) return;

    if (_isListening) {
      await _speechService.stopListening();

      if (!mounted) return;

      setState(() {
        _isListening = false;
      });

      return;
    }

    _speechBaseText = _messageController.text.trim();

    setState(() {
      _isListening = true;
    });

    try {
      final available = await _speechService.startListening(
        onResult: (recognizedText) {
          if (!mounted) return;

          final text = recognizedText.trim();

          if (text.isEmpty) return;

          final combinedText = _speechBaseText.isEmpty
              ? text
              : '$_speechBaseText $text';

          setState(() {
            _messageController.value = TextEditingValue(
              text: combinedText,
              selection: TextSelection.collapsed(offset: combinedText.length),
            );
          });
        },
      );

      if (!mounted) return;

      if (!available) {
        setState(() {
          _isListening = false;
        });

        _showMessage(
          'Speech recognition is unavailable. Please check microphone permission and speech recognition availability.',
        );
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isListening = false;
      });

      _showMessage('Unable to start microphone: $error');
    }
  }

  void _showMessage(String message) {
    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(color: scheme.onInverseSurface),
        ),
        backgroundColor: scheme.inverseSurface,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _sendMessage([String? suggestedMessage]) async {
    final message = (suggestedMessage ?? _messageController.text).trim();

    if (message.isEmpty || _isLoading) return;

    final provider = Provider.of<TodoProvider>(context, listen: false);

    if (_isListening) {
      await _speechService.stopListening();
    }

    if (!mounted) return;

    setState(() {
      _isListening = false;
      _messages.add(_ChatMessage(text: message, isUser: true));
      _messageController.clear();
      _isLoading = true;
      _loadingMessage = 'Checking your request...';
    });

    _scrollToBottom();

    try {
      final result = await _controller.processMessage(
        message: message,
        provider: provider,
        onStatus: (status) {
          if (!mounted) return;

          setState(() {
            _loadingMessage = status;
          });
        },
      );

      if (!mounted) return;

      setState(() {
        _messages.add(
          _ChatMessage(text: result.response, isUser: false, result: result),
        );

        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _messages.add(
          const _ChatMessage(
            text: 'Something went wrong. Please try again.',
            isUser: false,
          ),
        );

        _isLoading = false;
      });

      debugPrint('Assistant screen error: $error');
    }

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Row(
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [scheme.primary, scheme.secondary],
                ),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.25),
                    blurRadius: 14,
                  ),
                ],
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                color: scheme.onPrimary,
                size: 21,
              ),
            ),
            const SizedBox(width: 11),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Task Assistant',
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Your personal productivity companion',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 15),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.green.withValues(alpha: 0.35)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.circle, color: Colors.green, size: 7),
                  SizedBox(width: 5),
                  Text(
                    'ONLINE',
                    style: TextStyle(
                      color: Colors.green,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    scheme.primary.withValues(alpha: 0.5),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(15, 20, 15, 15),
                itemCount: _messages.length + (_isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return _TypingIndicator(message: _loadingMessage);
                  }

                  return _MessageBubble(message: _messages[index]);
                },
              ),
            ),
            if (_isListening)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Text(
                  'Listening... Speak now',
                  style: TextStyle(
                    color: scheme.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            _suggestions(),
            _inputArea(),
          ],
        ),
      ),
    );
  }

  Widget _suggestions() {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _suggestionLabels.map((suggestion) {
          return Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _isLoading ? null : () => _sendMessage(suggestion),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  suggestion,
                  style: TextStyle(
                    color: scheme.onPrimaryContainer,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _inputArea() {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              minLines: 1,
              maxLines: 4,
              autocorrect: true,
              enableSuggestions: true,
              keyboardType: TextInputType.text,
              style: TextStyle(color: scheme.onSurface, fontSize: 14),
              cursorColor: scheme.primary,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
              decoration: InputDecoration(
                hintText: _isListening
                    ? 'Listening to your voice...'
                    : 'Ask your assistant...',
                hintStyle: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 13,
                ),
                filled: true,
                fillColor: scheme.surfaceContainerHighest,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 13,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide(color: scheme.primary, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: _isListening
                  ? Colors.red.withValues(alpha: 0.12)
                  : scheme.surfaceContainerHighest,
              shape: BoxShape.circle,
              border: Border.all(
                color: _isListening ? Colors.red : scheme.primary,
                width: 1.2,
              ),
              boxShadow: _isListening
                  ? [
                      BoxShadow(
                        color: Colors.red.withValues(alpha: 0.25),
                        blurRadius: 12,
                      ),
                    ]
                  : [],
            ),
            child: IconButton(
              tooltip: _isListening ? 'Stop listening' : 'Speak',
              onPressed: _toggleListening,
              icon: Icon(
                _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                color: _isListening ? Colors.red : scheme.primary,
                size: 21,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [scheme.primary, scheme.secondary],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.2),
                  blurRadius: 12,
                ),
              ],
            ),
            child: IconButton(
              onPressed: _isLoading ? null : () => _sendMessage(),
              icon: Icon(Icons.send_rounded, color: scheme.onPrimary, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// CHAT MESSAGE MODEL
// --------------------------------------------------

class _ChatMessage {
  final String text;
  final bool isUser;
  final AssistantActionResult? result;

  const _ChatMessage({required this.text, required this.isUser, this.result});
}

// --------------------------------------------------
// CHAT MESSAGE BUBBLE
// --------------------------------------------------

class _MessageBubble extends StatelessWidget {
  final _ChatMessage message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final bubbleColor = message.isUser
        ? scheme.primaryContainer
        : scheme.surfaceContainerHigh;

    final textColor = message.isUser
        ? scheme.onPrimaryContainer
        : scheme.onSurface;

    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 330),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(17),
            topRight: const Radius.circular(17),
            bottomLeft: Radius.circular(message.isUser ? 17 : 4),
            bottomRight: Radius.circular(message.isUser ? 4 : 17),
          ),
          border: Border.all(
            color: message.isUser
                ? scheme.primary.withValues(alpha: 0.45)
                : scheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!message.isUser)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, color: scheme.primary, size: 13),
                    const SizedBox(width: 5),
                    Text(
                      'TASK ASSISTANT',
                      style: TextStyle(
                        color: scheme.primary,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            Text(
              message.text,
              style: TextStyle(color: textColor, fontSize: 13, height: 1.5),
            ),
            if (message.result?.hasTasks == true) ...[
              const SizedBox(height: 12),
              ...message.result!.tasks.map(
                (todo) => _TaskResultTile(todo: todo),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------
// TASK RESULT TILE
// --------------------------------------------------

class _TaskResultTile extends StatelessWidget {
  final Todo todo;

  const _TaskResultTile({required this.todo});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(
            todo.done
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: todo.done ? Colors.green : scheme.primary,
            size: 17,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              todo.title,
              style: TextStyle(
                color: todo.done ? scheme.onSurfaceVariant : scheme.onSurface,
                fontSize: 12,
                decoration: todo.done
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
              ),
            ),
          ),
          if (todo.important)
            Icon(Icons.star_rounded, color: scheme.tertiary, size: 15),
          if (todo.pinned)
            Padding(
              padding: const EdgeInsets.only(left: 5),
              child: Icon(
                Icons.push_pin_rounded,
                color: scheme.secondary,
                size: 14,
              ),
            ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// TYPING INDICATOR
// --------------------------------------------------

class _TypingIndicator extends StatelessWidget {
  final String message;

  const _TypingIndicator({required this.message});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                message,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
