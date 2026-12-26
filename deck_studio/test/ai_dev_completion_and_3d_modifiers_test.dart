import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/models/deck_model.dart';
import 'package:deck_studio/utils/ai_agent_service.dart';
import 'package:deck_studio/utils/studio_3d_service.dart';
import 'package:deck_studio/widgets/studio_3d_modal.dart';

void main() {
  group('AI Multi-File Dev Completion + Visual Diff Engine', () {
    test('builds Visual Diff Manifest from manual canvas edits and newly added elements', () {
      final slide = DeckSlide(
        id: 's1',
        title: 'HomeScreen',
        pageNumber: 1,
        backgroundColor: const Color(0xFF0F172A),
        elements: [
          DeckElement(
            id: 'e1',
            type: ElementType.text,
            name: 'Title',
            x: 20,
            y: 40,
            width: 200,
            height: 36,
            textStyle: DeckTextStyle(fontSize: 28, color: const Color(0xFF38BDF8)),
            props: {
              'sourceFilePath': '/proj/lib/home.dart',
              'originalCodeText': 'Old Title',
              'originalFontSize': 20.0,
              'originalColorHex': 'FFFFFFFF',
              'title': 'New Hero Title',
            },
          ),
          DeckElement(
            id: 'e2',
            type: ElementType.button,
            name: 'CheckoutCTA',
            x: 24,
            y: 620,
            width: 320,
            height: 52,
            boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF0052FF), borderRadius: 16),
            props: {'title': '바로 결제하기'},
          ),
        ],
      );

      final manifest = AiAgentService.buildVisualDiffManifest(slide);
      expect(manifest, contains('Visual Diff'));
      expect(manifest, contains('텍스트 "Old Title" -> "New Hero Title"'));
      expect(manifest, contains('폰트크기 20 -> 28'));
      expect(manifest, contains('[신규 추가 요소] "CheckoutCTA"'));
    });

    test('extracts and applies multi-file Search/Replace and New-File patches safely', () {
      final tmpDir = Directory.systemTemp.createTempSync('deck_ai_patch_');
      try {
        final homeFile = File('${tmpDir.path}/lib/screens/home.dart')
          ..createSync(recursive: true)
          ..writeAsStringSync('''
class HomeScreen {
  final String title = 'Old Title';
}
''');

        const aiReply = '''
변경 사항을 멀티파일 패치로 작성했습니다.

<<<FILE: lib/screens/home.dart>>>
<<<SEARCH>>>
  final String title = 'Old Title';
<<<REPLACE>>>
  final String title = 'New Hero Title';
<<<END>>>

<<<FILE: lib/services/checkout_service.dart>>>
<<<CONTENT>>>
class CheckoutService {
  bool pay(int amount) => amount > 0;
}
<<<END>>>

<<<FILE: ../outside_escape.dart>>>
<<<CONTENT>>>
// should be blocked
<<<END>>>
''';

        final patches = AiAgentService.extractFilePatches(aiReply);
        expect(patches.length, equals(3));
        expect(patches[0].isFullReplace, isFalse);
        expect(patches[1].isFullReplace, isTrue);

        final res = AiAgentService.applyFilePatches(projectRoot: tmpDir.path, patches: patches);
        expect(res.appliedFiles.length, equals(2));
        expect(res.failedReasons.length, equals(1)); // path traversal blocked
        expect(homeFile.readAsStringSync(), contains("final String title = 'New Hero Title';"));
        expect(File('${tmpDir.path}/lib/services/checkout_service.dart').existsSync(), isTrue);

        final listed = AiAgentService.listProjectSourceFiles(tmpDir.path);
        expect(listed, contains('lib/screens/home.dart'));
        expect(listed, contains('lib/services/checkout_service.dart'));
      } finally {
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      }
    });
  });

  group('3ds Max Edit Poly & Modifier Stack', () {
    test('converts primitives to Editable Poly and applies Extrude, Bevel, Twist, Taper, Spherify', () {
      final cube = Scene3DObject(id: 'c1', name: 'Box01', meshType: Mesh3DType.cube);
      Studio3DService.convertPrimitiveToEditablePoly(cube);
      expect(cube.meshType, equals(Mesh3DType.customObj));
      expect(cube.customVertices.length, equals(8));
      expect(cube.customFaces.length, equals(6));

      // Extrude face 0 -> +4 side walls (6 -> 10 faces) and +4 verts (8 -> 12 verts)
      Studio3DService.extrudeFace(cube, 0, 0.3);
      expect(cube.customFaces.length, equals(10));
      expect(cube.customVertices.length, equals(12));

      // Bevel increases face count (each quad becomes 1 inner + 4 bevel quads = 5x)
      final beforeBevel = cube.customFaces.length;
      Studio3DService.bevelMesh(cube, inset: 0.15, extrude: 0.04);
      expect(cube.customFaces.length, equals(beforeBevel * 5));

      // Twist, Taper, Spherify mutate vertices cleanly without NaN
      Studio3DService.applyTwistModifier(cube, 45);
      Studio3DService.applyTaperModifier(cube, 0.3);
      Studio3DService.applySpherifyModifier(cube, 0.4);
      for (final v in cube.customVertices) {
        expect(v[0].isFinite && v[1].isFinite && v[2].isFinite, isTrue);
      }
    });

    testWidgets('Studio3DModal displays 3ds Max Edit Poly, Modifiers, Snap, and Camera View Presets without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;

      final tempDir = Directory.systemTemp.createTempSync('deck3d_max_ui_');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(body: Studio3DModal(workspaceRoot: tempDir.path)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Extrude'), findsOneWidget);
      expect(find.text('Bevel'), findsOneWidget);
      expect(find.text('Twist 45°'), findsOneWidget);
      expect(find.text('스냅 0.25'), findsOneWidget);
      expect(find.text('각도 15°'), findsOneWidget);
      expect(find.text('Persp'), findsWidgets);
      expect(find.text('Top'), findsWidgets);

      // Tap Extrude on selected primitive -> converts to Editable Poly and extrudes!
      await tester.tap(find.text('Extrude'));
      await tester.pumpAndSettle();
      expect(find.textContaining('3ds Max Edit Poly (정점'), findsOneWidget);
    });
  });
}
