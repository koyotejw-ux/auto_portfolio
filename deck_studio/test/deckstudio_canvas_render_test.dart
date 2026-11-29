import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/utils/flutter_project_parser.dart';
import 'package:deck_studio/widgets/canvas_editor.dart';

void main() {
  testWidgets('Render DeckStudio CanvasEditor with live-captured HomeScreen', (WidgetTester tester) async {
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

    const projectRoot = r'D:\097.flutter_project\average_down_calculator';
    final homeFile = File('$projectRoot/lib/screens/home_screen.dart');
    final parsedHome = FlutterProjectParser.parseDartFile(homeFile)!;
    final homeSlide = parsedHome.toDeckSlide(1);

    expect(homeSlide.elements.first.props['isLiveCaptured'], isTrue);
    final imgPath = homeSlide.elements.first.props['screenshotPath'] as String;
    expect(File(imgPath).existsSync(), isTrue);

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

    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() async {
      await Future.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump();

    final boundary = boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final ui.Image img = await tester.runAsync(() async {
      return await boundary.toImage(pixelRatio: 1.0);
    }) ?? await boundary.toImage(pixelRatio: 1.0);
    final byteData = await tester.runAsync(() async {
      return await img.toByteData(format: ui.ImageByteFormat.png);
    });

    final outDir = Directory(r'D:\097.flutter_project\auto_portfolio\deck_studio\.e2e_compare');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);
    final deckOutPath = '${outDir.path}/deckstudio_loaded_HomeScreen.png';
    File(deckOutPath).writeAsBytesSync(byteData!.buffer.asUint8List());
    print('[E2E] Saved DeckStudio loaded canvas PNG: $deckOutPath (${File(deckOutPath).lengthSync()} bytes)');

    FlutterError.onError = origErr;
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
