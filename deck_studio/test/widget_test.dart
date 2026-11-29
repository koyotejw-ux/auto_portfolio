import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/main.dart';

void main() {
  testWidgets('DeckStudio desktop app smoke test', (WidgetTester tester) async {
    // Set desktop window resolution (1440x900)
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(const DeckStudioApp());
    await tester.pumpAndSettle();

    expect(find.text('Drafts'), findsOneWidget);
    expect(find.text('File'), findsOneWidget);
    expect(find.text('Assets'), findsOneWidget);
    expect(find.text('Layers'), findsOneWidget);
    expect(find.text('Design'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Variables'), findsOneWidget);

    addTearDown(tester.view.resetPhysicalSize);
  });
}
