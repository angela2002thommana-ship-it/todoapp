import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'dart:async';

import '../../models/todo.dart';
import '../../providers/todo_provider.dart';
import '../services/assistant_action_handler.dart';
import '../services/assistant_controller.dart';
import '../services/speech_service.dart';

const Color _background = Color(0xFF050505);
const Color _surface = Color(0xFF111111);
const Color _surfaceLight = Color(0xFF1B1713);
const Color _orange = Color(0xFFFF8C32);
const Color _gold = Color(0xFFFFC078);
const Color _muted = Color(0xFF9A9189);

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF38200F),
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
    });

    _scrollToBottom();

    try {
      final result = await _controller.processMessage(
        message: message,
        provider: provider,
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
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: _gold),
        ),
        title: Row(
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [_orange, _gold]),
                boxShadow: [
                  BoxShadow(
                    color: _orange.withValues(alpha: 0.25),
                    blurRadius: 14,
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.black,
                size: 21,
              ),
            ),
            const SizedBox(width: 11),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Task Assistant',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Your personal productivity companion',
                  style: TextStyle(color: _muted, fontSize: 10),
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
                color: const Color(0xFF18251A),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.green.withValues(alpha: 0.35)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.circle, color: Colors.greenAccent, size: 7),
                  SizedBox(width: 5),
                  Text(
                    'ONLINE',
                    style: TextStyle(
                      color: Colors.greenAccent,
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
                    _orange.withValues(alpha: 0.5),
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
                    return const _TypingIndicator();
                  }

                  return _MessageBubble(message: _messages[index]);
                },
              ),
            ),
            if (_isListening)
              const Padding(
                padding: EdgeInsets.only(bottom: 9),
                child: Text(
                  'Listening... Speak now',
                  style: TextStyle(
                    color: _gold,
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
    // Always show all four suggestions, even after receiving answers.
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _suggestionLabels.map((suggestion) {
          return InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _isLoading ? null : () => _sendMessage(suggestion),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: _surfaceLight,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _orange.withValues(alpha: 0.25)),
              ),
              child: Text(
                suggestion,
                style: const TextStyle(color: _gold, fontSize: 11),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _inputArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: _surface,
        border: Border(top: BorderSide(color: _orange.withValues(alpha: 0.2))),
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
              style: const TextStyle(color: Colors.white, fontSize: 14),
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
              decoration: InputDecoration(
                hintText: _isListening
                    ? 'Listening to your voice...'
                    : 'Ask your assistant...',
                hintStyle: const TextStyle(color: _muted, fontSize: 13),
                filled: true,
                fillColor: _surfaceLight,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide.none,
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
                  ? Colors.red.withValues(alpha: 0.15)
                  : _surfaceLight,
              shape: BoxShape.circle,
              border: Border.all(
                color: _isListening ? Colors.red : _orange,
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
                color: _isListening ? Colors.redAccent : _gold,
                size: 21,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_orange, _gold]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: _orange.withValues(alpha: 0.2),
                  blurRadius: 12,
                ),
              ],
            ),
            child: IconButton(
              onPressed: _isLoading ? null : () => _sendMessage(),
              icon: const Icon(
                Icons.send_rounded,
                color: Colors.black,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;
  final AssistantActionResult? result;

  const _ChatMessage({required this.text, required this.isUser, this.result});
}

class _MessageBubble extends StatelessWidget {
  final _ChatMessage message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 330),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: message.isUser ? const Color(0xFF38200F) : _surfaceLight,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(17),
            topRight: const Radius.circular(17),
            bottomLeft: Radius.circular(message.isUser ? 17 : 4),
            bottomRight: Radius.circular(message.isUser ? 4 : 17),
          ),
          border: Border.all(
            color: message.isUser
                ? _orange.withValues(alpha: 0.45)
                : Colors.white.withValues(alpha: 0.07),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!message.isUser)
              const Padding(
                padding: EdgeInsets.only(bottom: 7),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, color: _orange, size: 13),
                    SizedBox(width: 5),
                    Text(
                      'TASK ASSISTANT',
                      style: TextStyle(
                        color: _gold,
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
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                height: 1.5,
              ),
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

class _TaskResultTile extends StatelessWidget {
  final Todo todo;

  const _TaskResultTile({required this.todo});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _orange.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(
            todo.done
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: todo.done ? Colors.greenAccent : _orange,
            size: 17,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              todo.title,
              style: TextStyle(
                color: todo.done ? _muted : Colors.white,
                fontSize: 12,
                decoration: todo.done
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
              ),
            ),
          ),
          if (todo.important)
            const Icon(Icons.star_rounded, color: _gold, size: 15),
          if (todo.pinned)
            const Padding(
              padding: EdgeInsets.only(left: 5),
              child: Icon(Icons.push_pin_rounded, color: _orange, size: 14),
            ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: _surfaceLight,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 13,
              width: 13,
              child: CircularProgressIndicator(strokeWidth: 2, color: _orange),
            ),
            SizedBox(width: 10),
            Text('Thinking...', style: TextStyle(color: _muted, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
