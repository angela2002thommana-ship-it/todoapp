import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme_controller.dart';

class AdvancedThemingScreen extends StatelessWidget {
  const AdvancedThemingScreen({super.key});

  static const Map<String, String> componentNames = {
    'appBar': 'App Bar',
    'background': 'App Background',
    'card': 'Task Cards',
    'text': 'Text',
    'button': 'Buttons',
    'icon': 'Icons',
    'fab': 'Floating Action Button',
    'progress': 'Progress Indicators',
  };

  static const Map<String, String> islandNames = {
    'dynamicIslandBackground': 'Island Background',
    'dynamicIslandText': 'Island Text',
    'dynamicIslandIcon': 'Island Icon',
    'dynamicIslandBorder': 'Island Border',
    'dynamicIslandGlow': 'Island Glow',
  };

  @override
  Widget build(BuildContext context) {
    final controller = AppThemeController.instance;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Advanced Theming',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
            children: [
              _introCard(scheme),
              const SizedBox(height: 24),

              _sectionTitle(
                'Interface Customisation',
                'Customise the appearance of your app.',
                Icons.palette_rounded,
              ),
              const SizedBox(height: 12),

              ...componentNames.entries.map(
                (entry) =>
                    _componentTile(context, controller, entry.key, entry.value),
              ),

              const SizedBox(height: 26),

              _sectionTitle(
                'Dynamic Island',
                'Control its appearance and behaviour.',
                Icons.dynamic_feed_rounded,
              ),
              const SizedBox(height: 12),

              _dynamicIslandSettings(context, controller),

              const SizedBox(height: 16),

              _islandPreview(context, controller),

              const SizedBox(height: 20),

              ...islandNames.entries.map(
                (entry) =>
                    _componentTile(context, controller, entry.key, entry.value),
              ),

              const SizedBox(height: 28),

              _resetButton(context, controller),
            ],
          ),
        );
      },
    );
  }

  Widget _introCard(ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [
            scheme.primary.withValues(alpha: 0.22),
            scheme.secondary.withValues(alpha: 0.10),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.tune_rounded, color: scheme.primary, size: 28),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Make it yours',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                SizedBox(height: 5),
                Text(
                  'Personalise individual app components '
                  'without changing your global colour palette.',
                  style: TextStyle(fontSize: 12, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _componentTile(
    BuildContext context,
    AppThemeController controller,
    String component,
    String name,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final customColor = controller.componentColor(component);

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: customColor ?? scheme.primary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          customColor == null ? 'Using global theme' : 'Custom colour selected',
          style: const TextStyle(fontSize: 11),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => _showColorPicker(context, controller, component, name),
      ),
    );
  }

  Widget _dynamicIslandSettings(
    BuildContext context,
    AppThemeController controller,
  ) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Enable Dynamic Island',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text(
              'Allow the floating task and timer display.',
              style: TextStyle(fontSize: 12),
            ),
            value: controller.dynamicIslandEnabled,
            activeTrackColor: scheme.primary,
            onChanged: (value) async {
              await controller.setDynamicIslandEnabled(value);

              if (!value) {
                try {
                  const channel = MethodChannel(
                    'com.example.todoapp/dynamic_island',
                  );

                  await channel.invokeMethod('hideOverlay');
                } catch (e) {
                  debugPrint('Dynamic Island hide error: $e');
                }
              }
            },
          ),
          if (controller.dynamicIslandEnabled) ...[
            const Divider(height: 24),
            const Text(
              'Display Mode',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 5),
            const Text(
              'Choose when the Dynamic Island should appear.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            _modeOption(
              context: context,
              controller: controller,
              mode: DynamicIslandDisplayMode.alwaysVisible,
              title: 'Always Visible',
              description:
                  'Stays visible when idle and displays your '
                  'active task when a timer is running.',
              icon: Icons.visibility_rounded,
            ),
            const SizedBox(height: 10),
            _modeOption(
              context: context,
              controller: controller,
              mode: DynamicIslandDisplayMode.whileTimerRuns,
              title: 'Only While Timer Runs',
              description:
                  'Appears when a task timer starts and hides '
                  'when the timer stops.',
              icon: Icons.timer_rounded,
            ),
          ],
        ],
      ),
    );
  }

  Widget _modeOption({
    required BuildContext context,
    required AppThemeController controller,
    required DynamicIslandDisplayMode mode,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final selected = controller.dynamicIslandDisplayMode == mode;

    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: () => controller.setDynamicIslandDisplayMode(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: 0.12)
              : scheme.surface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected
                ? scheme.primary
                : scheme.outlineVariant.withValues(alpha: 0.5),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 23,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: selected ? scheme.primary : scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _islandPreview(BuildContext context, AppThemeController controller) {
    final scheme = Theme.of(context).colorScheme;

    final background =
        controller.componentColor('dynamicIslandBackground') ??
        const Color(0xFF171717);

    final foreground =
        controller.componentColor('dynamicIslandText') ?? Colors.white;

    final iconColor =
        controller.componentColor('dynamicIslandIcon') ?? scheme.primary;

    final borderColor =
        controller.componentColor('dynamicIslandBorder') ??
        scheme.primary.withValues(alpha: 0.4);

    final glowColor =
        controller.componentColor('dynamicIslandGlow') ??
        scheme.primary.withValues(alpha: 0.2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Preview',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
        ),
        const SizedBox(height: 12),
        Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 310),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: borderColor, width: 1.5),
              boxShadow: [
                BoxShadow(color: glowColor, blurRadius: 22, spreadRadius: 2),
              ],
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: iconColor, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MY TODO LIST',
                        style: TextStyle(
                          color: foreground,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        controller.isDynamicIslandTimerOnly
                            ? 'Waiting for a timer'
                            : 'Your day, under control',
                        style: TextStyle(
                          color: foreground.withValues(alpha: 0.7),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.keyboard_arrow_down_rounded, color: foreground),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'Illustrative preview — Android overlay is configured separately.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Future<void> _showColorPicker(
    BuildContext context,
    AppThemeController controller,
    String component,
    String componentName,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    componentName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Choose a colour family and shade.',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Colour Families',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: AppPalette.colorFamilies.entries.map((entry) {
                      final color = entry.value[500]!;
                      final selected =
                          controller.componentColor(component) == color;

                      return InkWell(
                        borderRadius: BorderRadius.circular(30),
                        onTap: () {
                          controller.setComponentColor(component, color);
                        },
                        child: Container(
                          width: 39,
                          height: 39,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? scheme.onSurface
                                  : scheme.outlineVariant,
                              width: selected ? 3 : 1,
                            ),
                          ),
                          child: selected
                              ? const Icon(
                                  Icons.check,
                                  size: 19,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Choose Shade',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: AppPalette.shadeLabels.keys.map((shade) {
                      final color = AppPalette
                          .colorFamilies[controller.colorFamily]![shade]!;

                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          controller.setComponentColor(component, color);
                        },
                        child: Container(
                          width: 53,
                          height: 53,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$shade',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: color.computeLuminance() > 0.45
                                  ? Colors.black
                                  : Colors.white,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        controller.clearComponentColor(component);
                        Navigator.pop(sheetContext);
                      },
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Use Global Theme'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _resetButton(BuildContext context, AppThemeController controller) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () async {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) {
              return AlertDialog(
                title: const Text('Reset Advanced Theme?'),
                content: const Text(
                  'This will clear your custom component colours '
                  'and restore Dynamic Island to its default settings. '
                  'Your global theme will remain unchanged.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Reset'),
                  ),
                ],
              );
            },
          );

          if (confirmed == true) {
            await controller.resetAdvancedTheme();
          }
        },
        icon: const Icon(Icons.restart_alt_rounded),
        label: const Text('Reset Advanced Theme'),
      ),
    );
  }
}
