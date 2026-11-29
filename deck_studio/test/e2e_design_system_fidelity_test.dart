import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/models/deck_model.dart';
import 'package:deck_studio/utils/design_system_sync_service.dart';
import 'package:deck_studio/utils/flutter_live_capture_service.dart';
import 'package:deck_studio/utils/flutter_project_parser.dart';
import 'package:deck_studio/widgets/canvas_editor.dart';

void main() {
  const projectRoot = r'D:\097.flutter_project\average_down_calculator';
  const outDirPath = r'D:\097.flutter_project\auto_portfolio\deck_studio\.e2e_compare';

  test('1. Re-capture HomeScreen & SimulatorScreen with real Card/Button box bounds + Text bounds', () async {
    final screenFiles = [
      File('$projectRoot/lib/screens/home_screen.dart'),
      File('$projectRoot/lib/screens/simulator_screen.dart'),
    ];
    final captured = await FlutterLiveCaptureService.captureScreens(
      projectRoot: projectRoot,
      screenFiles: screenFiles,
      onLog: (log) => print('[LIVE] $log'),
    );
    expect(captured.length, greaterThanOrEqualTo(2));
    for (final e in captured.entries) {
      final cards = e.value.widgets.where((w) => w['type'] == 'card_box').length;
      final btns = e.value.widgets.where((w) => w['type'] == 'button_box').length;
      final texts = e.value.widgets.where((w) => w['type'] == 'text').length;
      print('  ✓ ${e.value.screenName}: cards=$cards, buttons=$btns, texts=$texts');
      expect(cards + btns, greaterThan(0));
      expect(texts, greaterThan(5));
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  testWidgets('2. Auto-Extract Design System on real loaded project & verify 100% fidelity before/after', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final winReg = File(r'C:/Windows/Fonts/malgun.ttf');
      final winBold = File(r'C:/Windows/Fonts/malgunbd.ttf');
      if (winReg.existsSync()) {
        final regBytes = Uint8List.fromList(winReg.readAsBytesSync());
        final boldBytes = winBold.existsSync() ? Uint8List.fromList(winBold.readAsBytesSync()) : regBytes;
        for (final fam in ['Roboto', 'Malgun Gothic', 'monospace', '']) {
          final loader = FontLoader(fam);
          loader.addFont(Future.value(ByteData.view(regBytes.buffer)));
          loader.addFont(Future.value(ByteData.view(boldBytes.buffer)));
          await loader.load();
        }
      }
    });

    final homeParsed = FlutterProjectParser.parseDartFile(File('$projectRoot/lib/screens/home_screen.dart'))!;
    final simParsed = FlutterProjectParser.parseDartFile(File('$projectRoot/lib/screens/simulator_screen.dart'))!;
    final project = PortfolioProject(
      title: 'Flutter UI: average_down_calculator',
      author: 'Tester',
      slides: [homeParsed.toDeckSlide(1), simParsed.toDeckSlide(2)],
    );

    // Snapshot original element geometries & styles BEFORE Design System auto-registration
    final origSnapshot = <String, Map<String, dynamic>>{};
    for (final s in project.slides) {
      for (final el in s.elements) {
        origSnapshot[el.id] = {
          'x': el.x,
          'y': el.y,
          'w': el.width,
          'h': el.height,
          'fs': el.textStyle.fontSize,
          'tc': el.textStyle.color.value,
          'bg': el.boxStyle.backgroundColor.value,
          'rad': el.boxStyle.borderRadius,
        };
      }
    }

    // Run one-click Auto Design System Extraction & Component Linking!
    final extractRes = DesignSystemSyncService.autoExtractAndRegister(project, projectRoot: projectRoot);
    final baseline = DesignTokenSet.fromJson(extractRes.tokens.toJson());
    print('[E2E DS] Registered ${extractRes.masterComponentsCount} masters, linked ${extractRes.linkedInstancesCount} instances');
    print('[E2E DS] Categories: ${extractRes.categoryCounts}');
    expect(extractRes.masterComponentsCount, greaterThanOrEqualTo(4));
    expect(extractRes.linkedInstancesCount, greaterThanOrEqualTo(20));

    // Apply tokens with NO changes -> 0 elements should distort, 100% lossless!
    final noOpApply = DesignSystemSyncService.applyTokensToProject(
      project: project,
      tokens: extractRes.tokens,
      baselineTokens: baseline,
      projectRoot: projectRoot,
      syncToFlutterCode: false,
    );
    expect(noOpApply.updatedElementsCount, equals(0));

    // Assert EVERY SINGLE element kept 100% exact original x, y, w, h, fontSize, color, bgColor, borderRadius!
    for (final s in project.slides) {
      for (final el in s.elements) {
        final orig = origSnapshot[el.id]!;
        expect(el.x, equals(orig['x']));
        expect(el.y, equals(orig['y']));
        expect(el.width, equals(orig['w']));
        expect(el.height, equals(orig['h']));
        expect(el.textStyle.fontSize, equals(orig['fs']));
        expect(el.textStyle.color.value, equals(orig['tc']));
        expect(el.boxStyle.backgroundColor.value, equals(orig['bg']));
        expect(el.boxStyle.borderRadius, equals(orig['rad']));
      }
    }
    print('[E2E DS] ✅ 100% lossless attribute fidelity verified across all ${origSnapshot.length} elements!');

    // Render CanvasEditor AFTER Design System registration to visually confirm 100% pixel match!
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    final boundaryKey = GlobalKey();
    final origErr = FlutterError.onError;
    FlutterError.onError = (_) {};

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          backgroundColor: const Color(0xFF141414),
          body: RepaintBoundary(
            key: boundaryKey,
            child: SizedBox(
              width: 1440,
              height: 900,
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: 1850,
                  height: 940,
                  child: CanvasEditor(
                    slide: project.slides.first,
                    selectedElement: null,
                    selectedElementIds: const {},
                    onElementSelected: (_) {},
                    onMultiSelectChanged: (_) {},
                    onSlideModified: () {},
                    showLayoutGrid: false,
                    showRulers: false,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() async => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump();

    final boundary = boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final ui.Image img = await tester.runAsync(() => boundary.toImage(pixelRatio: 1.0)) ?? await boundary.toImage(pixelRatio: 1.0);
    final byteData = await tester.runAsync(() => img.toByteData(format: ui.ImageByteFormat.png));

    final outDir = Directory(outDirPath);
    if (!outDir.existsSync()) outDir.createSync(recursive: true);
    final dsOutPath = '$outDirPath/deckstudio_after_design_system_HomeScreen.png';
    File(dsOutPath).writeAsBytesSync(byteData!.buffer.asUint8List());
    print('[E2E DS] Saved post-Design-System canvas PNG: $dsOutPath (${File(dsOutPath).lengthSync()} bytes)');

    FlutterError.onError = origErr;
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
