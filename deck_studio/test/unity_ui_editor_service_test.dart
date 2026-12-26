import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
  });
}
