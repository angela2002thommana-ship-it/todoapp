import 'package:flutter/material.dart';

import '../models/todo.dart';
import '../utils/todo_utils.dart';
import 'video_background.dart';

class TaskForm extends StatefulWidget {
  final Todo? todo;
  final List<Color> taskColors;
  final bool enableVideo;
  final Future<DateTime?> Function(DateTime?) pickDate;
  final String Function(DateTime) dateText;
  final int Function(DateTime) daysLeft;
  final void Function(Todo data, bool editing) onSave;

  const TaskForm({
    super.key,
    this.todo,
    required this.taskColors,
    required this.pickDate,
    required this.dateText,
    required this.daysLeft,
    required this.onSave,
    this.enableVideo = true,
  });

  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  late final TextEditingController title;
  late final TextEditingController description;
  final sub = TextEditingController();

  late Priority priority;
  late Category category;
  late Repeat repeat;
  late bool important;
  late bool pinned;
  late bool done;
  late DateTime? due;
  late int colorIndex;
  late int estimatedMinutes;
  late List<SubTask> subtasks;

  bool get editing => widget.todo != null;

  static const Color _black = Color(0xFF050505);
  static const Color _surface = Color(0xFF101010);
  static const Color _surfaceLight = Color(0xFF191919);
  static const Color _deepOrange = Color(0xFFFF4500);
  static const Color _orange = Color(0xFFFF6A00);
  static const Color _lightOrange = Color(0xFFFFB347);

