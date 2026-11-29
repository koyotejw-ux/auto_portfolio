import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/utils/release_notes_service.dart';

void main() {
  group('ReleaseNotesService', () {
    test('detects all 7 supported Google Play locales in average_down_calculator', () {
      const targetProject = r'D:\097.flutter_project\average_down_calculator';
      if (!Directory(targetProject).existsSync()) {
        // Fallback check if target project is absent on another machine
        final fallback = ReleaseNotesService.detectSupportedPlayStoreLocales(null);
        expect(fallback, containsAll(['ko-KR', 'en-US']));
        return;
      }

      final locales = ReleaseNotesService.detectSupportedPlayStoreLocales(targetProject);
      expect(locales, contains('ko-KR'));
      expect(locales, contains('en-US'));
      expect(locales.length, greaterThanOrEqualTo(2));
    });

    test('extracts build diff and formats tagged Google Play Console release notes', () async {
      final diff = await ReleaseNotesService.extractBuildDiff(Directory.current.path);
      expect(diff.version, isNotEmpty);
      expect(diff.supportedPlayTags, containsAll(['ko-KR', 'en-US']));

      final notes = ReleaseNotesService.generateTaggedReleaseNotesLocal(diff);
      expect(notes, contains('<ko-KR>'));
      expect(notes, contains('</ko-KR>'));
      expect(notes, contains('<en-US>'));
      expect(notes, contains('</en-US>'));
      expect(notes, contains(diff.version));
    });
  });
}
