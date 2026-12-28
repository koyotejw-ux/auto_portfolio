import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/models/deck_model.dart';
import 'package:deck_studio/utils/unity_ui_editor_service.dart';
import 'package:deck_studio/widgets/unity_ui_editor_modal.dart';

void main() {
  group('UnityUiEditorService', () {
    test('creates default HUD document and round-trips JSON cleanly', () {
      final doc = UnityUiEditorService.createDefaultHudDocument();
      expect(doc.elements.length, greaterThanOrEqualTo(6));

      final encoded = UnityUiEditorService.encodePrettyJson(doc);
      final temp = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}test_unity_ui_layout.json',
      );
      temp.writeAsStringSync(encoded);
      try {
        final loaded = UnityUiEditorService.loadFromFile(temp.path);
        expect(loaded.elements.length, doc.elements.length);
        expect(loaded.elements.first.id, 'DistanceBox');
        expect(loaded.referenceWidth, 1280);
        expect(loaded.referenceHeight, 720);
      } finally {
        if (temp.existsSync()) temp.deleteSync();
      }
    });

    test('scans real cliff_edge_drive Unity C# HUD panels when present', () {
      const cliffRoot = r'D:\097.flutter_project\cliff_edge_drive';
      if (!Directory(cliffRoot).existsSync()) return;

      final scanned = UnityUiEditorService.scanFromUnityProject(cliffRoot);
      expect(scanned, isNotNull);
      expect(scanned!.elements, isNotEmpty);
    });

    test('creates brand-new uGUI Canvas, all 8 uGUI widget types, C# builder script, and Prefab YAML round-trip', () {
      final doc = UnityUiEditorService.createNewUguiCanvas(
        canvasName: 'MainMenuCanvas',
        referenceWidth: 1920,
        referenceHeight: 1080,
      );
      expect(doc.elements.length, equals(3));

      // Add every uGUI widget type
      for (final t in ['panel', 'button', 'text', 'image', 'slider', 'toggle', 'inputField', 'scrollView']) {
        doc.elements.add(UnityUiEditorService.createUguiWidget(t, doc.elements.length + 1));
      }

      // Generate C# uGUI Builder Script
      final cs = UnityUiEditorService.generateUnityUguiCSharpScript(doc);
      expect(cs, contains('class MainMenuCanvas : MonoBehaviour'));
      expect(cs, contains('CanvasScaler.ScaleMode.ScaleWithScreenSize'));
      expect(cs, contains('AddComponent<Button>()'));
      expect(cs, contains('AddComponent<Slider>()'));
      expect(cs, contains('AddComponent<Toggle>()'));
      expect(cs, contains('AddComponent<TMP_InputField>()'));
      expect(cs, contains('AddComponent<ScrollRect>()'));
      expect(cs, contains('AddComponent<VerticalLayoutGroup>()'));
      expect(cs, contains('AddComponent<Outline>()'));
      expect(cs, contains('AddComponent<Shadow>()'));
      expect(cs, contains('public void OnClickStartGame()'));

      // Generate .prefab YAML -> round-trip import
      final prefabYaml = UnityUiEditorService.generateUnityUguiPrefabYaml(doc);
      expect(prefabYaml, contains('%YAML 1.1'));
      expect(prefabYaml, contains('RectTransform:'));

      final tmpDir = Directory.systemTemp.createTempSync('unity_ugui_prefab_');
      try {
        final prefabFile = File('${tmpDir.path}/MainMenuCanvas.prefab')..writeAsStringSync(prefabYaml);
        final imported = UnityUiEditorService.importFromUnityPrefabYaml(prefabFile.path);
        expect(imported, isNotNull);
        expect(imported!.elements.length, equals(doc.elements.length));
        expect(imported.elements.any((e) => e.id == 'PrimaryActionBtn'), isTrue);
      } finally {
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      }
    });

    testWidgets('UnityUiEditorModal renders uGUI creator palette, stretch presets, and C#/Prefab export buttons cleanly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const Scaffold(body: UnityUiEditorModal()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('신규 uGUI'), findsOneWidget);
      expect(find.text('C# 내보내기'), findsOneWidget);
      expect(find.text('Prefab 저장'), findsOneWidget);
      expect(find.text('+Button'), findsOneWidget);
      expect(find.text('+Slider'), findsOneWidget);

      // Tap '+Slider' to add a new uGUI Slider widget
      await tester.tap(find.text('+Slider'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Slider_'), findsWidgets);
    });

    test('converts Figma DeckSlide (Constraints, AutoLayout, Text, Button, Image, Slider) into Unity uGUI + C#', () {
      final figmaSlide = DeckSlide(
        id: 'figma_1',
        title: '[Figma] GameLobbyScreen',
        pageNumber: 1,
        backgroundColor: const Color(0xFF0F172A),
        elements: [
          DeckElement(
            id: 'f_bg',
            type: ElementType.shape,
            name: 'LobbyCard',
            x: 100,
            y: 40,
            width: 400,
            height: 600,
            autoLayoutDirection: AutoLayoutDirection.vertical,
            autoLayoutSpacing: 14,
            autoLayoutPadding: 20,
            horizontalAnchor: HorizontalAnchor.center,
            verticalAnchor: VerticalAnchor.center,
            boxStyle: DeckBoxStyle(
              backgroundColor: const Color(0xFF1E293B),
              borderColor: const Color(0xFF38BDF8),
              borderWidth: 2,
              hasShadow: true,
            ),
            props: const {},
          ),
          DeckElement(
            id: 'f_title',
            type: ElementType.text,
            name: 'LobbyTitle',
            x: 130,
            y: 80,
            width: 340,
            height: 44,
            textStyle: DeckTextStyle(fontSize: 28, color: Colors.white, textAlign: TextAlignOption.center),
            props: {'title': 'CLIFF EDGE DRIVE'},
          ),
          DeckElement(
            id: 'f_btn',
            type: ElementType.button,
            name: 'PlayStartBtn',
            x: 140,
            y: 540,
            width: 320,
            height: 56,
            horizontalAnchor: HorizontalAnchor.leftAndRight,
            verticalAnchor: VerticalAnchor.bottom,
            boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF0052FF), hasShadow: true),
            props: {'title': 'RACE START', 'isButton': true},
          ),
          DeckElement(
            id: 'f_hp',
            type: ElementType.shape,
            name: 'BoostSlider',
            x: 140,
            y: 480,
            width: 320,
            height: 24,
            boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF10B981)),
            props: const {},
          ),
          DeckElement(
            id: 'f_img',
            type: ElementType.image,
            name: 'CarThumb',
            x: 150,
            y: 160,
            width: 300,
            height: 180,
            props: {'imagePath': '/assets/car.png'},
          ),
        ],
      );

      final uguiDoc = UnityUiEditorService.convertDeckSlideToUnityUgui(figmaSlide);
      expect(uguiDoc.canvasName, equals('GameLobbyScreen'));
      expect(uguiDoc.elements.length, equals(5));

      final card = uguiDoc.elements.firstWhere((e) => e.id == 'LobbyCard');
      expect(card.layoutGroup, equals('Vertical'));
      expect(card.layoutSpacing, equals(14.0));
      expect(card.outlineThickness, equals(2.0));
      expect(card.hasShadow, isTrue);

      final btn = uguiDoc.elements.firstWhere((e) => e.id == 'PlayStartBtn');
      expect(btn.category, equals('button'));
      expect(btn.isStretchedX, isTrue);
      expect(btn.anchorY, equals(0.0));
      expect(btn.onClickAction, equals('OnClick_PlayStartBtn'));

      final slider = uguiDoc.elements.firstWhere((e) => e.id == 'BoostSlider');
      expect(slider.category, equals('slider'));

      final img = uguiDoc.elements.firstWhere((e) => e.id == 'CarThumb');
      expect(img.category, equals('image'));
      expect(img.spritePath, equals('/assets/car.png'));

      final cs = UnityUiEditorService.generateUnityUguiCSharpScript(uguiDoc);
      expect(cs, contains('public void OnClick_PlayStartBtn()'));
      expect(cs, contains('AddComponent<VerticalLayoutGroup>()'));
      expect(cs, contains('AddComponent<Slider>()'));
    });

    testWidgets('UnityUiEditorModal supports 1-click Figma->uGUI conversion button', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final slide = DeckSlide(
        id: 's_fig',
        title: '[Figma] HudMock',
        pageNumber: 1,
        backgroundColor: const Color(0xFF0F172A),
        elements: [
          DeckElement(
            id: 'b1',
            type: ElementType.button,
            name: 'NitroBtn',
            x: 40,
            y: 40,
            width: 180,
            height: 54,
            props: {'title': 'NITRO'},
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(body: UnityUiEditorModal(activeFigmaSlide: slide)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Figma→uGUI'), findsOneWidget);
      await tester.tap(find.text('Figma→uGUI'));
      await tester.pumpAndSettle();
      expect(find.text('NitroBtn'), findsWidgets);
    });
  });
}