  static const LinearGradient _orangeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_deepOrange, _orange, _lightOrange],
  );

  @override
  void initState() {
    super.initState();

    final todo = widget.todo;

    title = TextEditingController(text: todo?.title ?? '');
    description = TextEditingController(text: todo?.description ?? '');

    priority = todo?.priority ?? Priority.none;
    category = todo?.category ?? Category.other;
    repeat = todo?.repeat ?? Repeat.none;
    important = todo?.important ?? false;
    pinned = todo?.pinned ?? false;
    done = todo?.done ?? false;
    due = todo?.completionDate;
    colorIndex = todo?.colorIndex ?? 0;
    estimatedMinutes = todo?.estimatedMinutes ?? 30;

    subtasks = todo == null
        ? []
        : todo.subtasks.map((s) => SubTask(s.title, done: s.done)).toList();
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    sub.dispose();
    super.dispose();
  }

  void save() {
    if (title.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a task title'),
          backgroundColor: _deepOrange,
        ),
      );
      return;
    }

    final old = widget.todo;

    final data = Todo(
      id: old?.id ?? DateTime.now().toString(),
      title: title.text.trim(),
      description: description.text.trim(),
      priority: priority,
      category: category,
      repeat: repeat,
      important: important,
      pinned: pinned,
      done: done,
      completionDate: due,
      subtasks: subtasks,
      colorIndex: colorIndex,
      estimatedMinutes: estimatedMinutes,
      actualCompletionDate: done
          ? old?.actualCompletionDate ?? DateTime.now()
          : null,
      createdAt: old?.createdAt,
      trackedSeconds: old?.trackedSeconds ?? 0,
      timerStartedAt: old?.timerStartedAt,
    );

    widget.onSave(data, editing);
    Navigator.pop(context);
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: _lightOrange,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: Icon(icon, color: _orange, size: 20),
      filled: true,
      fillColor: _surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _orange.withValues(alpha: 0.45)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _lightOrange, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.red),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 17,
            decoration: BoxDecoration(
              gradient: _orangeGradient,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          const SizedBox(width: 9),
          Text(
            text,
            style: const TextStyle(
              color: _lightOrange,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _choiceChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: selected ? Colors.black : Colors.white70,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      backgroundColor: _surfaceLight,
      selectedColor: _lightOrange,
      side: BorderSide(
        color: selected ? _lightOrange : _orange.withValues(alpha: 0.4),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
    );
  }

  Widget _optionCard(
    String label,
    IconData icon,
    bool selected,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: selected ? const Color.fromARGB(255, 15, 15, 15) : _surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _lightOrange : _orange.withValues(alpha: 0.4),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected ? _lightOrange : Colors.white60,
              size: 20,
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? _lightOrange : Colors.white70,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _darkPanel({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _orange.withValues(alpha: 0.35)),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .93,
        child: VideoBackground(
          overlayColor: _black.withValues(alpha: 0.82),
          enableVideo: widget.enableVideo,
          child: Theme(
            data: Theme.of(context).copyWith(
              brightness: Brightness.dark,
              scaffoldBackgroundColor: _black,
              colorScheme: const ColorScheme.dark(
                primary: _orange,
                onPrimary: Colors.black,
                secondary: _lightOrange,
                onSecondary: Colors.black,
                surface: _surface,
                onSurface: Colors.white,
              ),
              checkboxTheme: CheckboxThemeData(
                fillColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return _lightOrange;
                  }
                  return _surfaceLight;
                }),
                checkColor: const WidgetStatePropertyAll(Colors.black),
                side: const BorderSide(color: _orange),
              ),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                18,
                18,
                18,
                MediaQuery.of(context).viewInsets.bottom + 15,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        gradient: _orangeGradient,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (bounds) {
                            return _orangeGradient.createShader(bounds);
                          },
                          child: Text(
                            editing ? 'Edit Task' : 'Add Task',
                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: _orangeGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.edit_note_rounded,
                          color: Colors.black,
                          size: 23,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  TextField(
                    key: const ValueKey('task-title-input'),
                    controller: title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                    cursorColor: _lightOrange,
                    decoration: _inputDecoration('Task title', Icons.task_alt),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: description,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white),
                    cursorColor: _lightOrange,
                    decoration: _inputDecoration(
                      'Description',
                      Icons.description,
                    ),
                  ),
                  const SizedBox(height: 18),

                  _sectionTitle('Priority'),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 5,
                    mainAxisSpacing: 5,
                    childAspectRatio: 1.5,
                    children: Priority.values.map((p) {
                      return _choiceChip(
                        label: priorityName(p),
                        selected: priority == p,
                        onTap: () => setState(() => priority = p),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 17),

                  _sectionTitle('Category'),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 5,
                    mainAxisSpacing: 5,
                    childAspectRatio: 1.8,
                    children: Category.values.map((c) {
                      return _choiceChip(
                        label: categoryName(c),
                        selected: category == c,
                        onTap: () => setState(() => category = c),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 17),

                  _sectionTitle('Task Options'),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 7,
                    mainAxisSpacing: 7,
                    childAspectRatio: 1.35,
                    children: [
                      _optionCard(
                        'Important',
                        Icons.star_rounded,
                        important,
                        () => setState(() => important = !important),
                      ),
                      _optionCard(
                        'Pinned',
                        Icons.push_pin_rounded,
                        pinned,
                        () => setState(() => pinned = !pinned),
                      ),
                      _optionCard(
                        'Completed',
                        Icons.check_circle_rounded,
                        done,
                        () => setState(() => done = !done),
                      ),
                    ],
                  ),
                  const SizedBox(height: 17),

                  _sectionTitle('Completion Date'),
                  InkWell(
                    onTap: () async {
                      final date = await widget.pickDate(due);

                      if (date != null) {
                        setState(() => due = date);
                      }
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: _darkPanel(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_month_rounded,
                              color: _orange,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                due == null
                                    ? 'Select date'
                                    : widget.dateText(due!),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (due != null)
                              IconButton(
                                onPressed: () {
                                  setState(() => due = null);
                                },
                                icon: const Icon(
                                  Icons.clear_rounded,
                                  color: _lightOrange,
                                ),
                              )
                            else
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: _lightOrange,
                                size: 15,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (due != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        widget.daysLeft(due!) < 0
                            ? 'Overdue by ${widget.daysLeft(due!).abs()} days'
                            : widget.daysLeft(due!) == 0
                            ? 'Due today'
                            : '${widget.daysLeft(due!)} days remaining',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: widget.daysLeft(due!) < 0
                              ? Colors.redAccent
                              : _lightOrange,
                        ),
                      ),
                    ),
                  const SizedBox(height: 17),

                  _sectionTitle('Repeat'),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 5,
                    mainAxisSpacing: 5,
                    childAspectRatio: 1.5,
                    children: Repeat.values.map((r) {
                      return _choiceChip(
                        label: repeatName(r),
                        selected: repeat == r,
                        onTap: () => setState(() => repeat = r),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 17),

                  _sectionTitle('Estimated Time'),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                    childAspectRatio: 1.5,
                    children: [15, 30, 60, 120].map((m) {
                      final isSelected = estimatedMinutes == m;

                      return InkWell(
                        onTap: () {
                          setState(() => estimatedMinutes = m);
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: isSelected ? _orangeGradient : null,
                            color: isSelected ? null : _surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? _lightOrange
                                  : _orange.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            m < 60 ? '$m min' : '${m ~/ 60} hr',
                            style: TextStyle(
                              color: isSelected ? Colors.black : Colors.white70,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 17),

                  _sectionTitle('Task Color'),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: widget.taskColors.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 2,
                        ),
                    itemBuilder: (_, i) {
                      return InkWell(
                        onTap: () {
                          setState(() => colorIndex = i);
                        },
                        borderRadius: BorderRadius.circular(30),
                        child: Container(
                          decoration: BoxDecoration(
                            color: widget.taskColors[i],
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colorIndex == i
                                  ? _lightOrange
                                  : Colors.white24,
                              width: colorIndex == i ? 3 : 1,
                            ),
                            boxShadow: colorIndex == i
                                ? const [
                                    BoxShadow(
                                      color: Color(0x66FF6A00),
                                      blurRadius: 12,
                                    ),
                                  ]
                                : null,
                          ),
                          child: colorIndex == i
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Colors.black,
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 17),

                  _sectionTitle('Subtasks'),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: sub,
                          style: const TextStyle(color: Colors.white),
                          cursorColor: _lightOrange,
                          decoration: _inputDecoration(
                            'Add Subtask',
                            Icons.subdirectory_arrow_right,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          gradient: _orangeGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: IconButton(
                          onPressed: () {
                            if (sub.text.trim().isEmpty) return;

                            setState(() {
                              subtasks.add(SubTask(sub.text.trim()));
                              sub.clear();
                            });
                          },
                          icon: const Icon(
                            Icons.add_rounded,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),

                  if (subtasks.isNotEmpty)
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: subtasks.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 6,
                            mainAxisSpacing: 6,
                            childAspectRatio: 2,
                          ),
                      itemBuilder: (_, i) {
                        final s = subtasks[i];

                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            color: _surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _orange.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              Checkbox(
                                value: s.done,
                                onChanged: (v) {
                                  setState(() {
                                    subtasks[i] = subtasks[i].copyWith(
                                      done: v ?? false,
                                    );
                                  });
                                },
                              ),
                              Expanded(
                                child: Text(
                                  s.title,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: s.done
                                        ? Colors.white54
                                        : Colors.white,
                                    fontSize: 11,
                                    decoration: s.done
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                              IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: 30,
                                  minHeight: 30,
                                ),
                                padding: EdgeInsets.zero,
                                onPressed: () {
                                  setState(() => subtasks.removeAt(i));
                                },
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 17,
                                  color: _lightOrange,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 22),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: _orangeGradient,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x55FF6A00),
                            blurRadius: 15,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.black,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: Text(
                          editing ? 'SAVE CHANGES' : 'ADD TASK',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
