import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/utils/studio_3d_service.dart';
import 'package:deck_studio/widgets/studio_3d_modal.dart';

void main() {
  group('Studio3DService — Engine CRUD, Blender/Unity/Unreal Sync & AI', () {
    test('creates, saves, lists, exports native engine files, and deletes 3D projects', () async {
      final tempDir = Directory.systemTemp.createTempSync('deck3d_test_');
      try {
        // 1. Unity project + Blender script
        final unityProj = Studio3DService.createDefaultProject(name: 'TestUnityApp', engine: Engine3DType.unity);
        final unityDir = await Studio3DService.saveProjectToDisk(unityProj, tempDir.path);
        expect(File('$unityDir/scene.deck3d.json').existsSync(), isTrue);
        expect(File('$unityDir/blender/build_scene.py').existsSync(), isTrue);
        expect(File('$unityDir/Assets/Editor/DeckStudioSceneSync.cs').existsSync(), isTrue);

        // 2. Unreal project (.uproject + Python Editor sync)
        final unrealProj = Studio3DService.createDefaultProject(name: 'TestUnrealApp', engine: Engine3DType.unreal);
        final unrealDir = await Studio3DService.saveProjectToDisk(unrealProj, tempDir.path);
        expect(File('$unrealDir/TestUnrealApp.uproject').existsSync(), isTrue);
        expect(File('$unrealDir/Content/Python/deck_studio_unreal_sync.py').existsSync(), isTrue);

        // 3. Godot 4 project (.tscn + project.godot)
        final godotProj = Studio3DService.createDefaultProject(name: 'TestGodotApp', engine: Engine3DType.godot);
        final godotDir = await Studio3DService.saveProjectToDisk(godotProj, tempDir.path);
        expect(File('$godotDir/project.godot').existsSync(), isTrue);
        expect(File('$godotDir/main.tscn').existsSync(), isTrue);

        // 4. List & Delete
        final listed = Studio3DService.listProjects(tempDir.path);
        expect(listed.length, 3);

        final deleted = await Studio3DService.deleteProjectFromDisk(unityProj);
        expect(deleted, isTrue);
        expect(Studio3DService.listProjects(tempDir.path).length, 2);
      } finally {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      }
    });

    test('generates valid Blender, Unity, Unreal, Godot, Three.js scripts and procedural AI 3D scenes', () async {
      final proj = Studio3DService.createDefaultProject(name: 'CyberDemo');
      expect(Studio3DService.generateBlenderPythonScript(proj, './out'), contains('export_scene.gltf'));
      expect(Studio3DService.generateUnityEditorSyncScript(proj), contains('MenuItem("DeckStudio/Sync 3D Scene'));
      expect(Studio3DService.generateUnrealPythonScript(proj), contains('unreal.StaticMeshActor'));
      expect(Studio3DService.generateGodotTscn(proj), contains('[gd_scene format=3]'));
      expect(Studio3DService.generateThreeJsHtml(proj), contains('THREE.WebGLRenderer'));

      final aiObjs = await Studio3DService.generateOrModifySceneWithAi(
        prompt: '사이버펑크 네온 도시',
        currentObjects: proj.objects,
      );
      expect(aiObjs.length, greaterThanOrEqualTo(4));
    });

    test('exports real Wavefront OBJ/MTL geometry and All-in-One Unity/Blender/Unreal resource packs', () async {
      final tempDir = Directory.systemTemp.createTempSync('deck3d_export_');
      try {
        final proj = Studio3DService.createDefaultProject(name: 'HeroAsset');
        // Apply ZBrush sculpt displacement & UV paint stroke
        proj.objects[1].sculptOffsets[20] = 0.45;
        proj.objects[1].paintStrokes.add(PaintStroke3D(colorValue: 0xFF38BDF8, strokeWidth: 10, points: [[0.2, 0.2], [0.6, 0.6]]));
        expect(proj.objects[1].hasSculpt, isTrue);

        final mesh = Studio3DService.generateWavefrontObjAndMtl(proj);
        expect(mesh.obj, contains('mtllib HeroAsset.mtl'));
        expect(mesh.obj, contains('v '));
        expect(mesh.obj, contains('f '));
        expect(mesh.mtl, contains('newmtl '));
        expect(mesh.mtl, contains('Kd '));

        final res = await Studio3DService.exportResourceBundle(
          project: proj,
          format: 'all',
          outputDir: tempDir.path,
        );
        expect(res.files.length, greaterThanOrEqualTo(16));
        expect(File('${res.exportDir}/Scenes/HeroAsset.unity').existsSync(), isTrue);
        expect(File('${res.exportDir}/Scenes/HeroAsset.tscn').existsSync(), isTrue);
        expect(File('${res.exportDir}/Scenes/HeroAsset.gltf').existsSync(), isTrue);
        expect(File('${res.exportDir}/Unity_Resources/Scenes/HeroAsset.unity').existsSync(), isTrue);
        expect(File('${res.exportDir}/HeroAsset.obj').existsSync(), isTrue);
        expect(File('${res.exportDir}/HeroAsset.mtl').existsSync(), isTrue);
        expect(File('${res.exportDir}/Unity_Resources/Materials/Mat_0.mat').existsSync(), isTrue);
        expect(File('${res.exportDir}/Blender_Resources/build_scene.py').existsSync(), isTrue);
        expect(File('${res.exportDir}/Unreal_Resources/HeroAsset.uproject').existsSync(), isTrue);
        expect(File('${res.exportDir}/Godot_Resources/main.tscn').existsSync(), isTrue);
        expect(File('${res.exportDir}/Web3D_ThreeJS/index.html').existsSync(), isTrue);

        // Round-trip test: Import the exported Wavefront .obj back into a Scene3DObject
        final imported = Studio3DService.importObjFile('${res.exportDir}/HeroAsset.obj');
        expect(imported, isNotNull);
        expect(imported!.meshType, Mesh3DType.customObj);
        expect(imported.customVertices.length, greaterThan(10));
        expect(imported.customFaces.length, greaterThan(6));

        // 3-Axis Euler rotation math check (90 deg Y rotation maps (1,0,0) -> (0,0,-1))
        final rotObj = Scene3DObject(id: 'r1', name: 'Rot', meshType: Mesh3DType.cube, rotY: 90);
        final rotatedPt = Studio3DService.transformLocalPoint(1, 0, 0, rotObj);
        expect(rotatedPt[0], closeTo(0.0, 0.001));
        expect(rotatedPt[2], closeTo(-1.0, 0.001));
      } finally {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      }
    });

    testWidgets('renders Studio3DModal cleanly without layout overflow and allows adding primitives',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;

      final tempDir = Directory.systemTemp.createTempSync('deck3d_widget_');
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

      expect(find.text('3D Engine Studio'), findsOneWidget);
      expect(find.text('UNITY'), findsOneWidget);
      expect(find.text('UNREAL'), findsOneWidget);
      expect(find.text('Blender GLB/FBX'), findsOneWidget);

      // Tap '+ 큐브' in bottom dock
      await tester.tap(find.text('큐브'));
      await tester.pumpAndSettle();
      expect(find.textContaining('씬 계층 (6)'), findsOneWidget);

      // Switch to ZBrush Sculpt mode
      await tester.tap(find.text('ZBrush 스컬프트'));
      await tester.pumpAndSettle();
      expect(find.text('ZBrush 스컬프트 브러시'), findsOneWidget);

      // Switch to UV Texture Paint mode
      await tester.tap(find.text('UV 맵핑 페인트'));
      await tester.pumpAndSettle();
      expect(find.text('UV 텍스처 페인트 브러시'), findsOneWidget);
      expect(find.text('UV 텍스처 PNG 저장'), findsOneWidget);

      // Verify Undo & OBJ Import buttons exist
      expect(find.text('실행취소'), findsOneWidget);
      expect(find.text('OBJ 불러오기'), findsOneWidget);
    });
  });
}
