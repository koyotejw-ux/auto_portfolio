import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/models/deck_model.dart';
import 'package:deck_studio/utils/flutter_hot_reload_service.dart';
import 'package:deck_studio/utils/studio_3d_service.dart';
import 'package:deck_studio/utils/unity_ui_editor_service.dart';
import 'package:deck_studio/widgets/canvas_editor.dart';

void main() {
  group('5 Pro Workflow Upgrades Verification', () {
    test('1. FlutterHotReloadService validates project root and handles safe reload calls', () async {
      final hr = FlutterHotReloadService.instance;
      expect(hr.isRunning, isFalse);
      expect(hr.hotReload(), isFalse);

      final tmpDir = Directory.systemTemp.createTempSync('hr_invalid_');
      try {
        final started = await hr.start(projectRoot: tmpDir.path);
        expect(started, isFalse);
        expect(hr.state, equals(HotReloadState.error));
      } finally {
        await hr.stop();
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      }
    });

    test('2. Figma Distribute Horizontal/Vertical Spacing + Batch Style + Rotation Serialization', () {
      final e1 = DeckElement(id: 'a', type: ElementType.shape, name: 'A', x: 0, y: 0, width: 100, height: 50, rotation: 15, props: const {});
      final e2 = DeckElement(id: 'b', type: ElementType.shape, name: 'B', x: 120, y: 20, width: 100, height: 50, props: const {});
      final e3 = DeckElement(id: 'c', type: ElementType.shape, name: 'C', x: 400, y: 250, width: 100, height: 50, props: const {});
      final slide = DeckSlide(id: 's1', title: 'DistTest', pageNumber: 1, elements: [e1, e2, e3]);

      // Horizontal distribute: total span 500, total width 300 -> gap = 100 -> b.x should become 200
      expect(slide.distributeElements({'a', 'b', 'c'}, horizontal: true), isTrue);
      expect(e2.x, closeTo(200.0, 0.01));

      // Vertical distribute: total span 300, total height 150 -> gap = 75 -> b.y should become 125
      expect(slide.distributeElements({'a', 'b', 'c'}, horizontal: false), isTrue);
      expect(e2.y, closeTo(125.0, 0.01));

      // Batch apply style
      final count = slide.batchApplyStyle(
        {'a', 'b', 'c'},
        backgroundColor: const Color(0xFF0052FF),
        borderRadius: 20,
        fontSize: 18,
      );
      expect(count, equals(3));
      expect(e3.boxStyle.borderRadius, equals(20.0));
      expect(e2.textStyle.fontSize, equals(18.0));

      // Rotation serialization round-trip
      final restored = DeckElement.fromJson(e1.toJson());
      expect(restored.rotation, equals(15.0));
    });

    testWidgets('3. Figma On-Canvas Rotation Handle rotates element (with Shift 15° snap)', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final box = DeckElement(
        id: 'rot_box',
        type: ElementType.shape,
        name: 'RotBox',
        x: 160,
        y: 160,
        width: 200,
        height: 120,
        props: const {'title': 'RotateMe'},
      );
      final slide = DeckSlide(id: 's_rot', title: 'RotTest', pageNumber: 1, elements: [box]);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (ctx, setS) => CanvasEditor(
                slide: slide,
                selectedElement: box,
                selectedElementIds: {box.id},
                zoomScale: 1.0,
                onElementSelected: (_) {},
                onMultiSelectChanged: (_) {},
                onSlideModified: () => setS(() {}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final rotHandle = find.byTooltip('드래그하여 회전 (0° · Shift 15° 스냅)');
      expect(rotHandle, findsOneWidget);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.timedDrag(rotHandle, const Offset(60, 0), const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(box.rotation % 15.0, closeTo(0.0, 0.001));
      expect(box.rotation, isNot(equals(0.0)));
    });

    test('4. 3D PBR 4-Map Suite + ORM Channel-Packed PNG generation', () {
      const w = 24, h = 24;
      final rgba = Uint8List(w * h * 4);
      for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          rgba[i] = (x * 10).clamp(0, 255);
          rgba[i + 1] = (y * 10).clamp(0, 255);
          rgba[i + 2] = 180;
          rgba[i + 3] = 255;
        }
      }

      final suite = Studio3DService.generatePbrMapSuiteFromRgba(width: w, height: h, rgba: rgba);
      expect(suite.normalPng.sublist(0, 4), equals([137, 80, 78, 71]));
      expect(suite.aoPng.sublist(0, 4), equals([137, 80, 78, 71]));
      expect(suite.roughnessPng.sublist(0, 4), equals([137, 80, 78, 71]));
      expect(suite.metallicPng.sublist(0, 4), equals([137, 80, 78, 71]));
      expect(suite.ormPng.sublist(0, 4), equals([137, 80, 78, 71]));

      // Verify ORM channel packing: R == AO, G == Roughness, B == Metallic
      final orm = Studio3DService.decodePngToRgba(suite.ormPng)!;
      final ao = Studio3DService.decodePngToRgba(suite.aoPng)!;
      final rough = Studio3DService.decodePngToRgba(suite.roughnessPng)!;
      final metal = Studio3DService.decodePngToRgba(suite.metallicPng)!;
      expect(orm.rgba[0], equals(ao.rgba[0]));
      expect(orm.rgba[1], equals(rough.rgba[0]));
      expect(orm.rgba[2], equals(metal.rgba[0]));
    });

    test('5. Unity Editor Real-Time Auto-Reload Bridge installs valid AssetPostprocessor C# script', () {
      final tmpDir = Directory.systemTemp.createTempSync('unity_bridge_');
      try {
        final path = UnityUiEditorService.installUnityAutoReloadBridge(tmpDir.path);
        final file = File(path);
        expect(file.existsSync(), isTrue);
        final content = file.readAsStringSync();
        expect(content, contains('class DeckStudioLiveReloadBridge : AssetPostprocessor'));
        expect(content, contains('[InitializeOnLoad]'));
        expect(content, contains('unity_ui_layout.json'));
        expect(content, contains('.deck3d.json'));
      } finally {
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      }
    });
  });
}
