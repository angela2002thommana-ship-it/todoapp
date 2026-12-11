import 'package:flutter/material.dart';

import '../models/todo.dart';
import '../utils/todo_utils.dart';

class TaskForm extends StatefulWidget {
  final Todo? todo;
  final List<Color> taskColors;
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

  static const Color _black = Color(0xFF120B08);
  static const Color _surface = Color(0xFF21140F);
  static const Color _surfaceLight = Color(0xFF2C1A12);
  static const Color _deepOrange = Color(0xFFA94E1D);
  static const Color _orange = Color(0xFFC96828);
  static const Color _lightOrange = Color(0xFFE6A15A);
  static const Color _muted = Color(0xFFB9A28E);
  static const Color _white = Color(0xFFF5E6D3);

  static const LinearGradient _orangeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFA94E1D), Color(0xFFC96828), Color(0xFFE6A15A)],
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
        color: _muted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      floatingLabelStyle: const TextStyle(
        color: _lightOrange,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      prefixIcon: Icon(icon, color: _lightOrange, size: 19),
      filled: true,
      fillColor: const Color(0xFF170F0B),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(
          color: const Color(0xFF80502F).withValues(alpha: 0.4),
          width: 0.8,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _lightOrange, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.4),
      ),
    );
  }

  Widget _sectionTitle(String text, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 2),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: _lightOrange, size: 16),
            const SizedBox(width: 8),
          ] else ...[
            Container(
              width: 3,
              height: 16,
              decoration: BoxDecoration(
                gradient: _orangeGradient,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            const SizedBox(width: 9),
          ],
          Text(
            text.toUpperCase(),
            style: const TextStyle(
              color: _lightOrange,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _orange.withValues(alpha: 0.3),
                    _orange.withValues(alpha: 0.02),
                  ],
                ),
              ),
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
          color: selected ? _black : _white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      backgroundColor: _surface,
      selectedColor: _lightOrange,
      side: BorderSide(
        color: selected ? _lightOrange : const Color(0xFF49301E),
        width: selected ? 1.2 : 0.8,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF59321D),
                    Color(0xFF382216),
                    Color(0xFF21140F),
                  ],
                )
              : null,
          color: selected ? null : _surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _lightOrange : const Color(0xFF49301E),
            width: selected ? 1.3 : 0.8,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: _orange.withValues(alpha: 0.19),
                    blurRadius: 15,
                    spreadRadius: 0.5,
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected ? _lightOrange : _muted, size: 20),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? _lightOrange : _white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (selected) ...[
              const SizedBox(height: 3),
              Container(
                width: 15,
                height: 2,
                decoration: BoxDecoration(
                  gradient: _orangeGradient,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _darkPanel({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF352116), Color(0xFF1B100B)],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: const Color(0xFF9A542B).withValues(alpha: 0.45),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: _orange.withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _panel({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF302016), Color(0xFF21140F), Color(0xFF190F0B)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF80502F).withValues(alpha: 0.55),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: _orange.withValues(alpha: 0.075),
            blurRadius: 20,
            spreadRadius: 0.5,
            offset: const Offset(0, 5),
          ),
          const BoxShadow(
            color: Color(0x55000000),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildGrid({
    required int columns,
    required double ratio,
    required List<Widget> children,
  }) {
    return GridView.count(
      crossAxisCount: columns,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 7,
      mainAxisSpacing: 7,
      childAspectRatio: ratio,
      children: children,
    );
  }

  Widget _glowOrb({required double size, required Color color}) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.16),
              color.withValues(alpha: 0.07),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 500;
    final horizontalPadding = isMobile ? 14.0 : 24.0;
    final columns = screenWidth < 380 ? 2 : 4;
    final categoryColumns = screenWidth < 380 ? 2 : 4;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
      child: Container(
        height: MediaQuery.of(context).size.height * .93,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF21140F), Color(0xFF120B08), Color(0xFF0D0806)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -100,
              right: -100,
              child: _glowOrb(size: 280, color: _orange),
            ),
            Positioned(
              top: 330,
              left: -130,
              child: _glowOrb(size: 260, color: _deepOrange),
            ),
            Positioned(
              bottom: -130,
              right: -100,
              child: _glowOrb(size: 280, color: _lightOrange),
            ),
            Theme(
              data: Theme.of(context).copyWith(
                brightness: Brightness.dark,
                scaffoldBackgroundColor: _black,
                colorScheme: const ColorScheme.dark(
                  primary: _orange,
                  onPrimary: Colors.black,
                  secondary: _lightOrange,
                  onSecondary: Colors.black,
                  surface: _surface,
                  onSurface: _white,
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
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      12,
                      horizontalPadding,
                      MediaQuery.of(context).viewInsets.bottom + 18,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                gradient: _orangeGradient,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: _orange.withValues(alpha: 0.35),
                                    blurRadius: 20,
                                    spreadRadius: 1,
                                    offset: const Offset(0, 5),
                                  ),
                                  BoxShadow(
                                    color: _lightOrange.withValues(alpha: 0.12),
                                    blurRadius: 30,
                                  ),
                                ],
                              ),
                              child: Icon(
                                editing
                                    ? Icons.edit_note_rounded
                                    : Icons.add_task_rounded,
                                color: _black,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ShaderMask(
                                    blendMode: BlendMode.srcIn,
                                    shaderCallback: (bounds) =>
                                        _orangeGradient.createShader(bounds),
                                    child: Text(
                                      editing ? 'Edit Task' : 'Create Task',
                                      style: const TextStyle(
                                        fontSize: 23,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    editing ? 'REFINE YOUR TASK DETAILS' : 'PLAN IT. PRIORITISE IT. COMPLETE IT.',
                                    style: const TextStyle(
                                      color: _muted,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              tooltip: 'Close',
                              icon: const Icon(
                                Icons.close_rounded,
                                color: _muted,
                                size: 21,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),

                        _panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _sectionTitle('Task details'),
                              TextField(
                                key: const ValueKey('task-title-input'),
                                controller: title,
                                style: const TextStyle(
                                  color: _white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                                cursorColor: _lightOrange,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: _inputDecoration(
                                  'Task title',
                                  Icons.task_alt_rounded,
                                ),
                              ),
                              const SizedBox(height: 11),
                              TextField(
                                controller: description,
                                maxLines: 3,
                                minLines: 2,
                                style: const TextStyle(
                                  color: _white,
                                  fontSize: 13,
                                ),
                                cursorColor: _lightOrange,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: _inputDecoration(
                                  'Description (optional)',
                                  Icons.notes_rounded,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 13),

                        _panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _sectionTitle('Priority'),
                              _buildGrid(
                                columns: columns,
                                ratio: 2.1,
                                children: Priority.values.map((p) {
                                  return _choiceChip(
                                    label: priorityName(p),
                                    selected: priority == p,
                                    onTap: () {
                                      setState(() => priority = p);
                                    },
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 15),
                              _sectionTitle('Category'),
                              _buildGrid(
                                columns: categoryColumns,
                                ratio: 2.3,
                                children: Category.values.map((c) {
                                  return _choiceChip(
                                    label: categoryName(c),
                                    selected: category == c,
                                    onTap: () {
                                      setState(() => category = c);
                                    },
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 13),

                        _panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _sectionTitle('Task options'),
                              _buildGrid(
                                columns: 3,
                                ratio: isMobile ? 1.15 : 1.6,
                                children: [
                                  _optionCard(
                                    'Important',
                                    Icons.star_rounded,
                                    important,
                                    () {
                                      setState(() {
                                        important = !important;
                                      });
                                    },
                                  ),
                                  _optionCard(
                                    'Pinned',
                                    Icons.push_pin_rounded,
                                    pinned,
                                    () {
                                      setState(() {
                                        pinned = !pinned;
                                      });
                                    },
                                  ),
                                  _optionCard(
                                    'Completed',
                                    Icons.check_circle_rounded,
                                    done,
                                    () {
                                      setState(() {
                                        done = !done;
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 13),

                        _panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _sectionTitle('Completion date'),
                              InkWell(
                                onTap: () async {
                                  final date = await widget.pickDate(due);
                                  if (date != null) {
                                    setState(() => due = date);
                                  }
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: _darkPanel(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 13,
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                _orange.withValues(alpha: 0.22),
                                                _deepOrange.withValues(
                                                  alpha: 0.08,
                                                ),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.calendar_month_rounded,
                                            color: _lightOrange,
                                            size: 19,
                                          ),
                                        ),
                                        const SizedBox(width: 11),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                due == null
                                                    ? 'Choose a due date'
                                                    : widget.dateText(due!),
                                                style: const TextStyle(
                                                  color: _white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                due == null
                                                    ? 'No date selected'
                                                    : 'Tap to change date',
                                                style: const TextStyle(
                                                  color: _muted,
                                                  fontSize: 9,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (due != null)
                                          IconButton(
                                            onPressed: () {
                                              setState(() => due = null);
                                            },
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              color: _lightOrange,
                                              size: 18,
                                            ),
                                          )
                                        else
                                          const Icon(
                                            Icons.arrow_forward_ios_rounded,
                                            color: _lightOrange,
                                            size: 14,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (due != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 9),
                                  child: Row(
                                    children: [
                                      Icon(
                                        widget.daysLeft(due!) < 0
                                            ? Icons.warning_amber_rounded
                                            : Icons.event_available_rounded,
                                        size: 14,
                                        color: widget.daysLeft(due!) < 0
                                            ? Colors.redAccent
                                            : _lightOrange,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        widget.daysLeft(due!) < 0
                                            ? 'Overdue by ${widget.daysLeft(due!).abs()} days'
                                            : widget.daysLeft(due!) == 0
                                            ? 'Due today'
                                            : '${widget.daysLeft(due!)} days remaining',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: widget.daysLeft(due!) < 0
                                              ? Colors.redAccent
                                              : _lightOrange,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 13),

                        _panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _sectionTitle('Repeat'),
                              _buildGrid(
                                columns: columns,
                                ratio: 2.1,
                                children: Repeat.values.map((r) {
                                  return _choiceChip(
                                    label: repeatName(r),
                                    selected: repeat == r,
                                    onTap: () {
                                      setState(() => repeat = r);
                                    },
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 15),
                              _sectionTitle('Estimated time'),
                              _buildGrid(
                                columns: 4,
                                ratio: 2.0,
                                children: [15, 30, 60, 120].map((m) {
                                  final selected = estimatedMinutes == m;

                                  return InkWell(
                                    onTap: () {
                                      setState(() {
                                        estimatedMinutes = m;
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(10),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        gradient: selected
                                            ? _orangeGradient
                                            : null,
                                        color: selected ? null : _surface,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: selected
                                              ? _lightOrange
                                              : const Color(0xFF49301E),
                                        ),
                                        boxShadow: selected
                                            ? [
                                                BoxShadow(
                                                  color: _orange.withValues(
                                                    alpha: 0.2,
                                                  ),
                                                  blurRadius: 12,
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Text(
                                        m < 60 ? '$m min' : '${m ~/ 60} hr',
                                        style: TextStyle(
                                          color: selected ? _black : _white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 13),

                        _panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _sectionTitle('Task colour'),
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: widget.taskColors.length,
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 6,
                                      crossAxisSpacing: 10,
                                      mainAxisSpacing: 10,
                                      childAspectRatio: 1.7,
                                    ),
                                itemBuilder: (_, i) {
                                  final selected = colorIndex == i;

                                  return InkWell(
                                    onTap: () {
                                      setState(() => colorIndex = i);
                                    },
                                    borderRadius: BorderRadius.circular(30),
                                    child: Center(
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        width: selected ? 30 : 25,
                                        height: selected ? 30 : 25,
                                        decoration: BoxDecoration(
                                          color: widget.taskColors[i],
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: selected
                                                ? _lightOrange
                                                : Colors.white24,
                                            width: selected ? 2.5 : 1,
                                          ),
                                          boxShadow: selected
                                              ? [
                                                  BoxShadow(
                                                    color: _orange.withValues(
                                                      alpha: 0.45,
                                                    ),
                                                    blurRadius: 13,
                                                    spreadRadius: 1,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: selected
                                            ? const Icon(
                                                Icons.check_rounded,
                                                size: 16,
                                                color: Colors.black,
                                              )
                                            : null,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 13),

                        _panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: _sectionTitle('Subtasks')),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          _orange.withValues(alpha: 0.2),
                                          _deepOrange.withValues(alpha: 0.08),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: _orange.withValues(alpha: 0.25),
                                      ),
                                    ),
                                    child: Text(
                                      '${subtasks.length} ITEMS',
                                      style: const TextStyle(
                                        color: _lightOrange,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.7,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: sub,
                                      style: const TextStyle(
                                        color: _white,
                                        fontSize: 12,
                                      ),
                                      cursorColor: _lightOrange,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      onSubmitted: (_) => _addSubtask(),
                                      decoration: _inputDecoration(
                                        'Add a subtask',
                                        Icons.subdirectory_arrow_right_rounded,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    height: 48,
                                    width: 48,
                                    decoration: BoxDecoration(
                                      gradient: _orangeGradient,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _orange.withValues(alpha: 0.3),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: IconButton(
                                      onPressed: _addSubtask,
                                      icon: const Icon(
                                        Icons.add_rounded,
                                        color: _black,
                                        size: 23,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (subtasks.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                ...List.generate(subtasks.length, (i) {
                                  final s = subtasks[i];

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF2C1A12),
                                          Color(0xFF1B100B),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFF49301E),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Checkbox(
                                          value: s.done,
                                          onChanged: (v) {
                                            setState(() {
                                              subtasks[i] = subtasks[i]
                                                  .copyWith(done: v ?? false);
                                            });
                                          },
                                        ),
                                        Expanded(
                                          child: Text(
                                            s.title,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: s.done ? _muted : _white,
                                              fontSize: 11,
                                              decoration: s.done
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          constraints: const BoxConstraints(
                                            minWidth: 32,
                                            minHeight: 32,
                                          ),
                                          padding: EdgeInsets.zero,
                                          onPressed: () {
                                            setState(() {
                                              subtasks.removeAt(i);
                                            });
                                          },
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 17,
                                            color: _muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 19),

                        SizedBox(
                          width: double.infinity,
                          height: 53,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: _orangeGradient,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: _orange.withValues(alpha: 0.32),
                                  blurRadius: 20,
                                  spreadRadius: 0.5,
                                  offset: const Offset(0, 5),
                                ),
                                BoxShadow(
                                  color: _lightOrange.withValues(alpha: 0.1),
                                  blurRadius: 28,
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: save,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                foregroundColor: _black,
                                shadowColor: Colors.transparent,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    editing
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.add_task_rounded,
                                    size: 19,
                                  ),
                                  const SizedBox(width: 9),
                                  Text(
                                    editing ? 'SAVE CHANGES' : 'CREATE TASK',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addSubtask() {
    if (sub.text.trim().isEmpty) return;

    setState(() {
      subtasks.add(SubTask(sub.text.trim()));
      sub.clear();
    });
  }
}
