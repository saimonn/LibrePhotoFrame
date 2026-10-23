import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Caps the width of a dropdown in a settings row.
///
/// A control that stretches across a wide tablet looks disconnected from its
/// label, and a narrow phone row must not hand most of its width to the
/// control either, so the width never exceeds a share of the screen.
Widget boundedDropdown(BuildContext context, Widget child) {
  final maxWidth = math.min(170.0, MediaQuery.sizeOf(context).width * 0.4);

  return ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: child,
  );
}

/// Settings level selected at the top of the settings screen.
///
/// 1 shows the essential settings only, 3 shows everything. Rows that are not
/// wrapped in a [SettingsEntry] are always shown, so a new setting appears at
/// level 3 without having to be tagged.
class SettingsLevelScope extends InheritedWidget {
  const SettingsLevelScope({
    super.key,
    required this.level,
    required super.child,
  });

  final int level;

  /// The selected level, 3 (all settings) when there is no scope around.
  static int of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<SettingsLevelScope>();
    return scope?.level ?? 3;
  }

  @override
  bool updateShouldNotify(SettingsLevelScope oldWidget) =>
      level != oldWidget.level;
}

/// Shows [child] from [level] on, and nothing below it.
class SettingsEntry extends StatelessWidget {
  const SettingsEntry({super.key, required this.level, required this.child});

  /// Level the row starts at: 2 for the common settings, 3 for the advanced
  /// ones.
  final int level;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SettingsLevelScope.of(context) >= level
        ? child
        : const SizedBox.shrink();
  }
}
