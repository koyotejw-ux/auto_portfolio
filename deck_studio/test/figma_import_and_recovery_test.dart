import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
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

  test('Figma Vector/Gradient/Image/Shadow parsing + Local SVG/JSON/FIG import & SVG/JSON round-trip export', () async {
    final mockRichFigma = <String, dynamic>{
      'name': 'Rich Design Kit',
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
                'id': '2:1',
                'name': 'LandingCard',
                'type': 'FRAME',
                'absoluteBoundingBox': {'x': 0, 'y': 0, 'width': 600, 'height': 400},
                'fills': [
                  {
                    'type': 'GRADIENT_LINEAR',
                    'gradientStops': [
                      {'position': 0, 'color': {'r': 0.1, 'g': 0.2, 'b': 0.9, 'a': 1.0}},
                      {'position': 1, 'color': {'r': 0.6, 'g': 0.1, 'b': 0.8, 'a': 1.0}},
                    ],
                  }
                ],
                'effects': [
                  {'type': 'DROP_SHADOW', 'visible': true}
                ],
                'children': [
                  {
                    'id': '2:2',
                    'name': 'HeroPhoto',
                    'type': 'RECTANGLE',
                    'absoluteBoundingBox': {'x': 20, 'y': 20, 'width': 200, 'height': 140},
                    'fills': [
                      {'type': 'IMAGE', 'imageRef': 'img_ref_001'}
                    ],
                  },
                  {
                    'id': '2:3',
                    'name': 'CheckVector',
                    'type': 'VECTOR',
                    'absoluteBoundingBox': {'x': 250, 'y': 40, 'width': 48, 'height': 48},
                    'fills': [
                      {'type': 'SOLID', 'color': {'r': 0.06, 'g': 0.72, 'b': 0.5, 'a': 1.0}}
                    ],
                    'fillGeometry': [
                      {'path': 'M 4 24 L 18 38 L 44 10'}
                    ],
                  },
                ],
              }
            ],
          }
        ],
      },
    };

    final proj = FigmaUrlImportService.parseFigmaApiResponse(
      mockRichFigma,
      imageRefToLocalPath: {'img_ref_001': '/tmp/hero.png'},
    );
    final els = proj.slides.first.elements;

    final frame = els.firstWhere((e) => e.name == 'LandingCard');
    expect(frame.boxStyle.hasShadow, isTrue);
    expect((frame.props['gradientColors'] as List).length, equals(2));

    final img = els.firstWhere((e) => e.name == 'HeroPhoto');
    expect(img.type, equals(ElementType.image));
    expect(img.props['imagePath'], equals('/tmp/hero.png'));

    final vec = els.firstWhere((e) => e.name == 'CheckVector');
    expect(vec.type, equals(ElementType.vectorIcon));
    expect((vec.props['iconStrokes'] as List).isNotEmpty, isTrue);

    // SVG export -> SVG local import round-trip
    final svgStr = FigmaUrlImportService.exportSlideToSvg(proj.slides.first);
    expect(svgStr, contains('<svg'));
    expect(svgStr, contains('<path'));

    final tmpDir = Directory.systemTemp.createTempSync('figma_local_test_');
    try {
      final svgFile = File('${tmpDir.path}/exported.svg')..writeAsStringSync(svgStr);
      final fromSvg = await FigmaUrlImportService.importFromLocalFile(svgFile.path);
      expect(fromSvg.slides.first.elements.length, greaterThanOrEqualTo(2));

      // Figma JSON export -> JSON local import round-trip
      final figmaJsonStr = FigmaUrlImportService.exportProjectToFigmaJson(proj);
      final jsonFile = File('${tmpDir.path}/exported.json')..writeAsStringSync(figmaJsonStr);
      final fromJson = await FigmaUrlImportService.importFromLocalFile(jsonFile.path);
      expect(fromJson.slides.length, equals(1));

      // Design Tokens JSON import
      final tokensFile = File('${tmpDir.path}/tokens.json')
        ..writeAsStringSync(jsonEncode({
          'brand': {'primary': {'\$value': '#0052FF'}, 'accent': {'\$value': '#10B981'}},
        }));
      final fromTokens = await FigmaUrlImportService.importFromLocalFile(tokensFile.path);
      expect(fromTokens.slides.first.elements.length, equals(2));

      // Minimal stored ZIP .fig archive test
      final metaBytes = utf8.encode(jsonEncode({'file_name': 'LocalFigDemo'}));
      final nameBytes = utf8.encode('meta.json');
      final zipBuf = BytesBuilder();
      final hdr = ByteData(30);
      hdr.setUint32(0, 0x04034b50, Endian.little);
      hdr.setUint16(8, 0, Endian.little); // stored
      hdr.setUint32(18, metaBytes.length, Endian.little);
      hdr.setUint32(22, metaBytes.length, Endian.little);
      hdr.setUint16(26, nameBytes.length, Endian.little);
      zipBuf.add(hdr.buffer.asUint8List());
      zipBuf.add(nameBytes);
      zipBuf.add(metaBytes);
      final figFile = File('${tmpDir.path}/demo.fig')..writeAsBytesSync(zipBuf.toBytes());
      final fromFig = await FigmaUrlImportService.importFromLocalFile(figFile.path);
      expect(fromFig.title, contains('LocalFigDemo'));
    } finally {
      tmpDir.deleteSync(recursive: true);
    }
  });
}
