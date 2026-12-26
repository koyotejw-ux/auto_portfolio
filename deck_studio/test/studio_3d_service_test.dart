import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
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
        expect(File('${res.exportDir}/HeroAsset.glb').existsSync(), isTrue);
        expect(File('${res.exportDir}/HeroAsset.stl').existsSync(), isTrue);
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
      expect(find.text('페인트 → 노멀맵 변환'), findsOneWidget);
      expect(find.text('RNM 덧그리기'), findsOneWidget);
      expect(find.text('평탄화 지우개'), findsOneWidget);

      // Verify Undo & 3D Model Import buttons exist
      expect(find.text('실행취소'), findsOneWidget);
      expect(find.text('3D 모델 불러오기'), findsOneWidget);

      // Scroll right-side PBR inspector down to verify Normal Map editor UI exists cleanly
      await tester.drag(find.byType(ListView).last, const Offset(0, -750));
      await tester.pumpAndSettle();
      expect(find.text('노멀맵 (Normal Map)'), findsOneWidget);
      expect(find.text('노멀맵 PNG 베이크 & 적용'), findsOneWidget);
      expect(find.text('사진→노멀맵'), findsOneWidget);
      expect(find.text('픽셀 정밀편집'), findsOneWidget);

      // Open the Precision Normal Map Pixel Editor dialog and verify Before/After UI renders cleanly
      await tester.tap(find.text('픽셀 정밀편집'));
      await tester.pumpAndSettle();
      expect(find.text('노멀맵 픽셀 정밀 편집기'), findsOneWidget);
      expect(find.text('원본 (Before)'), findsOneWidget);
      expect(find.text('편집 결과 (After)'), findsOneWidget);
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
    });

    test('imports & exports Binary/ASCII STL, Binary GLB, glTF, PLY and supports mesh editing ops', () async {
      final tmpDir = Directory.systemTemp.createTempSync('deck3d_formats_');
      try {
        final proj = Studio3DService.createDefaultProject(name: 'FormatTest');

        // 1. Binary STL export -> round-trip import
        final stlBytes = Studio3DService.generateBinaryStlBytes(proj);
        final binStlFile = File('${tmpDir.path}/model_bin.stl')..writeAsBytesSync(stlBytes);
        final fromBinStl = Studio3DService.import3DModelFile(binStlFile.path);
        expect(fromBinStl, isNotNull);
        expect(fromBinStl!.customVertices.length, greaterThan(6));
        expect(fromBinStl.customFaces.length, greaterThan(6));

        // 2. ASCII STL import
        final asciiStl = File('${tmpDir.path}/tri_ascii.stl')
          ..writeAsStringSync('''
solid tri
  facet normal 0 0 1
    outer loop
      vertex 0 0 0
      vertex 1 0 0
      vertex 0 1 0
    endloop
  endfacet
endsolid tri
''');
        final fromAsciiStl = Studio3DService.import3DModelFile(asciiStl.path);
        expect(fromAsciiStl, isNotNull);
        expect(fromAsciiStl!.customFaces.length, equals(1));

        // 3. Binary GLB export -> round-trip import (preserving PBR material)
        final glbBytes = Studio3DService.generateBinaryGlbBytes(proj);
        final glbFile = File('${tmpDir.path}/scene.glb')..writeAsBytesSync(glbBytes);
        final fromGlb = Studio3DService.import3DModelFile(glbFile.path);
        expect(fromGlb, isNotNull);
        expect(fromGlb!.customVertices.length, greaterThan(6));
        expect(fromGlb.customFaces.length, greaterThan(6));

        // 4. Embedded glTF JSON import
        final rawVerts = Float32List.fromList([0, 0, 0, 1, 0, 0, 0, 1, 0]);
        final b64 = base64Encode(rawVerts.buffer.asUint8List());
        final gltfFile = File('${tmpDir.path}/tri.gltf')
          ..writeAsStringSync(jsonEncode({
            'asset': {'version': '2.0'},
            'buffers': [
              {'uri': 'data:application/octet-stream;base64,$b64', 'byteLength': rawVerts.lengthInBytes}
            ],
            'bufferViews': [
              {'buffer': 0, 'byteOffset': 0, 'byteLength': rawVerts.lengthInBytes}
            ],
            'accessors': [
              {'bufferView': 0, 'componentType': 5126, 'count': 3, 'type': 'VEC3'}
            ],
            'meshes': [
              {
                'primitives': [
                  {'attributes': {'POSITION': 0}}
                ]
              }
            ],
          }));
        final fromGltf = Studio3DService.import3DModelFile(gltfFile.path);
        expect(fromGltf, isNotNull);
        expect(fromGltf!.customVertices.length, equals(3));
        expect(fromGltf.customFaces.length, equals(1));

        // 5. ASCII PLY import
        final plyFile = File('${tmpDir.path}/quad.ply')
          ..writeAsStringSync('''
ply
format ascii 1.0
element vertex 4
property float x
property float y
property float z
element face 1
property list uchar int vertex_index
end_header
0 0 0
1 0 0
1 1 0
0 1 0
4 0 1 2 3
''');
        final fromPly = Studio3DService.import3DModelFile(plyFile.path);
        expect(fromPly, isNotNull);
        expect(fromPly!.customVertices.length, equals(4));
        expect(fromPly.customFaces.length, equals(1));

        // 6. Mesh editing helpers: flipNormals & subdivideMesh
        final origFirst = List<int>.from(fromAsciiStl.customFaces.first);
        Studio3DService.flipNormals(fromAsciiStl);
        expect(fromAsciiStl.customFaces.first, equals(origFirst.reversed.toList()));
        Studio3DService.subdivideMesh(fromAsciiStl);
        expect(fromAsciiStl.customFaces.length, equals(4));
      } finally {
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      }
    });

    test('generates, edits, bakes, and exports Tangent-Space Normal Maps across MTL/Blender/Unity/glTF', () async {
      final tmpDir = Directory.systemTemp.createTempSync('deck3d_normalmap_');
      try {
        final proj = Studio3DService.createDefaultProject(name: 'NormalDemo');
        final hero = proj.objects[1];
        hero.material.normalPattern = 'brick';
        hero.material.normalStrength = 1.8;
        hero.material.normalFlipY = true;

        // 1. Procedural Normal Map PNG magic bytes check (PNG signature: 137 80 78 71)
        final pngBytes = Studio3DService.generateProceduralNormalMapPng('brick', size: 64, strength: 1.8, flipY: true);
        expect(pngBytes.length, greaterThan(100));
        expect(pngBytes.sublist(0, 4), equals([137, 80, 78, 71]));

        // 2. Custom heightmap grid -> Normal Map PNG
        final grid = List.generate(16, (y) => List.generate(16, (x) => (x + y) / 32.0));
        final fromHeight = Studio3DService.generateNormalMapFromHeightGrid(grid, strength: 1.5);
        expect(fromHeight.sublist(0, 4), equals([137, 80, 78, 71]));

        // 3. Bake normal map to disk and bind path
        final bakedPath = await Studio3DService.bakeNormalMapToDisk(hero, tmpDir.path, size: 64);
        expect(File(bakedPath).existsSync(), isTrue);
        expect(hero.material.normalMapPath, equals(bakedPath));
        expect(hero.material.hasNormalMap, isTrue);

        // 4. JSON serialization round-trip preserves normal map settings
        final restored = Scene3DObject.fromJson(hero.toJson());
        expect(restored.material.normalMapPath, equals(bakedPath));
        expect(restored.material.normalStrength, closeTo(1.8, 0.001));
        expect(restored.material.normalPattern, equals('brick'));
        expect(restored.material.normalFlipY, isTrue);

        // 5. Exporters include normal map references & strength
        final mtl = Studio3DService.generateWavefrontObjAndMtl(proj).mtl;
        expect(mtl, contains('map_Bump -bm 1.80 Textures/'));
        expect(mtl, contains('norm Textures/'));
        expect(Studio3DService.generateBlenderPythonScript(proj, tmpDir.path), contains('ShaderNodeNormalMap'));
        expect(Studio3DService.generateUnityEditorSyncScript(proj), contains('_BumpScale'));
        expect(Studio3DService.generateUnityMaterialYaml(hero), contains('_BumpScale: 1.800'));
        expect(Studio3DService.generateGltfSceneJson(proj), contains('normalStrength'));

        // 6. Resource bundle copies baked normal map into Textures/
        final bundle = await Studio3DService.exportResourceBundle(project: proj, format: 'obj', outputDir: tmpDir.path);
        final normFileName = bakedPath.replaceAll(r'\', '/').split('/').last;
        expect(File('${bundle.exportDir}/Textures/$normFileName').existsSync(), isTrue);

        // 7. Paint strokes -> Heightmap -> Tangent-Space Normal Map PNG baking
        hero.paintStrokes.add(PaintStroke3D(colorValue: 0xFFFFFFFF, strokeWidth: 12, points: [[0.2, 0.2], [0.8, 0.8]]));
        final paintedNormPath = await Studio3DService.bakePaintStrokesToNormalMapToDisk(hero, tmpDir.path, size: 64);
        expect(File(paintedNormPath).existsSync(), isTrue);
        expect(File(paintedNormPath).readAsBytesSync().sublist(0, 4), equals([137, 80, 78, 71]));

        // 8. Image RGBA -> Normal Map conversion (Photo/Albedo to Normal)
        const w = 32, h = 32;
        final photoRgba = Uint8List(w * h * 4);
        for (int y = 0; y < h; y++) {
          for (int x = 0; x < w; x++) {
            final v = ((x + y) * 4).clamp(0, 255);
            final i = (y * w + x) * 4;
            photoRgba[i] = v;
            photoRgba[i + 1] = v;
            photoRgba[i + 2] = v;
            photoRgba[i + 3] = 255;
          }
        }
        final img2NormPng = Studio3DService.convertImageRgbaToNormalMapPng(
          width: w,
          height: h,
          rgba: photoRgba,
          strength: 2.0,
          smoothPasses: 1,
        );
        expect(img2NormPng.sublist(0, 4), equals([137, 80, 78, 71]));

        // 9. Decode PNG -> Pixel-level Normal Map Edit (Intensity, FlipY OpenGL<->DirectX, Smooth, Sharpen, Re-normalize)
        final decoded = Studio3DService.decodePngToRgba(img2NormPng);
        expect(decoded, isNotNull);
        expect(decoded!.width, equals(w));
        expect(decoded.height, equals(h));

        final editedPng = Studio3DService.editNormalMapPixels(
          width: decoded.width,
          height: decoded.height,
          rgba: decoded.rgba,
          strength: 1.6,
          flipX: true,
          flipY: true,
          smoothPasses: 1,
          sharpen: 0.5,
          renormalize: true,
        );
        expect(editedPng.sublist(0, 4), equals([137, 80, 78, 71]));

        // 10. RNM Brush Overlay & Flat Eraser on top of existing Normal Map
        final rnmPng = Studio3DService.blendNormalMapWithPaintStrokesRnm(
          width: decoded.width,
          height: decoded.height,
          baseRgba: decoded.rgba,
          strokes: hero.paintStrokes,
          detailStrength: 1.5,
          flattenMode: false,
        );
        expect(rnmPng.sublist(0, 4), equals([137, 80, 78, 71]));

        final flatPng = Studio3DService.blendNormalMapWithPaintStrokesRnm(
          width: decoded.width,
          height: decoded.height,
          baseRgba: decoded.rgba,
          strokes: [PaintStroke3D(colorValue: 0xFFFFFFFF, strokeWidth: 40, points: [[0.5, 0.5]])],
          flattenMode: true,
        );
        final flatDec = Studio3DService.decodePngToRgba(flatPng)!;
        final centerIdx = ((h ~/ 2) * w + (w ~/ 2)) * 4;
        expect(flatDec.rgba[centerIdx], inInclusiveRange(122, 134));
        expect(flatDec.rgba[centerIdx + 1], inInclusiveRange(122, 134));
        expect(flatDec.rgba[centerIdx + 2], greaterThanOrEqualTo(250));
      } finally {
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      }
    });
  });
}
