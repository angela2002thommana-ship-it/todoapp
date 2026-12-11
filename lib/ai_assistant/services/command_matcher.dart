import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/assistant_command.dart';

class CommandMatcher {
  List<AssistantCommand> _commands = [];

  static const Set<String> _ignoredWords = {
    'show',
    'me',
    'my',
    'the',
    'all',
    'list',
    'display',
    'what',
    'are',
    'is',
    'of',
    'for',
    'do',
    'i',
    'have',
    'can',
    'you',
    'please',
    'task',
    'tasks',
    'a',
    'an',
    'to',
    'on',
    'about',
    'tell',
    'find',
    'get',
    'give',
  };

  Future<void> initialize() async {
    final jsonString = await rootBundle.loadString(
      'lib/ai_assistant/data/assistant_commands.json',
    );

    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;

    _commands = (decoded['commands'] as List)
        .map((item) => AssistantCommand.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  String _normalise(String value) {
    return value
        .toLowerCase()
        .replaceAll("'", '')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Set<String> _keywords(String value) {
    return _normalise(value)
        .split(' ')
        .where((word) => word.isNotEmpty && !_ignoredWords.contains(word))
        .toSet();
  }

  bool _similarWord(String first, String second) {
    if (first == second) return true;

    // Only allow a one-character typo for words of reasonable length.
    if (first.length < 5 || second.length < 5) return false;
    if ((first.length - second.length).abs() > 1) return false;

    var differences = 0;
    var i = 0;
    var j = 0;

    while (i < first.length && j < second.length) {
      if (first[i] == second[j]) {
        i++;
        j++;
      } else {
        differences++;

        if (differences > 1) return false;

        if (first.length > second.length) {
          i++;
        } else if (second.length > first.length) {
          j++;
        } else {
          i++;
          j++;
        }
      }
    }

    if (i < first.length || j < second.length) {
      differences++;
    }

    return differences <= 1;
  }

  AssistantCommand? match(String input) {
    final query = _normalise(input);

    if (query.isEmpty) return null;

    // First, preserve exact matching.
    for (final command in _commands) {
      for (final example in command.examples) {
        if (query == _normalise(example)) {
          return command;
        }
      }
    }

    final queryWords = _keywords(query);

    if (queryWords.isEmpty) return null;

    AssistantCommand? bestCommand;
    double bestScore = 0;

    for (final command in _commands) {
      for (final example in command.examples) {
        final exampleWords = _keywords(example);

        if (exampleWords.isEmpty) continue;

        var matchedWords = 0;

        for (final queryWord in queryWords) {
          final found = exampleWords.any(
            (exampleWord) => _similarWord(queryWord, exampleWord),
          );

          if (found) matchedWords++;
        }

        final score = matchedWords / queryWords.length;

        if (score > bestScore) {
          bestScore = score;
          bestCommand = command;
        }
      }
    }

    // Require every meaningful word in the query to match.
    // This avoids guessing when the user asks something unrelated.
    if (bestScore >= 1.0) {
      return bestCommand;
    }

    return null;
  }
}
