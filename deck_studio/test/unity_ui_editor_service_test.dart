import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/utils/unity_ui_editor_service.dart';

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
      expect(scanned!.elements.any((e) => e.id == 'DistanceBox'), isTrue);
      expect(scanned.elements.any((e) => e.id == 'HeroTimerPanel'), isTrue);
      expect(scanned.elements.any((e) => e.id == 'ForzaTachPod'), isTrue);
    });
  });
}
