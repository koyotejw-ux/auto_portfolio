import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/models/deck_model.dart';
import 'package:deck_studio/widgets/canvas_editor.dart';

void main() {
  testWidgets('CanvasEditor supports Figma Alt+Drag duplicate, Shift axis lock, and on-canvas corner radius handle',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final box = DeckElement(
      id: 'box_1',
      type: ElementType.shape,
      name: 'CardBox',
      x: 120,
      y: 120,
      width: 240,
      height: 160,
      boxStyle: DeckBoxStyle(
        backgroundColor: const Color(0xFF1E293B),
        borderRadius: 12,
      ),
      props: const {'title': 'Card'},
    );

    final slide = DeckSlide(
      id: 's1',
      title: 'Figma UX Test',
      pageNumber: 1,
      backgroundColor: const Color(0xFF0F172A),
      elements: [box],
    );

    DeckElement? selected = box;
    Set<String> selectedIds = {box.id};

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (ctx, setS) => CanvasEditor(
              slide: slide,
              selectedElement: selected,
              selectedElementIds: selectedIds,
              zoomScale: 1.0,
              onElementSelected: (e) => setS(() => selected = e),
              onMultiSelectChanged: (ids) => setS(() => selectedIds = ids),
              onSlideModified: () => setS(() {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. On-canvas Corner Radius handle is visible for selected shape
    final radiusTooltip = find.byTooltip('드래그하여 모서리 라운딩 조절 (12px)');
    expect(radiusTooltip, findsOneWidget);

    // Drag the corner radius handle diagonally to increase borderRadius
    await tester.timedDrag(radiusTooltip, const Offset(60, 60), const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(box.boxStyle.borderRadius, greaterThan(12.0));

    // 2. Alt+Drag duplicates element cleanly
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.timedDrag(find.text('Card').first, const Offset(80, 0), const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    expect(slide.elements.length, equals(2));

    // 3. Shift+Drag locks movement to dominant axis
    final cloned = slide.elements.last;
    final startY = cloned.y;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.timedDrag(find.text('Card').last, const Offset(100, 16), const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect((cloned.y - startY).abs(), lessThanOrEqualTo(6.0));
  });
}
