import 'dart:io';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/main.dart';
import 'package:deck_studio/models/deck_model.dart';
import 'package:deck_studio/utils/all_in_one_exporter.dart';
import 'package:deck_studio/widgets/command_palette_modal.dart';
import 'package:deck_studio/widgets/prototype_player_modal.dart';

void main() {
  group('Pro UX/UI Features — Command Palette, Prototype Player & All-in-One Package', () {
    test('exports complete All-in-One Release & Portfolio Package', () async {
      final tempDir = Directory.systemTemp.createTempSync('deck_allinone_');
      try {
        final proj = PortfolioProject(
          title: 'ProDemoApp',
          author: 'DeckStudio',
          slides: [
            DeckSlide(
              id: 's1',
              title: '1. 홈 화면',
              pageNumber: 1,
              elements: [
                DeckElement(
                  id: 'btn1',
                  type: ElementType.shape,
                  name: '시작 버튼',
                  x: 100,
                  y: 100,
                  width: 240,
                  height: 60,
                  props: {'title': '시작하기', 'prototypeTargetSlideId': 's2', 'prototypeTransition': 'slide'},
                ),
              ],
            ),
            DeckSlide(id: 's2', title: '2. 상세 화면', pageNumber: 2, elements: []),
          ],
        );

        final res = await AllInOneExporter.exportAllInOnePackage(
          project: proj,
          projectRoot: Directory.current.path,
          outputRoot: tempDir.path,
        );
        expect(res.files.length, 6);
        expect(File('${res.packageDir}/01_Architecture/UX_Flowchart.mmd').existsSync(), isTrue);
        expect(File('${res.packageDir}/01_Architecture/IA_Tree.mmd').existsSync(), isTrue);
        expect(File('${res.packageDir}/02_Design_System/design_tokens.w3c.json').existsSync(), isTrue);
        expect(File('${res.packageDir}/03_Store_Release/google_play_release_notes.txt').existsSync(), isTrue);
        expect(File('${res.packageDir}/04_Portfolio_Spec/PROJECT_SUMMARY.md').existsSync(), isTrue);
        expect(File('${res.packageDir}/05_Backup/deck_project.json').existsSync(), isTrue);
      } finally {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      }
    });

    testWidgets('CommandPaletteModal filters and executes selected command', (WidgetTester tester) async {
      bool ran3d = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: CommandPaletteModal(
              actions: [
                CommandPaletteAction(id: 'a', title: '3D 엔진 스튜디오', category: 'Studio', icon: Icons.view_in_ar, onExecute: () => ran3d = true),
                CommandPaletteAction(id: 'b', title: 'React 불러오기', category: 'File', icon: Icons.code, onExecute: () {}),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '3D');
      await tester.pumpAndSettle();
      expect(find.text('3D 엔진 스튜디오'), findsOneWidget);
      expect(find.text('React 불러오기'), findsNothing);

      await tester.tap(find.text('3D 엔진 스튜디오'));
      await tester.pumpAndSettle();
      expect(ran3d, isTrue);
    });

    testWidgets('PrototypePlayerModal navigates to target slide when linked element is clicked', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final proj = PortfolioProject(
        title: 'ProtoTest',
        author: 'Tester',
        slides: [
          DeckSlide(
            id: 's1',
            title: '홈 화면',
            pageNumber: 1,
            elements: [
              DeckElement(
                id: 'go_detail',
                type: ElementType.shape,
                name: '상세로 이동',
                x: 400,
                y: 400,
                width: 400,
                height: 120,
                props: {'title': '상세 화면 열기', 'prototypeTargetSlideId': 's2', 'prototypeTransition': 'fade'},
              ),
            ],
          ),
          DeckSlide(
            id: 's2',
            title: '상세 화면',
            pageNumber: 2,
            elements: [
              DeckElement(id: 'detail_txt', type: ElementType.text, name: '상세 타이틀', x: 300, y: 300, width: 500, height: 100, props: {'title': '상세 화면 도착!'}),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(body: PrototypePlayerModal(project: proj)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('홈 화면'), findsOneWidget);
      await tester.tap(find.text('상세 화면 열기'));
      await tester.pumpAndSettle();
      expect(find.text('상세 화면 도착!'), findsOneWidget);
    });

    testWidgets('Hand tool (H) pans viewport smoothly and Inspector alignment bar works without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const DeckStudioApp());
      await tester.pumpAndSettle();

      // Press H to activate Hand tool
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      await tester.pumpAndSettle();

      // Verify Hand Tool HUD pill appears
      expect(find.textContaining('Hand Tool (H)'), findsOneWidget);

      // Hover mouse over canvas -> custom Figma Hand pointer must render immediately
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(700, 450));
      await mouse.moveTo(const Offset(720, 450));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('figma_hand_cursor')), findsOneWidget);

      // Drag center of canvas in Hand mode (should pan without errors or selecting)
      await tester.dragFrom(const Offset(720, 450), const Offset(120, 80));
      await tester.pumpAndSettle();

      // Press V to return to Select tool -> hand cursor & HUD pill disappear
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('figma_hand_cursor')), findsNothing);
      expect(find.textContaining('Hand Tool (H)'), findsNothing);

      // Select a layer in left panel to verify Inspector alignment bar renders cleanly
      final layerMatch = find.textContaining('메트릭');
      if (layerMatch.evaluate().isNotEmpty) {
        await tester.tap(layerMatch.first);
        await tester.pumpAndSettle();
        expect(find.byTooltip('좌측 정렬 (Alt+A)'), findsOneWidget);
        expect(find.byTooltip('수평 중앙 정렬 (Alt+H)'), findsOneWidget);
      }
    });
  });
}
