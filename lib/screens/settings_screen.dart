import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/todo_provider.dart';
import 'advanced_theming_screen.dart';
import '../theme/app_theme_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const MethodChannel _dynamicIslandChannel = MethodChannel(
    'com.example.todoapp/dynamic_island',
  );

  Future<void> _testDynamicIsland(BuildContext context) async {
    final controller = AppThemeController.instance;

    try {
      // Check Android overlay permission.
      final hasPermission = await _dynamicIslandChannel.invokeMethod<bool>(
        'hasOverlayPermission',
      );

      if (!context.mounted) return;

      if (hasPermission != true) {
        await _dynamicIslandChannel.invokeMethod<void>('openOverlaySettings');

        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Enable Display over other apps, return here, '
              'and tap Test Dynamic Island again.',
            ),
            duration: Duration(seconds: 5),
          ),
        );
        return;
      }

      // Get the currently selected theme colours.
      final theme = Theme.of(context);

      final accent =
          controller.componentColor('dynamicIslandIcon') ??
          AppPalette.primary(controller);

      final background =
          controller.componentColor('dynamicIslandBackground') ??
          Color.lerp(
            theme.colorScheme.surface,
            accent,
            theme.brightness == Brightness.dark ? 0.18 : 0.10,
          )!;

      final textColor =
          controller.componentColor('dynamicIslandText') ??
          (background.computeLuminance() > 0.42
              ? const Color(0xFF242424)
              : Colors.white);

      final border =
          controller.componentColor('dynamicIslandBorder') ??
          accent.withValues(alpha: 0.75);

      // Get the actual running task from TodoProvider.
      final todoProvider = context.read<TodoProvider>();

      final runningTodo = todoProvider.runningTodo;

      // Get the actual elapsed work time.
      final elapsedSeconds = runningTodo?.elapsedWorkSeconds ?? 0;

      final hours = elapsedSeconds ~/ 3600;
      final minutes = (elapsedSeconds % 3600) ~/ 60;
      final seconds = elapsedSeconds % 60;

      // Format the timer as HH:MM:SS.
      final timerText =
          '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';

      // Send the actual task, timer and theme colours to Android.
      await _dynamicIslandChannel.invokeMethod<void>('showDemoOverlay', {
        'task': runningTodo?.title ?? 'No active task',
        'timer': timerText,
        'backgroundColor': background.toARGB32(),
        'textColor': textColor.toARGB32(),
        'accentColor': accent.toARGB32(),
        'borderColor': border.toARGB32(),
        'glowColor': accent.withValues(alpha: 0.4).toARGB32(),
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            runningTodo != null
                ? 'Dynamic Island displaying: ${runningTodo.title}'
                : 'Dynamic Island opened. No task timer is running.',
          ),
        ),
      );
    } on PlatformException catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Dynamic Island error: ${error.message}')),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to start Dynamic Island: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Personalise your experience',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Customise the appearance and behaviour of your TodoApp.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),

          // Dynamic Island test
          _SettingsTile(
            icon: Icons.dynamic_feed_rounded,
            title: 'Test Dynamic Island',
            subtitle: 'Display a floating pill with your running task.',
            onTap: () => _testDynamicIsland(context),
          ),

          const SizedBox(height: 14),

          _SettingsTile(
            icon: Icons.palette_outlined,
            title: 'Basic Theming & Appearances',
            subtitle: 'Choose light, dark, system mode and global colours.',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BasicThemingScreen()),
              );
            },
          ),

          const SizedBox(height: 14),

          _SettingsTile(
            icon: Icons.tune_rounded,
            title: 'Advanced Theming & Appearances',
            subtitle: 'Customise individual components, colours and gradients.',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdvancedThemingScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class BasicThemingScreen extends StatelessWidget {
  const BasicThemingScreen({super.key});

  String _familyLabel(String family) {
    switch (family) {
      case 'deepOrange':
        return 'Deep Orange';
      case 'blueGrey':
        return 'Blue Grey';
      default:
        return family
            .replaceAllMapped(
              RegExp(r'([A-Z])'),
              (match) => ' ${match.group(0)}',
            )
            .split(' ')
            .map(
              (word) => word.isEmpty
                  ? word
                  : '${word[0].toUpperCase()}${word.substring(1)}',
            )
            .join(' ');
    }
  }

  Color _shadeTextColor(Color color) {
    return color.computeLuminance() > 0.42
        ? const Color(0xFF242424)
        : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppThemeController.instance;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;

        final selectedFamily = controller.colorFamily;
        final selectedShade = controller.colorShade;

        final selectedColor =
            AppPalette.colorFamilies[selectedFamily]![selectedShade]!;

        return Scaffold(
          appBar: AppBar(title: const Text('Basic Theming')),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Appearance mode',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<ThemeMode>(
                initialValue: controller.themeMode,
                decoration: const InputDecoration(
                  labelText: 'Theme mode',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text('Light'),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text('Follow system'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    controller.setThemeMode(value);
                  }
                },
              ),
              const SizedBox(height: 28),
              Text(
                'Colour family',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose from 18 available colour families.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: AppPalette.colorFamilies.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.12,
                ),
                itemBuilder: (context, index) {
                  final family = AppPalette.colorFamilies.keys.elementAt(index);

                  final familyColors = AppPalette.colorFamilies[family]!;

                  final color = familyColors[600]!;
                  final selected = selectedFamily == family;

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => controller.setColorFamily(family),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? scheme.primary
                                : scheme.outlineVariant,
                            width: selected ? 2.5 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: scheme.onSurface.withValues(
                                    alpha: 0.12,
                                  ),
                                ),
                              ),
                              child: selected
                                  ? Icon(
                                      Icons.check_rounded,
                                      color: _shadeTextColor(color),
                                      size: 21,
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 8),
                            Flexible(
                              child: Text(
                                _familyLabel(family),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: selected
                                      ? FontWeight.w900
                                      : FontWeight.w600,
                                  color: selected
                                      ? scheme.primary
                                      : scheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Colour shade',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: selectedColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Text(
                        '$selectedShade',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Select a shade for ${_familyLabel(selectedFamily)}.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: AppPalette.shadeLabels.keys.map((shade) {
                  final selected = selectedShade == shade;

                  final color =
                      AppPalette.colorFamilies[selectedFamily]![shade]!;

                  return Tooltip(
                    message: '${_familyLabel(selectedFamily)} $shade',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () => controller.setColorShade(shade),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: selected
                                ? scheme.onSurface
                                : scheme.outlineVariant.withValues(alpha: 0.45),
                            width: selected ? 3 : 1,
                          ),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.35),
                                    blurRadius: 9,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$shade',
                          style: TextStyle(
                            color: _shadeTextColor(color),
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: scheme.primary),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Your selected appearance is saved automatically.',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 12,
        ),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.15),
          child: Icon(icon, color: theme.colorScheme.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(subtitle),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
