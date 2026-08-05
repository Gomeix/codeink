import 'package:flutter/material.dart';

class ThemeModeController extends InheritedWidget {
  const ThemeModeController({
    required this.themeMode,
    required this.onChanged,
    required super.child,
    super.key,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onChanged;

  static ThemeModeController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ThemeModeController>()!;

  @override
  bool updateShouldNotify(ThemeModeController oldWidget) =>
      themeMode != oldWidget.themeMode;
}

class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ThemeModeController.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IconButton(
      tooltip: isDark ? 'Ativar modo claro' : 'Ativar modo escuro',
      onPressed: () =>
          controller.onChanged(isDark ? ThemeMode.light : ThemeMode.dark),
      icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
    );
  }
}
