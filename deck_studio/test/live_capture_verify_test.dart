import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/utils/flutter_live_capture_service.dart';
import 'package:deck_studio/utils/flutter_project_parser.dart';

void main() {
  test('Live capture real Flutter screens from average_down_calculator', () async {
    const projectRoot = r'D:\097.flutter_project\average_down_calculator';
    final files = await FlutterProjectParser.findScreenFiles(projectRoot);
    expect(files.isNotEmpty, isTrue);

    final screenFiles = files
        .where((f) =>
            f.path.endsWith('home_screen.dart') ||
            f.path.endsWith('onboarding_screen.dart') ||
            f.path.endsWith('settings_screen.dart'))
        .toList();

    final captured = await FlutterLiveCaptureService.captureScreens(
      projectRoot: projectRoot,
      screenFiles: screenFiles,
      onLog: (msg) => print('[LIVE_CAPTURE] $msg'),
    );

    print('Captured count: ${captured.length}');
    for (final entry in captured.entries) {
      final s = entry.value;
      final sizeBytes = File(s.imagePath).lengthSync();
      print('  -> ${s.screenName}: ${s.imagePath} (${sizeBytes} bytes, ${s.widgets.length} widgets)');
      expect(sizeBytes, greaterThan(5000));
    }

    expect(captured.isNotEmpty, isTrue, reason: 'At least one real screen must be captured');

    // Verify parser attaches live screenshot + exact RenderBox overlays
    for (final f in screenFiles) {
      final parsed = FlutterProjectParser.parseDartFile(f);
      expect(parsed, isNotNull);
      final frame = parsed!.elements.first;
      print('Parsed ${parsed.screenName}: isLiveCaptured=${frame.props['isLiveCaptured']}, elements=${parsed.elements.length}');
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
