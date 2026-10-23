import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libre_photo_frame/ui/screens/settings/settings_widgets.dart';

void main() {
  Widget buildApp(int? level) {
    const content = SettingsEntry(level: 2, child: Text('entry'));
    final body = level == null
        ? content
        : SettingsLevelScope(level: level, child: content);

    return MaterialApp(home: Scaffold(body: body));
  }

  testWidgets('shows an entry from its level on', (tester) async {
    await tester.pumpWidget(buildApp(1));
    expect(find.text('entry'), findsNothing);

    await tester.pumpWidget(buildApp(2));
    expect(find.text('entry'), findsOneWidget);

    await tester.pumpWidget(buildApp(3));
    expect(find.text('entry'), findsOneWidget);
  });

  testWidgets('shows every entry without a scope', (tester) async {
    await tester.pumpWidget(buildApp(null));
    expect(find.text('entry'), findsOneWidget);
  });
}
