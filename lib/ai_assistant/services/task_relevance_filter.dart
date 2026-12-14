class TaskRelevanceFilter {
  static const Set<String> _unrelatedTopics = {
    'python',
    'programming',
    'javascript',
    'java',
    'physics',
    'chemistry',
    'biology',
    'geography',
    'history',
    'politics',
    'president',
    'weather',
    'football',
    'cricket',
    'movie',
    'movies',
    'poem',
    'poetry',
    'joke',
    'jokes',
    'recipe',
    'recipes',
    'travel',
    'capital',
    'translate',
    'translation',
    'debug',
    'coding',
  };

  static const List<String> _taskTopics = [
    'task',
    'tasks',
    'todo',
    'todos',
    'task management',
    'task list',
    'task planning',
    'task organization',
    'task organisation',
    'deadline',
    'deadlines',
    'due date',
    'due dates',
    'priority',
    'priorities',
    'prioritize',
    'prioritise',
    'prioritization',
    'prioritisation',
    'productivity',
    'procrastination',
    'time management',
    'manage my time',
    'workload',
    'subtask',
    'subtasks',
    'reminder',
    'reminders',
    'daily plan',
    'daily schedule',
    'plan my day',
    'organize my day',
    'organise my day',
    'schedule my day',
    'focus on tasks',
    'complete my work',
    'manage my work',
    'goal setting',
  ];

  String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool isTaskRelated(String input) {
    final query = _normalize(input);

    if (query.isEmpty) return false;

    final words = query.split(' ').toSet();

    // Reject clearly unrelated subject areas.
    if (words.any(_unrelatedTopics.contains)) {
      return false;
    }

    // Allow only recognised task-management topics.
    return _taskTopics.any(query.contains);
  }
}
