import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/models/deck_model.dart';
import 'package:deck_studio/utils/auto_recovery_service.dart';
import 'package:deck_studio/utils/figma_url_import_service.dart';

void main() {
  test('Figma URL parsing + Figma REST API tree conversion + Crash/Power-Loss Auto-Recovery', () {
    // 1. Parse Figma design & file URLs
    final p1 = FigmaUrlImportService.parseFigmaUrl('https://www.figma.com/design/AbCdEf123456/MyApp?node-id=12-34');
    expect(p1, isNotNull);
    expect(p1!.fileKey, equals('AbCdEf123456'));
    expect(p1.nodeId, equals('12:34'));

    final p2 = FigmaUrlImportService.parseFigmaUrl('https://www.figma.com/file/XyZ999/Demo');
    expect(p2, isNotNull);
    expect(p2!.fileKey, equals('XyZ999'));
    expect(p2.nodeId, isNull);

    // 2. Convert Figma API JSON response (Frame + AutoLayout + Constraints + Button + Text) into editable DeckStudio project
    final mockFigmaResponse = <String, dynamic>{
      'name': 'Mobile Banking UI',
      'document': {
        'id': '0:0',
        'type': 'DOCUMENT',
        'children': [
          {
            'id': '0:1',
            'name': 'Page 1',
            'type': 'CANVAS',
            'children': [
              {
                'id': '1:2',
                'name': 'HomeScreen',
                'type': 'FRAME',
                'absoluteBoundingBox': {'x': 0, 'y': 0, 'width': 390, 'height': 844},
                'cornerRadius': 28,
                'fills': [
                  {'type': 'SOLID', 'color': {'r': 0.06, 'g': 0.08, 'b': 0.11, 'a': 1.0}}
                ],
                'children': [
                  {
                    'id': '1:3',
                    'name': 'Primary Button',
                    'type': 'COMPONENT',
                    'layoutMode': 'HORIZONTAL',
                    'itemSpacing': 8,
                    'paddingLeft': 16,
                    'cornerRadius': 14,
                    'constraints': {'horizontal': 'LEFT_RIGHT', 'vertical': 'BOTTOM'},
                    'absoluteBoundingBox': {'x': 20, 'y': 740, 'width': 350, 'height': 52},
                    'fills': [
                      {'type': 'SOLID', 'color': {'r': 0.0, 'g': 0.32, 'b': 1.0, 'a': 1.0}}
                    ],
                  },
                  {
                    'id': '1:4',
                    'name': 'Hero Title',
                    'type': 'TEXT',
                    'characters': '스마트 자산 관리',
                    'absoluteBoundingBox': {'x': 24, 'y': 64, 'width': 220, 'height': 32},
                    'style': {'fontFamily': 'Pretendard', 'fontSize': 24, 'fontWeight': 800},
                    'fills': [
                      {'type': 'SOLID', 'color': {'r': 1.0, 'g': 1.0, 'b': 1.0, 'a': 1.0}}
                    ],
                  },
                ],
              }
            ],
          }
        ],
      },
    };

    final importedProject = FigmaUrlImportService.parseFigmaApiResponse(mockFigmaResponse, fileKey: 'AbCdEf123456');
    expect(importedProject.title, equals('Figma: Mobile Banking UI'));
    expect(importedProject.slides.length, equals(1));
    final elements = importedProject.slides.first.elements;
    expect(elements.length, equals(3));

    final btn = elements.firstWhere((e) => e.name == 'Primary Button');
    expect(btn.isComponent, isTrue);
    expect(btn.autoLayoutDirection, equals(AutoLayoutDirection.horizontal));
    expect(btn.horizontalAnchor, equals(HorizontalAnchor.leftAndRight));
    expect(btn.verticalAnchor, equals(VerticalAnchor.bottom));
    expect(btn.boxStyle.borderRadius, equals(14.0));

    final title = elements.firstWhere((e) => e.name == 'Hero Title');
    expect(title.props['title'], equals('스마트 자산 관리'));
    expect(title.textStyle.fontSize, equals(24.0));

    // 3. Test Crash / Power-Loss Atomic Auto-Save & Session Recovery
    final tempAutoDir = Directory.systemTemp.createTempSync('deck_studio_autosave_test_');
    try {
      AutoRecoveryService.saveNow(
        project: importedProject,
        activeSlideIndex: 0,
        loadedFlutterProjectPath: r'D:\097.flutter_project\average_down_calculator',
        overrideDir: tempAutoDir.path,
      );

      final recovered = AutoRecoveryService.loadLatestSession(overrideDir: tempAutoDir.path);
      expect(recovered, isNotNull);
      expect(recovered!.project.title, equals('Figma: Mobile Banking UI'));
      expect(recovered.project.slides.first.elements.length, equals(3));
      expect(recovered.loadedFlutterProjectPath, equals(r'D:\097.flutter_project\average_down_calculator'));
      expect(AutoRecoveryService.listAutoSaveHistoryFiles(overrideDir: tempAutoDir.path).length, equals(1));
    } finally {
      tempAutoDir.deleteSync(recursive: true);
    }
  });
}
