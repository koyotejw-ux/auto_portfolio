import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/utils/flutter_live_capture_service.dart';
import 'package:deck_studio/utils/flutter_project_parser.dart';
import 'package:deck_studio/widgets/canvas_editor.dart';

void main() {
  const projectRoot = r'D:\097.flutter_project\average_down_calculator';
  const outDirPath = r'D:\097.flutter_project\auto_portfolio\deck_studio\.e2e_compare';

  test('1. Capture ALL pages of average_down_calculator in Korean locale with precached images', () async {
    final cacheDir = Directory(FlutterLiveCaptureService.getCacheDir(projectRoot));
    if (cacheDir.existsSync()) {
      for (final f in cacheDir.listSync()) {
        try {
          f.deleteSync(recursive: true);
        } catch (_) {}
      }
    }

    final files = await FlutterProjectParser.findScreenFiles(projectRoot);
    final pageFiles = <File>[];
    for (final f in files) {
      final parsed = FlutterProjectParser.parseDartFile(f);
      if (parsed != null && parsed.category == FlutterComponentCategory.page) {
        pageFiles.add(f);
      }
    }

    print('[E2E] Capturing ${pageFiles.length} pages from average_down_calculator...');
    final captured = await FlutterLiveCaptureService.captureScreens(
      projectRoot: projectRoot,
      screenFiles: pageFiles,
      onLog: (log) => print('[LIVE] $log'),
    );

    print('[E2E] Total live captured pages: ${captured.length} / ${pageFiles.length}');
    for (final e in captured.entries) {
      final sz = File(e.value.imagePath).lengthSync();
      print('  ✓ ${e.value.screenName}: $sz bytes, ${e.value.widgets.length} editable overlays');
    }
    expect(captured.length, greaterThanOrEqualTo(5));
  }, timeout: const Timeout(Duration(minutes: 3)));

  testWidgets('2. Render DeckStudio CanvasEditor with loaded HomeScreen & capture screenshot', (WidgetTester tester) async {
    // Load fonts inside runAsync so fakeAsync doesn't block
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

    final homeFile = File('$projectRoot/lib/screens/home_screen.dart');
    final parsedHome = FlutterProjectParser.parseDartFile(homeFile)!;
    final homeSlide = parsedHome.toDeckSlide(1);

    expect(homeSlide.elements.first.props['isLiveCaptured'], isTrue);
    print('[E2E] HomeScreen loaded into DeckStudio slide with ${homeSlide.elements.length} elements');

    final outDir = Directory(outDirPath);
    if (!outDir.existsSync()) outDir.createSync(recursive: true);

    tester.view.physicalSize = const Size(1400, 920);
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
              width: 1400,
              height: 920,
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: 1920,
                  height: 960,
                  child: CanvasEditor(
                    slide: homeSlide,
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

    // Precache the live screenshot Image.file inside CanvasEditor
    await tester.runAsync(() async {
      final imgPath = homeSlide.elements.first.props['screenshotPath'] as String?;
      if (imgPath != null && File(imgPath).existsSync() && boundaryKey.currentContext != null) {
        await precacheImage(FileImage(File(imgPath)), boundaryKey.currentContext!);
      }
      await Future.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final boundary = boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final ui.Image img = await tester.runAsync(() => boundary.toImage(pixelRatio: 1.5)) ?? await boundary.toImage(pixelRatio: 1.5);
    final byteData = await tester.runAsync(() => img.toByteData(format: ui.ImageByteFormat.png));

    final deckOutPath = '$outDirPath/deckstudio_loaded_HomeScreen.png';
    File(deckOutPath).writeAsBytesSync(byteData!.buffer.asUint8List());
    print('[E2E] DeckStudio Canvas Screenshot saved: $deckOutPath (${File(deckOutPath).lengthSync()} bytes)');

    FlutterError.onError = origErr;
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
