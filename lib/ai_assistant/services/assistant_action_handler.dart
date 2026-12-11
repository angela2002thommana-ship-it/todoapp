import '../../models/todo.dart';
import '../../providers/todo_provider.dart';
import '../../utils/todo_utils.dart';
import '../models/assistant_command.dart';

class AssistantActionResult {
  final String intent;
  final String response;
  final List<Todo> tasks;

  const AssistantActionResult({
    required this.intent,
    required this.response,
    this.tasks = const [],
  });

  bool get hasTasks => tasks.isNotEmpty;
}

class AssistantActionHandler {
  AssistantActionResult execute({
    required AssistantCommand command,
    required TodoProvider provider,
  }) {
    final allTasks = provider.todos;

    switch (command.intent) {
      case 'show_all':
        return AssistantActionResult(
          intent: command.intent,
          response: allTasks.isEmpty
              ? 'You have no tasks yet.'
              : command.response,
          tasks: allTasks,
        );

      case 'show_pending':
        final tasks = allTasks.where((todo) => !todo.done).toList();

        return AssistantActionResult(
          intent: command.intent,
          response: tasks.isEmpty
              ? 'You have no pending tasks.'
              : command.response,
          tasks: tasks,
        );

      case 'show_completed':
        final tasks = allTasks.where((todo) => todo.done).toList();

        return AssistantActionResult(
          intent: command.intent,
          response: tasks.isEmpty
              ? 'You have not completed any tasks yet.'
              : command.response,
          tasks: tasks,
        );

      case 'show_overdue':
        final tasks = allTasks.where((todo) {
          return !todo.done &&
              todo.completionDate != null &&
              daysLeft(todo.completionDate!) < 0;
        }).toList();

        return AssistantActionResult(
          intent: command.intent,
          response: tasks.isEmpty
              ? 'You have no overdue tasks.'
              : command.response,
          tasks: tasks,
        );

      case 'show_today':
        final now = DateTime.now();

        final tasks = allTasks.where((todo) {
          final dueDate = todo.completionDate;

          return !todo.done &&
              dueDate != null &&
              dueDate.year == now.year &&
              dueDate.month == now.month &&
              dueDate.day == now.day;
        }).toList();

        return AssistantActionResult(
          intent: command.intent,
          response: tasks.isEmpty
              ? 'You have no pending tasks due today.'
              : command.response,
          tasks: tasks,
        );

      case 'show_important':
        final tasks = allTasks.where((todo) => todo.important).toList();

        return AssistantActionResult(
          intent: command.intent,
          response: tasks.isEmpty
              ? 'You have no important tasks.'
              : command.response,
          tasks: tasks,
        );

      case 'show_pinned':
        final tasks = allTasks.where((todo) => todo.pinned).toList();

        return AssistantActionResult(
          intent: command.intent,
          response: tasks.isEmpty
              ? 'You have no pinned tasks.'
              : command.response,
          tasks: tasks,
        );

      case 'help':
        return AssistantActionResult(
          intent: command.intent,
          response:
              '${command.response}\n'
              'Try: Show pending tasks, show completed tasks, '
              'show overdue tasks, or show today\'s tasks.',
        );

      default:
        return const AssistantActionResult(
          intent: 'unknown',
          response: 'I could not understand that command.',
        );
    }
  }
}
