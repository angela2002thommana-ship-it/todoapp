enum Priority { none, low, medium, high }

enum Category { work, study, personal, health, finance, other }

enum Repeat { none, daily, weekly, monthly }

enum Filter {
  all,
  important,
  pinned,
  pending,
  completed,
  overdue,
  today,
  high,
  medium,
  low,
}

enum SortType { smart, dueDate, priority, alphabetical, newest, manual }

class SubTask {
  final String title;
  final bool done;

  const SubTask(this.title, {this.done = false});

  SubTask copyWith({String? title, bool? done}) {
    return SubTask(title ?? this.title, done: done ?? this.done);
  }

  Map<String, dynamic> toJson() {
    return {'title': title, 'done': done};
  }

  factory SubTask.fromJson(Map<String, dynamic> json) {
    return SubTask(json['title']?.toString() ?? '', done: json['done'] == true);
  }
}

class Todo {
  static const Object _unset = Object();

  final String id;
  final String title;
  final String description;

  final bool done;
  final bool important;
  final bool pinned;

  final Priority priority;
  final Category category;
  final Repeat repeat;

  final List<SubTask> subtasks;

  final DateTime? completionDate;
  final DateTime? actualCompletionDate;
  final DateTime createdAt;

  final int estimatedMinutes;
  final int colorIndex;

  final int trackedSeconds;
  final DateTime? timerStartedAt;

  /// User-defined position when SortType.manual is selected.
  /// Older records that do not contain this field default to 0 and are
  /// normalised by TodoProvider when the Firestore snapshot is loaded.
  final int sortOrder;

  Todo({
    required this.id,
    required this.title,
    this.description = '',
    this.done = false,
    this.important = false,
    this.pinned = false,
    this.priority = Priority.none,
    this.category = Category.other,
    this.repeat = Repeat.none,
    List<SubTask> subtasks = const [],
    this.completionDate,
    this.actualCompletionDate,
    DateTime? createdAt,
    this.estimatedMinutes = 30,
    this.colorIndex = 0,
    this.trackedSeconds = 0,
    this.timerStartedAt,
    this.sortOrder = 0,
  }) : subtasks = List.unmodifiable(subtasks),
       createdAt = createdAt ?? DateTime.now();

  bool get isTimerRunning => timerStartedAt != null;

  int get elapsedWorkSeconds {
    if (timerStartedAt == null) {
      return trackedSeconds;
    }

    final currentSession = DateTime.now().difference(timerStartedAt!).inSeconds;
    return trackedSeconds + (currentSession < 0 ? 0 : currentSession);
  }

  int get actualDurationMinutes => (elapsedWorkSeconds / 60).round();

  Todo copyWith({
    String? id,
    String? title,
    String? description,
    bool? done,
    bool? important,
    bool? pinned,
    Priority? priority,
    Category? category,
    Repeat? repeat,
    List<SubTask>? subtasks,
    Object? completionDate = _unset,
    Object? actualCompletionDate = _unset,
    DateTime? createdAt,
    int? estimatedMinutes,
    int? colorIndex,
    int? trackedSeconds,
    Object? timerStartedAt = _unset,
    int? sortOrder,
  }) {
    return Todo(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      done: done ?? this.done,
      important: important ?? this.important,
      pinned: pinned ?? this.pinned,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      repeat: repeat ?? this.repeat,
      subtasks: subtasks ?? this.subtasks,
      completionDate: identical(completionDate, _unset)
          ? this.completionDate
          : completionDate as DateTime?,
      actualCompletionDate: identical(actualCompletionDate, _unset)
          ? this.actualCompletionDate
          : actualCompletionDate as DateTime?,
      createdAt: createdAt ?? this.createdAt,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      colorIndex: colorIndex ?? this.colorIndex,
      trackedSeconds: trackedSeconds ?? this.trackedSeconds,
      timerStartedAt: identical(timerStartedAt, _unset)
          ? this.timerStartedAt
          : timerStartedAt as DateTime?,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'done': done,
      'important': important,
      'pinned': pinned,
      'priority': priority.name,
      'category': category.name,
      'repeat': repeat.name,
      'subtasks': subtasks.map((subtask) => subtask.toJson()).toList(),
      'completionDate': completionDate?.toIso8601String(),
      'actualCompletionDate': actualCompletionDate?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'estimatedMinutes': estimatedMinutes,
      'colorIndex': colorIndex,
      'trackedSeconds': trackedSeconds,
      'timerStartedAt': timerStartedAt?.toIso8601String(),
      'sortOrder': sortOrder,
    };
  }

  factory Todo.fromJson(Map<String, dynamic> json) {
    return Todo(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      done: json['done'] == true,
      important: json['important'] == true,
      pinned: json['pinned'] == true,
      priority: Priority.values.firstWhere(
        (value) => value.name == json['priority'],
        orElse: () => Priority.none,
      ),
      category: Category.values.firstWhere(
        (value) => value.name == json['category'],
        orElse: () => Category.other,
      ),
      repeat: Repeat.values.firstWhere(
        (value) => value.name == json['repeat'],
        orElse: () => Repeat.none,
      ),
      subtasks: (json['subtasks'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => SubTask.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      completionDate: _parseDate(json['completionDate']),
      actualCompletionDate: _parseDate(json['actualCompletionDate']),
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 30,
      colorIndex: (json['colorIndex'] as num?)?.toInt() ?? 0,
      trackedSeconds: (json['trackedSeconds'] as num?)?.toInt() ?? 0,
      timerStartedAt: _parseDate(json['timerStartedAt']),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}
