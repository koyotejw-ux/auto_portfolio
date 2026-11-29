import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/models/deck_model.dart';
import 'package:deck_studio/utils/flutter_project_parser.dart';
import 'package:deck_studio/utils/version_history_service.dart';

void main() {
  test('E2E Two-Way Sync (Text + Color + FontSize + BorderRadius) & Local Version History Rollback', () {
    final tempDir = Directory.systemTemp.createTempSync('deck_studio_sync_test_');
    try {
      // 1. Create a mini Flutter project structure
      File('${tempDir.path}/pubspec.yaml').writeAsStringSync('name: test_app\n');
      Directory('${tempDir.path}/lib/screens').createSync(recursive: true);
      Directory('${tempDir.path}/lib/theme').createSync(recursive: true);
      Directory('${tempDir.path}/lib/utils').createSync(recursive: true);

      final screenFile = File('${tempDir.path}/lib/screens/home_screen.dart');
      const origScreenCode = '''
import 'package:flutter/material.dart';
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F141C),
      body: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28.0),
        ),
        child: const Text('안녕하세요', style: TextStyle(fontSize: 16, color: Color(0xFFFFFFFF))),
      ),
    );
  }
}
''';
      screenFile.writeAsStringSync(origScreenCode);

      final colorsFile = File('${tempDir.path}/lib/theme/app_colors.dart');
      const origColorsCode = '''
import 'package:flutter/material.dart';
class AppColors {
  static const Color darkBg = Color(0xFF0F141C);
  static const Color primaryBlue = Color(0xFF0051FF);
}
''';
      colorsFile.writeAsStringSync(origColorsCode);

      final l10nFile = File('${tempDir.path}/lib/utils/l10n.dart');
      const origL10nCode = '''
class L10n {
  static const data = {'app_title': '물타기 계산기'};
}
''';
      l10nFile.writeAsStringSync(origL10nCode);

      // 2. Build a DeckStudio project referencing these files and modify text, fontSize, color, bgColor, borderRadius
      final project = PortfolioProject(
        title: 'Test Sync',
        author: 'Tester',
        slides: [
          DeckSlide(
            id: 's1',
            title: 'HomeScreen',
            pageNumber: 1,
            elements: [
              DeckElement(
                id: 'frame1',
                type: ElementType.shape,
                name: 'Frame',
                x: 0,
                y: 0,
                width: 390,
                height: 844,
                boxStyle: DeckBoxStyle(
                  backgroundColor: const Color(0xFF1A2233), // changed from 0xFF0F141C
                  borderRadius: 16.0, // changed from 28.0
                ),
                props: {
                  'sourceFilePath': screenFile.path,
                  'originalBgColorHex': 'FF0F141C',
                  'originalBorderRadius': 28.0,
                },
              ),
              DeckElement(
                id: 'text1',
                type: ElementType.text,
                name: 'Text1',
                x: 20,
                y: 40,
                width: 200,
                height: 30,
                textStyle: DeckTextStyle(
                  fontSize: 22.0, // changed from 16.0
                  color: const Color(0xFF00FF88), // changed from 0xFFFFFFFF
                ),
                props: {
                  'title': '반갑습니다', // changed from 안녕하세요
                  'sourceFilePath': screenFile.path,
                  'originalCodeText': '안녕하세요',
                  'originalFontSize': 16.0,
                  'originalColorHex': 'FFFFFFFF',
                },
              ),
              DeckElement(
                id: 'text2',
                type: ElementType.text,
                name: 'L10nText',
                x: 20,
                y: 80,
                width: 200,
                height: 30,
                props: {
                  'title': '스마트 물타기 프로', // changed from 물타기 계산기 (lives in l10n.dart)
                  'sourceFilePath': screenFile.path,
                  'originalCodeText': '물타기 계산기',
                },
              ),
            ],
          ),
        ],
      );

      // 3. Save changes -> must auto-create local Version History snapshot AND modify all 3 files
      final modifiedCount = FlutterProjectParser.saveChangesToFlutterProject(project);
      expect(modifiedCount, greaterThanOrEqualTo(2));

      final newScreenCode = screenFile.readAsStringSync();
      final newL10nCode = l10nFile.readAsStringSync();
      expect(newScreenCode, contains("'반갑습니다'"));
      expect(newScreenCode, contains('fontSize: 22.0'));
      expect(newScreenCode, contains('0xFF00FF88'));
      expect(newScreenCode, contains('0xFF1A2233'));
      expect(newScreenCode, contains('BorderRadius.circular(16.0)'));
      expect(newL10nCode, contains("'스마트 물타기 프로'"));

      // 4. Verify local persistent Version History snapshot was created automatically
      final snapshots = VersionHistoryService.listSnapshots(projectRoot: tempDir.path);
      expect(snapshots.length, equals(1));
      expect(snapshots.first.label, equals('저장 전 자동 백업'));
      expect(snapshots.first.backedUpFiles.length, greaterThanOrEqualTo(3));

      // 5. Rollback to the pre-save snapshot -> all original Flutter source files must be 100% restored!
      final restoreRes = VersionHistoryService.restoreSnapshot(
        snapshot: snapshots.first,
        currentProject: project,
      );
      expect(restoreRes.restoredProject, isNotNull);
      expect(restoreRes.restoredSourceFilesCount, greaterThanOrEqualTo(3));

      expect(screenFile.readAsStringSync(), equals(origScreenCode));
      expect(colorsFile.readAsStringSync(), equals(origColorsCode));
      expect(l10nFile.readAsStringSync(), equals(origL10nCode));
    } finally {
      tempDir.deleteSync(recursive: true);
    }
  });
}
