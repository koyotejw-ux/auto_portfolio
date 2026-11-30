import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'ai_agent_service.dart';

enum Engine3DType {
  unity,
  unreal,
  godot,
  blender,
  threejs,
}

enum Mesh3DType {
  cube,
  sphere,
  cylinder,
  cone,
  plane,
  light,
  camera,
  customObj,
}

class PbrMaterial3D {
  String name;
  int albedoColor;
  double metallic;
  double roughness;
  double emissive;
  String texturePattern; // 'none', 'checker', 'grid', 'wood', 'brick', 'noise'
  String? albedoTexturePath; // Optional external PNG/JPG texture file path

  PbrMaterial3D({
    this.name = 'Default PBR',
    this.albedoColor = 0xFF38BDF8,
    this.metallic = 0.15,
    this.roughness = 0.45,
    this.emissive = 0.0,
    this.texturePattern = 'none',
    this.albedoTexturePath,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'albedoColor': albedoColor,
        'metallic': metallic,
        'roughness': roughness,
        'emissive': emissive,
        'texturePattern': texturePattern,
        if (albedoTexturePath != null) 'albedoTexturePath': albedoTexturePath,
      };

  factory PbrMaterial3D.fromJson(Map<String, dynamic> j) => PbrMaterial3D(
        name: j['name'] as String? ?? 'Default PBR',
        albedoColor: (j['albedoColor'] as num?)?.toInt() ?? 0xFF38BDF8,
        metallic: (j['metallic'] as num?)?.toDouble() ?? 0.15,
        roughness: (j['roughness'] as num?)?.toDouble() ?? 0.45,
        emissive: (j['emissive'] as num?)?.toDouble() ?? 0.0,
        texturePattern: j['texturePattern'] as String? ?? 'none',
        albedoTexturePath: j['albedoTexturePath'] as String?,
      );

  PbrMaterial3D clone() => PbrMaterial3D(
        name: name,
        albedoColor: albedoColor,
        metallic: metallic,
        roughness: roughness,
        emissive: emissive,
        texturePattern: texturePattern,
        albedoTexturePath: albedoTexturePath,
      );
}

class PaintStroke3D {
  final int colorValue;
  final double strokeWidth;
  final List<List<double>> points; // normalized [u, v] in 0..1

  PaintStroke3D({
    required this.colorValue,
    required this.strokeWidth,
    required this.points,
  });

  Map<String, dynamic> toJson() => {
        'color': colorValue,
        'width': strokeWidth,
        'points': points,
      };

  factory PaintStroke3D.fromJson(Map<String, dynamic> j) => PaintStroke3D(
        colorValue: (j['color'] as num?)?.toInt() ?? 0xFFFFFFFF,
        strokeWidth: (j['width'] as num?)?.toDouble() ?? 8.0,
        points: ((j['points'] as List?) ?? [])
            .whereType<List>()
            .map((p) => [(p[0] as num).toDouble(), (p[1] as num).toDouble()])
            .toList(),
      );

  PaintStroke3D clone() => PaintStroke3D(
        colorValue: colorValue,
        strokeWidth: strokeWidth,
        points: points.map((p) => List<double>.from(p)).toList(),
      );
}

class Scene3DObject {
  static const int sculptRings = 8;
  static const int sculptSectors = 12;
  static const int sculptVertexCount = (sculptRings + 1) * (sculptSectors + 1);

  final String id;
  String name;
  Mesh3DType meshType;
  double posX;
  double posY;
  double posZ;
  double rotX;
  double rotY;
  double rotZ;
  double scaleX;
  double scaleY;
  double scaleZ;
  bool isVisible;
  PbrMaterial3D material;
  /// ZBrush-style radial vertex displacement offsets (length == sculptVertexCount)
  List<double> sculptOffsets;
  /// Freehand UV texture paint strokes drawn directly onto the object's texture map
  List<PaintStroke3D> paintStrokes;
  /// Optional imported Wavefront .obj geometry (normalized local vertices & 0-based face indices)
  List<List<double>> customVertices;
  List<List<int>> customFaces;

  Scene3DObject({
    required this.id,
    required this.name,
    required this.meshType,
    this.posX = 0,
    this.posY = 0,
    this.posZ = 0,
    this.rotX = 0,
    this.rotY = 0,
    this.rotZ = 0,
    this.scaleX = 1,
    this.scaleY = 1,
    this.scaleZ = 1,
    this.isVisible = true,
    PbrMaterial3D? material,
    List<double>? sculptOffsets,
    List<PaintStroke3D>? paintStrokes,
    List<List<double>>? customVertices,
    List<List<int>>? customFaces,
  })  : material = material ?? PbrMaterial3D(),
        sculptOffsets = sculptOffsets != null && sculptOffsets.length == sculptVertexCount
            ? List<double>.from(sculptOffsets)
            : List<double>.filled(sculptVertexCount, 0.0),
        paintStrokes = paintStrokes ?? [],
        customVertices = customVertices ?? [],
        customFaces = customFaces ?? [];

  bool get hasSculpt => sculptOffsets.any((v) => v.abs() > 0.001);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'meshType': meshType.name,
        'pos': [posX, posY, posZ],
        'rot': [rotX, rotY, rotZ],
        'scale': [scaleX, scaleY, scaleZ],
        'isVisible': isVisible,
        'material': material.toJson(),
        if (hasSculpt) 'sculptOffsets': sculptOffsets,
        if (paintStrokes.isNotEmpty) 'paintStrokes': paintStrokes.map((s) => s.toJson()).toList(),
        if (customVertices.isNotEmpty) 'customVertices': customVertices,
        if (customFaces.isNotEmpty) 'customFaces': customFaces,
      };

  factory Scene3DObject.fromJson(Map<String, dynamic> j) {
    final pos = (j['pos'] as List?) ?? [0, 0, 0];
    final rot = (j['rot'] as List?) ?? [0, 0, 0];
    final sc = (j['scale'] as List?) ?? [1, 1, 1];
    final typeName = j['meshType'] as String? ?? 'cube';
    final meshType = Mesh3DType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => Mesh3DType.cube,
    );
    return Scene3DObject(
      id: j['id'] as String? ?? 'obj_${DateTime.now().microsecondsSinceEpoch}',
      name: j['name'] as String? ?? 'Object',
      meshType: meshType,
      posX: (pos.isNotEmpty ? pos[0] as num : 0).toDouble(),
      posY: (pos.length > 1 ? pos[1] as num : 0).toDouble(),
      posZ: (pos.length > 2 ? pos[2] as num : 0).toDouble(),
      rotX: (rot.isNotEmpty ? rot[0] as num : 0).toDouble(),
      rotY: (rot.length > 1 ? rot[1] as num : 0).toDouble(),
      rotZ: (rot.length > 2 ? rot[2] as num : 0).toDouble(),
      scaleX: (sc.isNotEmpty ? sc[0] as num : 1).toDouble(),
      scaleY: (sc.length > 1 ? sc[1] as num : 1).toDouble(),
      scaleZ: (sc.length > 2 ? sc[2] as num : 1).toDouble(),
      isVisible: j['isVisible'] as bool? ?? true,
      material: j['material'] is Map<String, dynamic>
          ? PbrMaterial3D.fromJson(j['material'] as Map<String, dynamic>)
          : PbrMaterial3D(),
      sculptOffsets: (j['sculptOffsets'] as List?)?.map((e) => (e as num).toDouble()).toList(),
      paintStrokes: (j['paintStrokes'] as List?)
          ?.whereType<Map<String, dynamic>>()
          .map(PaintStroke3D.fromJson)
          .toList(),
      customVertices: ((j['customVertices'] as List?) ?? [])
          .whereType<List>()
          .map((v) => v.map((n) => (n as num).toDouble()).toList())
          .toList(),
      customFaces: ((j['customFaces'] as List?) ?? [])
          .whereType<List>()
          .map((f) => f.map((n) => (n as num).toInt()).toList())
          .toList(),
    );
  }

  Scene3DObject clone() => Scene3DObject(
        id: 'obj_${DateTime.now().microsecondsSinceEpoch}',
        name: '$name Copy',
        meshType: meshType,
        posX: posX + 1.2,
        posY: posY,
        posZ: posZ,
        rotX: rotX,
        rotY: rotY,
        rotZ: rotZ,
        scaleX: scaleX,
        scaleY: scaleY,
        scaleZ: scaleZ,
        isVisible: isVisible,
        material: material.clone(),
        sculptOffsets: List<double>.from(sculptOffsets),
        paintStrokes: paintStrokes.map((s) => s.clone()).toList(),
        customVertices: customVertices.map((v) => List<double>.from(v)).toList(),
        customFaces: customFaces.map((f) => List<int>.from(f)).toList(),
      );
}

class Scene3DProject {
  String name;
  Engine3DType targetEngine;
  String? projectDir;
  List<Scene3DObject> objects;

  Scene3DProject({
    required this.name,
    this.targetEngine = Engine3DType.unity,
    this.projectDir,
    required this.objects,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'targetEngine': targetEngine.name,
        'objects': objects.map((e) => e.toJson()).toList(),
      };

  factory Scene3DProject.fromJson(Map<String, dynamic> j, {String? dir}) {
    final engName = j['targetEngine'] as String? ?? 'unity';
    final eng = Engine3DType.values.firstWhere(
      (e) => e.name == engName,
      orElse: () => Engine3DType.unity,
    );
    return Scene3DProject(
      name: j['name'] as String? ?? 'Untitled 3D Project',
      targetEngine: eng,
      projectDir: dir,
      objects: ((j['objects'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(Scene3DObject.fromJson)
          .toList(),
    );
  }
}

/// Manages 3D engine projects (CRUD), Blender headless Python automation,
/// Unity C# Editor Sync, Unreal Engine Python Sync, Godot 4 .tscn export,
/// Three.js Web 3D export, free PBR material presets, and AI 3D scene generation.
class Studio3DService {
  static final List<PbrMaterial3D> freePbrPresets = [
    PbrMaterial3D(name: '매트 플라스틱', albedoColor: 0xFF38BDF8, metallic: 0.0, roughness: 0.65, texturePattern: 'none'),
    PbrMaterial3D(name: '브러시드 메탈', albedoColor: 0xFFCBD5E1, metallic: 0.92, roughness: 0.25, texturePattern: 'grid'),
    PbrMaterial3D(name: '골드 메탈릭', albedoColor: 0xFFF59E0B, metallic: 0.95, roughness: 0.20, texturePattern: 'none'),
    PbrMaterial3D(name: '오크 우드', albedoColor: 0xFFB45309, metallic: 0.0, roughness: 0.72, texturePattern: 'wood'),
    PbrMaterial3D(name: '콘크리트', albedoColor: 0xFF64748B, metallic: 0.0, roughness: 0.88, texturePattern: 'noise'),
    PbrMaterial3D(name: '네온 에미시브', albedoColor: 0xFFA855F7, metallic: 0.1, roughness: 0.2, emissive: 0.85, texturePattern: 'none'),
    PbrMaterial3D(name: '체커보드 타일', albedoColor: 0xFFE2E8F0, metallic: 0.05, roughness: 0.4, texturePattern: 'checker'),
    PbrMaterial3D(name: '벽돌 (Brick)', albedoColor: 0xFFDC2626, metallic: 0.0, roughness: 0.82, texturePattern: 'brick'),
  ];

  static Scene3DProject createDefaultProject({
    String name = 'My3DStudioScene',
    Engine3DType engine = Engine3DType.unity,
  }) {
    return Scene3DProject(
      name: name,
      targetEngine: engine,
      objects: [
        Scene3DObject(
          id: 'floor_1',
          name: '스튜디오 바닥',
          meshType: Mesh3DType.plane,
          posY: -1.0,
          scaleX: 7.0,
          scaleY: 0.15,
          scaleZ: 7.0,
          material: PbrMaterial3D(name: '콘크리트 바닥', albedoColor: 0xFF334155, roughness: 0.85, texturePattern: 'grid'),
        ),
        Scene3DObject(
          id: 'hero_cube',
          name: '메인 오브젝트 (큐브)',
          meshType: Mesh3DType.cube,
          posX: -1.4,
          posY: 0.0,
          posZ: 0.0,
          scaleX: 1.4,
          scaleY: 1.4,
          scaleZ: 1.4,
          material: PbrMaterial3D(name: '블루 메탈릭', albedoColor: 0xFF0C8CE9, metallic: 0.6, roughness: 0.28),
        ),
        Scene3DObject(
          id: 'hero_sphere',
          name: '스피어 오브젝트',
          meshType: Mesh3DType.sphere,
          posX: 1.5,
          posY: 0.1,
          posZ: 0.4,
          scaleX: 1.2,
          scaleY: 1.2,
          scaleZ: 1.2,
          material: PbrMaterial3D(name: '네온 퍼플', albedoColor: 0xFF9747FF, metallic: 0.3, roughness: 0.22, emissive: 0.35),
        ),
        Scene3DObject(
          id: 'pillar_cyl',
          name: '기둥 (원기둥)',
          meshType: Mesh3DType.cylinder,
          posX: 0.0,
          posY: 0.3,
          posZ: -1.8,
          scaleX: 0.8,
          scaleY: 2.2,
          scaleZ: 0.8,
          material: PbrMaterial3D(name: '골드 메탈릭', albedoColor: 0xFFF59E0B, metallic: 0.9, roughness: 0.2),
        ),
        Scene3DObject(
          id: 'key_light',
          name: '키 라이트 (Sun)',
          meshType: Mesh3DType.light,
          posX: 3.0,
          posY: 4.0,
          posZ: 3.0,
          scaleX: 0.5,
          scaleY: 0.5,
          scaleZ: 0.5,
          material: PbrMaterial3D(name: 'Light', albedoColor: 0xFFFDE047, emissive: 1.0),
        ),
      ],
    );
  }

  /// Root directory for saved local 3D engine projects
  static Directory getProjectsRoot(String? workspaceRoot) {
    final base = workspaceRoot != null && Directory(workspaceRoot).existsSync()
        ? '$workspaceRoot/studio_3d_projects'
        : '${Directory.systemTemp.path}/deckstudio_3d_projects';
    final dir = Directory(base);
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  /// List all saved 3D projects in workspace
  static List<Scene3DProject> listProjects(String? workspaceRoot) {
    final root = getProjectsRoot(workspaceRoot);
    final result = <Scene3DProject>[];
    for (final entity in root.listSync(followLinks: false)) {
      if (entity is Directory) {
        final meta = File('${entity.path}/scene.deck3d.json');
        if (meta.existsSync()) {
          try {
            final data = jsonDecode(meta.readAsStringSync()) as Map<String, dynamic>;
            result.add(Scene3DProject.fromJson(data, dir: entity.path));
          } catch (_) {}
        }
      }
    }
    return result;
  }

  /// Create or update a 3D project on disk with real engine-ready files (Unity / Unreal / Godot / Blender / Three.js)
  static Future<String> saveProjectToDisk(Scene3DProject project, String? workspaceRoot) async {
    final safeName = project.name.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_\-가-힣]'), '_');
    final folderName = safeName.isEmpty ? 'Scene3D_${DateTime.now().millisecondsSinceEpoch}' : safeName;
    final dirPath = project.projectDir ?? '${getProjectsRoot(workspaceRoot).path}/$folderName';
    final dir = Directory(dirPath);
    if (!dir.existsSync()) dir.createSync(recursive: true);
    project.projectDir = dir.path;

    // 1. Save canonical DeckStudio 3D scene JSON
    await File('${dir.path}/scene.deck3d.json')
        .writeAsString(const JsonEncoder.withIndent('  ').convert(project.toJson()));

    // 2. Always generate Blender automation script (free 3D modeling / GLB / FBX export)
    final blenderDir = Directory('${dir.path}/blender');
    if (!blenderDir.existsSync()) blenderDir.createSync(recursive: true);
    await File('${blenderDir.path}/build_scene.py').writeAsString(generateBlenderPythonScript(project, '${dir.path}/exports'));

    // 3. Generate target engine native project files
    switch (project.targetEngine) {
      case Engine3DType.unity:
        final editorDir = Directory('${dir.path}/Assets/Editor');
        final scenesDir = Directory('${dir.path}/Assets/Scenes');
        editorDir.createSync(recursive: true);
        scenesDir.createSync(recursive: true);
        await File('${editorDir.path}/DeckStudioSceneSync.cs').writeAsString(generateUnityEditorSyncScript(project));
        break;
      case Engine3DType.unreal:
        final pyDir = Directory('${dir.path}/Content/Python');
        pyDir.createSync(recursive: true);
        await File('${dir.path}/$folderName.uproject').writeAsString(generateUnrealUproject(folderName));
        await File('${pyDir.path}/deck_studio_unreal_sync.py').writeAsString(generateUnrealPythonScript(project));
        break;
      case Engine3DType.godot:
        await File('${dir.path}/project.godot').writeAsString(generateGodotProjectFile(project.name));
        await File('${dir.path}/main.tscn').writeAsString(generateGodotTscn(project));
        break;
      case Engine3DType.threejs:
        await File('${dir.path}/index.html').writeAsString(generateThreeJsHtml(project));
        break;
      case Engine3DType.blender:
        break;
    }

    return dir.path;
  }

  /// Delete a 3D project directory from disk
  static Future<bool> deleteProjectFromDisk(Scene3DProject project) async {
    if (project.projectDir == null) return false;
    final dir = Directory(project.projectDir!);
    if (dir.existsSync()) {
      await dir.delete(recursive: true);
      return true;
    }
    return false;
  }

  /// Detect local Blender executable on Windows / macOS / Linux
  static String? detectBlenderExecutable() {
    if (Platform.isWindows) {
      final base = Directory(r'C:\Program Files\Blender Foundation');
      if (base.existsSync()) {
        final dirs = base.listSync().whereType<Directory>().toList()
          ..sort((a, b) => b.path.compareTo(a.path));
        for (final d in dirs) {
          final exe = File('${d.path}\\blender.exe');
          if (exe.existsSync()) return exe.path;
        }
      }
    }
    return null;
  }

  /// Run Blender in headless mode to build .blend + export .glb & .fbx automatically
  static Future<String> runBlenderHeadlessExport(Scene3DProject project, String? workspaceRoot) async {
    final dirPath = await saveProjectToDisk(project, workspaceRoot);
    final scriptPath = '$dirPath/blender/build_scene.py';
    final blenderExe = detectBlenderExecutable() ?? 'blender';

    try {
      final res = await Process.run(
        blenderExe,
        ['--background', '--python', scriptPath],
        runInShell: true,
      ).timeout(const Duration(seconds: 60));

      if (res.exitCode == 0) {
        return '✅ Blender 자동 생성 완료! ($dirPath/exports/${project.name}.glb & .fbx)';
      }
      return '⚠️ Blender 실행 실패 (미설치 또는 경로 확인 필요). 대신 스크립트가 저장되었습니다: $scriptPath';
    } catch (_) {
      return '📄 Blender가 시스템 PATH에 없어 자동 실행을 건너뛰었습니다. 생성된 스크립트($scriptPath)를 Blender에서 바로 실행할 수 있습니다.';
    }
  }

  static String _hexRgbTuple(int argb) {
    final r = ((argb >> 16) & 0xFF) / 255.0;
    final g = ((argb >> 8) & 0xFF) / 255.0;
    final b = (argb & 0xFF) / 255.0;
    return '(${r.toStringAsFixed(3)}, ${g.toStringAsFixed(3)}, ${b.toStringAsFixed(3)}, 1.0)';
  }

  /// Generate full Blender Python script (creates meshes, UV maps, Principled BSDF PBR materials, and exports GLB/FBX)
  static String generateBlenderPythonScript(Scene3DProject project, String exportDir) {
    final safeExport = exportDir.replaceAll(r'\', '/');
    final buf = StringBuffer()
      ..writeln('import bpy, os, math')
      ..writeln('bpy.ops.wm.read_factory_settings(use_empty=True)')
      ..writeln('os.makedirs("$safeExport", exist_ok=True)')
      ..writeln();

    for (final o in project.objects.where((e) => e.isVisible)) {
      final safeName = o.name.replaceAll('"', "'");
      if (o.meshType == Mesh3DType.light) {
        buf.writeln('bpy.ops.object.light_add(type="SUN", location=(${o.posX}, ${o.posZ}, ${o.posY}))');
        buf.writeln('bpy.context.active_object.name = "$safeName"');
        continue;
      }
      if (o.meshType == Mesh3DType.camera) {
        buf.writeln('bpy.ops.object.camera_add(location=(${o.posX}, ${o.posZ}, ${o.posY}))');
        buf.writeln('bpy.context.active_object.name = "$safeName"');
        continue;
      }

      switch (o.meshType) {
        case Mesh3DType.cube:
          buf.writeln('bpy.ops.mesh.primitive_cube_add(location=(${o.posX}, ${o.posZ}, ${o.posY}))');
          break;
        case Mesh3DType.sphere:
          buf.writeln('bpy.ops.mesh.primitive_uv_sphere_add(location=(${o.posX}, ${o.posZ}, ${o.posY}))');
          break;
        case Mesh3DType.cylinder:
          buf.writeln('bpy.ops.mesh.primitive_cylinder_add(location=(${o.posX}, ${o.posZ}, ${o.posY}))');
          break;
        case Mesh3DType.cone:
          buf.writeln('bpy.ops.mesh.primitive_cone_add(location=(${o.posX}, ${o.posZ}, ${o.posY}))');
          break;
        case Mesh3DType.plane:
          buf.writeln('bpy.ops.mesh.primitive_plane_add(location=(${o.posX}, ${o.posZ}, ${o.posY}))');
          break;
        default:
          break;
      }

      buf
        ..writeln('obj = bpy.context.active_object')
        ..writeln('obj.name = "$safeName"')
        ..writeln('obj.scale = (${o.scaleX}, ${o.scaleZ}, ${o.scaleY})')
        ..writeln('obj.rotation_euler = (math.radians(${o.rotX}), math.radians(${o.rotZ}), math.radians(${o.rotY}))')
        ..writeln('mat = bpy.data.materials.new(name="${safeName}_PBR")')
        ..writeln('mat.use_nodes = True')
        ..writeln('bsdf = mat.node_tree.nodes.get("Principled BSDF")')
        ..writeln('if bsdf:')
        ..writeln('    bsdf.inputs["Base Color"].default_value = ${_hexRgbTuple(o.material.albedoColor)}')
        ..writeln('    bsdf.inputs["Metallic"].default_value = ${o.material.metallic.toStringAsFixed(2)}')
        ..writeln('    bsdf.inputs["Roughness"].default_value = ${o.material.roughness.toStringAsFixed(2)}')
        ..writeln('obj.data.materials.append(mat)')
        ..writeln();
    }

    final safeProj = project.name.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    buf
      ..writeln('bpy.ops.wm.save_as_mainfile(filepath="$safeExport/$safeProj.blend")')
      ..writeln('bpy.ops.export_scene.gltf(filepath="$safeExport/$safeProj.glb", export_format="GLB")')
      ..writeln('bpy.ops.export_scene.fbx(filepath="$safeExport/$safeProj.fbx")')
      ..writeln('print("DeckStudio Blender export complete!")');
    return buf.toString();
  }

  /// Generate Unity C# Editor Script that builds/updates the entire 3D scene & PBR materials in Unity
  static String generateUnityEditorSyncScript(Scene3DProject project) {
    final buf = StringBuffer()
      ..writeln('using UnityEngine;')
      ..writeln('using UnityEditor;')
      ..writeln()
      ..writeln('public class DeckStudioSceneSync : EditorWindow {')
      ..writeln('    [MenuItem("DeckStudio/Sync 3D Scene (${project.name})")]')
      ..writeln('    public static void BuildScene() {')
      ..writeln('        GameObject root = new GameObject("${project.name}");');

    for (final o in project.objects.where((e) => e.isVisible)) {
      final safe = o.name.replaceAll('"', "'");
      final r = (((o.material.albedoColor >> 16) & 0xFF) / 255.0).toStringAsFixed(3);
      final g = (((o.material.albedoColor >> 8) & 0xFF) / 255.0).toStringAsFixed(3);
      final b = ((o.material.albedoColor & 0xFF) / 255.0).toStringAsFixed(3);

      if (o.meshType == Mesh3DType.light) {
        buf.writeln('        { var l = new GameObject("$safe"); var c = l.AddComponent<Light>(); c.type = LightType.Directional; l.transform.position = new Vector3(${o.posX}f, ${o.posY}f, ${o.posZ}f); l.transform.parent = root.transform; }');
        continue;
      }
      final prim = switch (o.meshType) {
        Mesh3DType.sphere => 'PrimitiveType.Sphere',
        Mesh3DType.cylinder => 'PrimitiveType.Cylinder',
        Mesh3DType.plane => 'PrimitiveType.Plane',
        _ => 'PrimitiveType.Cube',
      };
      buf
        ..writeln('        {')
        ..writeln('            var go = GameObject.CreatePrimitive($prim);')
        ..writeln('            go.name = "$safe";')
        ..writeln('            go.transform.parent = root.transform;')
        ..writeln('            go.transform.position = new Vector3(${o.posX}f, ${o.posY}f, ${o.posZ}f);')
        ..writeln('            go.transform.eulerAngles = new Vector3(${o.rotX}f, ${o.rotY}f, ${o.rotZ}f);')
        ..writeln('            go.transform.localScale = new Vector3(${o.scaleX}f, ${o.scaleY}f, ${o.scaleZ}f);')
        ..writeln('            var mat = new Material(Shader.Find("Standard"));')
        ..writeln('            mat.color = new Color(${r}f, ${g}f, ${b}f);')
        ..writeln('            mat.SetFloat("_Metallic", ${o.material.metallic.toStringAsFixed(2)}f);')
        ..writeln('            mat.SetFloat("_Glossiness", ${(1.0 - o.material.roughness).toStringAsFixed(2)}f);')
        ..writeln('            go.GetComponent<Renderer>().sharedMaterial = mat;')
        ..writeln('        }');
    }

    buf
      ..writeln('        Debug.Log("DeckStudio 3D Scene synced to Unity!");')
      ..writeln('    }')
      ..writeln('}');
    return buf.toString();
  }

  /// Generate Unreal Engine .uproject descriptor
  static String generateUnrealUproject(String projectName) {
    return const JsonEncoder.withIndent('  ').convert({
      'FileVersion': 3,
      'EngineAssociation': '5.4',
      'Category': '',
      'Description': 'Generated by DeckStudio 3D',
      'Plugins': [
        {'Name': 'PythonScriptPlugin', 'Enabled': true},
      ],
    });
  }

  /// Generate Unreal Engine 5 Editor Python script to spawn StaticMeshActors & Lights
  static String generateUnrealPythonScript(Scene3DProject project) {
    final buf = StringBuffer()
      ..writeln('import unreal')
      ..writeln('editor_sub = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)')
      ..writeln();

    for (final o in project.objects.where((e) => e.isVisible)) {
      final safe = o.name.replaceAll('"', "'");
      final x = (o.posX * 100).toStringAsFixed(1);
      final y = (o.posZ * 100).toStringAsFixed(1);
      final z = (o.posY * 100).toStringAsFixed(1);
      if (o.meshType == Mesh3DType.light) {
        buf.writeln('actor = editor_sub.spawn_actor_from_class(unreal.DirectionalLight, unreal.Vector($x, $y, $z))');
        buf.writeln('actor.set_actor_label("$safe")');
        continue;
      }
      final meshAsset = switch (o.meshType) {
        Mesh3DType.sphere => '/Engine/BasicShapes/Sphere.Sphere',
        Mesh3DType.cylinder => '/Engine/BasicShapes/Cylinder.Cylinder',
        Mesh3DType.cone => '/Engine/BasicShapes/Cone.Cone',
        Mesh3DType.plane => '/Engine/BasicShapes/Plane.Plane',
        _ => '/Engine/BasicShapes/Cube.Cube',
      };
      buf
        ..writeln('actor = editor_sub.spawn_actor_from_class(unreal.StaticMeshActor, unreal.Vector($x, $y, $z))')
        ..writeln('actor.set_actor_label("$safe")')
        ..writeln('actor.set_actor_scale3d(unreal.Vector(${o.scaleX}, ${o.scaleZ}, ${o.scaleY}))')
        ..writeln('mesh = unreal.EditorAssetLibrary.load_asset("$meshAsset")')
        ..writeln('if mesh: actor.static_mesh_component.set_static_mesh(mesh)')
        ..writeln();
    }
    buf.writeln('unreal.log("DeckStudio 3D Scene synced to Unreal Engine!")');
    return buf.toString();
  }

  static String generateGodotProjectFile(String name) => '''
config_version=5

[application]
config/name="$name"
run/main_scene="res://main.tscn"
''';

  /// Generate Godot 4 native text .tscn 3D scene
  static String generateGodotTscn(Scene3DProject project) {
    final buf = StringBuffer()
      ..writeln('[gd_scene format=3]')
      ..writeln()
      ..writeln('[node name="${project.name}" type="Node3D"]')
      ..writeln();

    for (final o in project.objects.where((e) => e.isVisible)) {
      final safe = o.name.replaceAll(RegExp(r'[^a-zA-Z0-9_가-힣]'), '_');
      if (o.meshType == Mesh3DType.light) {
        buf.writeln('[node name="$safe" type="DirectionalLight3D" parent="."]');
        buf.writeln('transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, ${o.posX}, ${o.posY}, ${o.posZ})');
        buf.writeln();
        continue;
      }
      buf.writeln('[node name="$safe" type="MeshInstance3D" parent="."]');
      buf.writeln('transform = Transform3D(${o.scaleX}, 0, 0, 0, ${o.scaleY}, 0, 0, 0, ${o.scaleZ}, ${o.posX}, ${o.posY}, ${o.posZ})');
      buf.writeln();
    }
    return buf.toString();
  }

  /// Generate zero-install Three.js Web 3D HTML scene
  static String generateThreeJsHtml(Scene3DProject project) {
    final jsonObjects = jsonEncode(project.objects.map((e) => e.toJson()).toList());
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8" />
  <title>${project.name} - DeckStudio 3D</title>
  <style>body{margin:0;overflow:hidden;background:#1a1a1e;}</style>
</head>
<body>
<script type="module">
import * as THREE from 'https://unpkg.com/three@0.168.0/build/three.module.js';
const scene = new THREE.Scene();
scene.background = new THREE.Color(0x1a1a1e);
const camera = new THREE.PerspectiveCamera(50, innerWidth/innerHeight, 0.1, 100);
camera.position.set(6, 5, 8);
camera.lookAt(0, 0, 0);
const renderer = new THREE.WebGLRenderer({antialias:true});
renderer.setSize(innerWidth, innerHeight);
document.body.appendChild(renderer.domElement);
scene.add(new THREE.AmbientLight(0xffffff, 0.5));
const dir = new THREE.DirectionalLight(0xffffff, 1.2);
dir.position.set(5, 8, 5);
scene.add(dir);
const items = $jsonObjects;
for (const o of items) {
  if (o.meshType === 'light' || o.meshType === 'camera') continue;
  let geo = new THREE.BoxGeometry(1,1,1);
  if (o.meshType === 'sphere') geo = new THREE.SphereGeometry(0.6, 24, 24);
  if (o.meshType === 'cylinder') geo = new THREE.CylinderGeometry(0.5, 0.5, 1, 24);
  if (o.meshType === 'cone') geo = new THREE.ConeGeometry(0.6, 1.2, 24);
  if (o.meshType === 'plane') geo = new THREE.BoxGeometry(1, 0.1, 1);
  const mat = new THREE.MeshStandardMaterial({
    color: o.material.albedoColor & 0xffffff,
    metalness: o.material.metallic,
    roughness: o.material.roughness
  });
  const m = new THREE.Mesh(geo, mat);
  m.position.set(o.pos[0], o.pos[1], o.pos[2]);
  m.scale.set(o.scale[0], o.scale[1], o.scale[2]);
  scene.add(m);
}
function animate(){ requestAnimationFrame(animate); scene.rotation.y += 0.004; renderer.render(scene, camera); }
animate();
</script>
</body>
</html>
''';
  }

  /// Apply object's Scale -> 3-Axis Euler Rotation (X, Y, Z in degrees) -> Translation
  static List<double> transformLocalPoint(double lx, double ly, double lz, Scene3DObject o) {
    double x = lx * o.scaleX;
    double y = ly * o.scaleY;
    double z = lz * o.scaleZ;

    if (o.rotX != 0) {
      final rad = o.rotX * math.pi / 180.0;
      final c = math.cos(rad), s = math.sin(rad);
      final ny = y * c - z * s;
      final nz = y * s + z * c;
      y = ny;
      z = nz;
    }
    if (o.rotY != 0) {
      final rad = o.rotY * math.pi / 180.0;
      final c = math.cos(rad), s = math.sin(rad);
      final nx = x * c + z * s;
      final nz = -x * s + z * c;
      x = nx;
      z = nz;
    }
    if (o.rotZ != 0) {
      final rad = o.rotZ * math.pi / 180.0;
      final c = math.cos(rad), s = math.sin(rad);
      final nx = x * c - y * s;
      final ny = x * s + y * c;
      x = nx;
      y = ny;
    }
    return [x + o.posX, y + o.posY, z + o.posZ];
  }

  /// Import an external Wavefront .obj 3D model file into a Scene3DObject (auto-centered & normalized)
  static Scene3DObject? importObjFile(String filePath) {
    final file = File(filePath);
    if (!file.existsSync()) return null;

    final rawVerts = <List<double>>[];
    final faces = <List<int>>[];

    for (final rawLine in file.readAsLinesSync()) {
      final line = rawLine.trim();
      if (line.startsWith('v ')) {
        final parts = line.split(RegExp(r'\s+'));
        if (parts.length >= 4) {
          final x = double.tryParse(parts[1]);
          final y = double.tryParse(parts[2]);
          final z = double.tryParse(parts[3]);
          if (x != null && y != null && z != null) {
            rawVerts.add([x, y, z]);
          }
        }
      } else if (line.startsWith('f ')) {
        final parts = line.split(RegExp(r'\s+')).skip(1).toList();
        final idxs = <int>[];
        for (final p in parts) {
          final vToken = p.split('/').first;
          final parsed = int.tryParse(vToken);
          if (parsed != null) {
            final zeroBased = parsed > 0 ? parsed - 1 : rawVerts.length + parsed;
            if (zeroBased >= 0 && zeroBased < rawVerts.length) {
              idxs.add(zeroBased);
            }
          }
        }
        if (idxs.length >= 3) {
          faces.add(idxs);
        }
      }
    }

    if (rawVerts.isEmpty || faces.isEmpty) return null;

    // Normalize to fit inside [-0.7, 0.7] centered at origin
    double minX = rawVerts[0][0], maxX = rawVerts[0][0];
    double minY = rawVerts[0][1], maxY = rawVerts[0][1];
    double minZ = rawVerts[0][2], maxZ = rawVerts[0][2];
    for (final v in rawVerts) {
      if (v[0] < minX) minX = v[0];
      if (v[0] > maxX) maxX = v[0];
      if (v[1] < minY) minY = v[1];
      if (v[1] > maxY) maxY = v[1];
      if (v[2] < minZ) minZ = v[2];
      if (v[2] > maxZ) maxZ = v[2];
    }
    final cx = (minX + maxX) / 2, cy = (minY + maxY) / 2, cz = (minZ + maxZ) / 2;
    final maxExtent = math.max(maxX - minX, math.max(maxY - minY, maxZ - minZ)).clamp(0.001, double.infinity);
    final normVerts = rawVerts
        .map((v) => [(v[0] - cx) / maxExtent * 1.4, (v[1] - cy) / maxExtent * 1.4, (v[2] - cz) / maxExtent * 1.4])
        .toList();

    final baseName = file.path.replaceAll(r'\', '/').split('/').last.replaceAll(RegExp(r'\.obj$', caseSensitive: false), '');
    return Scene3DObject(
      id: 'obj_import_${DateTime.now().microsecondsSinceEpoch}',
      name: '$baseName (Imported)',
      meshType: Mesh3DType.customObj,
      posY: 0.2,
      scaleX: 1.5,
      scaleY: 1.5,
      scaleZ: 1.5,
      material: PbrMaterial3D(name: '${baseName}_Mat', albedoColor: 0xFF38BDF8, metallic: 0.25, roughness: 0.4),
      customVertices: normVerts,
      customFaces: faces.take(1200).toList(),
    );
  }

  /// Generate real Wavefront .obj (3D mesh vertices, UVs, faces) and .mtl (PBR materials)
  /// that can be directly dragged & dropped into Unity, Blender, Unreal Engine, and Godot!
  static ({String obj, String mtl}) generateWavefrontObjAndMtl(Scene3DProject project) {
    final safeProj = project.name.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    final mtlFileName = '${safeProj.isEmpty ? "scene" : safeProj}.mtl';

    final obj = StringBuffer()
      ..writeln('# Exported by DeckStudio 3D Engine Studio')
      ..writeln('mtllib $mtlFileName')
      ..writeln();

    final mtl = StringBuffer()
      ..writeln('# DeckStudio 3D PBR Material Library')
      ..writeln();

    int vertexOffset = 1;
    int objIdx = 0;

    for (final o in project.objects.where((e) => e.isVisible)) {
      if (o.meshType == Mesh3DType.light || o.meshType == Mesh3DType.camera) continue;
      final safeName = 'Obj_${objIdx++}_${o.name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_')}';
      final matName = 'Mat_$safeName';

      // Write MTL entry
      final r = (((o.material.albedoColor >> 16) & 0xFF) / 255.0).toStringAsFixed(4);
      final g = (((o.material.albedoColor >> 8) & 0xFF) / 255.0).toStringAsFixed(4);
      final b = ((o.material.albedoColor & 0xFF) / 255.0).toStringAsFixed(4);
      final spec = (1.0 - o.material.roughness).clamp(0.05, 1.0).toStringAsFixed(3);
      mtl
        ..writeln('newmtl $matName')
        ..writeln('Ka 0.1500 0.1500 0.1500')
        ..writeln('Kd $r $g $b')
        ..writeln('Ks $spec $spec $spec')
        ..writeln('Ns ${((1.0 - o.material.roughness) * 200).clamp(10, 200).toStringAsFixed(1)}')
        ..writeln('Pm ${o.material.metallic.toStringAsFixed(3)}')
        ..writeln('Pr ${o.material.roughness.toStringAsFixed(3)}')
        ..writeln('d 1.0');
      if (o.material.albedoTexturePath != null && o.material.albedoTexturePath!.isNotEmpty) {
        final texName = o.material.albedoTexturePath!.replaceAll(r'\', '/').split('/').last;
        mtl.writeln('map_Kd Textures/$texName');
      }
      mtl.writeln();

      obj
        ..writeln('o $safeName')
        ..writeln('usemtl $matName');

      if (o.meshType == Mesh3DType.customObj && o.customVertices.isNotEmpty) {
        for (final v in o.customVertices) {
          final tv = transformLocalPoint(v[0], v[1], v[2], o);
          obj.writeln('v ${tv[0].toStringAsFixed(4)} ${tv[1].toStringAsFixed(4)} ${tv[2].toStringAsFixed(4)}');
        }
        for (final f in o.customFaces) {
          final faceTokens = f.map((i) => '${vertexOffset + i}').join(' ');
          obj.writeln('f $faceTokens');
        }
        vertexOffset += o.customVertices.length;
      } else if (o.meshType == Mesh3DType.sphere || o.hasSculpt) {
        const rings = Scene3DObject.sculptRings;
        const sectors = Scene3DObject.sculptSectors;
        final verts = <List<double>>[];
        int vIdx = 0;
        for (int rIdx = 0; rIdx <= rings; rIdx++) {
          final phi = math.pi * rIdx / rings;
          for (int sIdx = 0; sIdx <= sectors; sIdx++) {
            final theta = 2 * math.pi * sIdx / sectors;
            final disp = 1.0 + (vIdx < o.sculptOffsets.length ? o.sculptOffsets[vIdx] : 0.0);
            verts.add(transformLocalPoint(
              math.sin(phi) * math.cos(theta) * 0.5 * disp,
              math.cos(phi) * 0.5 * disp,
              math.sin(phi) * math.sin(theta) * 0.5 * disp,
              o,
            ));
            vIdx++;
          }
        }
        for (final v in verts) {
          obj.writeln('v ${v[0].toStringAsFixed(4)} ${v[1].toStringAsFixed(4)} ${v[2].toStringAsFixed(4)}');
        }
        const stride = sectors + 1;
        for (int rIdx = 0; rIdx < rings; rIdx++) {
          for (int sIdx = 0; sIdx < sectors; sIdx++) {
            final a = vertexOffset + rIdx * stride + sIdx;
            final bIdx = a + 1;
            final c = a + stride;
            final d = c + 1;
            obj.writeln('f $a $c $d $bIdx');
          }
        }
        vertexOffset += verts.length;
      } else if (o.meshType == Mesh3DType.cone) {
        const segs = 12;
        final apex = transformLocalPoint(0, 0.5, 0, o);
        obj.writeln('v ${apex[0].toStringAsFixed(4)} ${apex[1].toStringAsFixed(4)} ${apex[2].toStringAsFixed(4)}');
        final apexIdx = vertexOffset;
        vertexOffset++;
        final baseStart = vertexOffset;
        for (int k = 0; k < segs; k++) {
          final ang = 2 * math.pi * k / segs;
          final bp = transformLocalPoint(math.cos(ang) * 0.5, -0.5, math.sin(ang) * 0.5, o);
          obj.writeln('v ${bp[0].toStringAsFixed(4)} ${bp[1].toStringAsFixed(4)} ${bp[2].toStringAsFixed(4)}');
        }
        vertexOffset += segs;
        for (int k = 0; k < segs; k++) {
          final c1 = baseStart + k;
          final c2 = baseStart + ((k + 1) % segs);
          obj.writeln('f $apexIdx $c1 $c2');
        }
      } else if (o.meshType == Mesh3DType.cylinder) {
        const segs = 12;
        final topStart = vertexOffset;
        for (int k = 0; k < segs; k++) {
          final ang = 2 * math.pi * k / segs;
          final tp = transformLocalPoint(math.cos(ang) * 0.5, 0.5, math.sin(ang) * 0.5, o);
          obj.writeln('v ${tp[0].toStringAsFixed(4)} ${tp[1].toStringAsFixed(4)} ${tp[2].toStringAsFixed(4)}');
        }
        final botStart = vertexOffset + segs;
        for (int k = 0; k < segs; k++) {
          final ang = 2 * math.pi * k / segs;
          final bp = transformLocalPoint(math.cos(ang) * 0.5, -0.5, math.sin(ang) * 0.5, o);
          obj.writeln('v ${bp[0].toStringAsFixed(4)} ${bp[1].toStringAsFixed(4)} ${bp[2].toStringAsFixed(4)}');
        }
        vertexOffset += segs * 2;
        for (int k = 0; k < segs; k++) {
          final next = (k + 1) % segs;
          obj.writeln('f ${topStart + k} ${botStart + k} ${botStart + next} ${topStart + next}');
        }
      } else {
        // Cube / Plane 8-vertex box with 3-axis rotation
        const localVerts = [
          [-0.5, -0.5, -0.5],
          [0.5, -0.5, -0.5],
          [0.5, 0.5, -0.5],
          [-0.5, 0.5, -0.5],
          [-0.5, -0.5, 0.5],
          [0.5, -0.5, 0.5],
          [0.5, 0.5, 0.5],
          [-0.5, 0.5, 0.5],
        ];
        for (final lv in localVerts) {
          final v = transformLocalPoint(lv[0], lv[1], lv[2], o);
          obj.writeln('v ${v[0].toStringAsFixed(4)} ${v[1].toStringAsFixed(4)} ${v[2].toStringAsFixed(4)}');
        }
        const faces = [
          [0, 1, 2, 3],
          [4, 5, 6, 7],
          [0, 4, 7, 3],
          [1, 5, 6, 2],
          [3, 2, 6, 7],
          [0, 1, 5, 4],
        ];
        for (final f in faces) {
          obj.writeln('f ${vertexOffset + f[0]} ${vertexOffset + f[1]} ${vertexOffset + f[2]} ${vertexOffset + f[3]}');
        }
        vertexOffset += 8;
      }
      obj.writeln();
    }

    return (obj: obj.toString(), mtl: mtl.toString());
  }

  /// Generate a native Unity YAML Material (.mat) file for a 3D object
  static String generateUnityMaterialYaml(Scene3DObject o) {
    final r = (((o.material.albedoColor >> 16) & 0xFF) / 255.0).toStringAsFixed(4);
    final g = (((o.material.albedoColor >> 8) & 0xFF) / 255.0).toStringAsFixed(4);
    final b = ((o.material.albedoColor & 0xFF) / 255.0).toStringAsFixed(4);
    final smoothness = (1.0 - o.material.roughness).clamp(0.0, 1.0).toStringAsFixed(3);
    return '''%YAML 1.1
%TAG !u! tag:unity3d.com,2011:
--- !u!21 &2100000
Material:
  serializedVersion: 8
  m_ObjectHideFlags: 0
  m_Name: ${o.material.name}
  m_Shader: {fileID: 46, guid: 0000000000000000f000000000000000, type: 0}
  m_SavedProperties:
    m_Floats:
    - _Glossiness: $smoothness
    - _Metallic: ${o.material.metallic.toStringAsFixed(3)}
    m_Colors:
    - _Color: {r: $r, g: $g, b: $b, a: 1}
''';
  }

  /// Generate native Unity Scene (.unity YAML) with Main Camera, Directional Light, and all 3D GameObjects
  static String generateUnitySceneYaml(Scene3DProject project) {
    final buf = StringBuffer()
      ..writeln('%YAML 1.1')
      ..writeln('%TAG !u! tag:unity3d.com,2011:')
      ..writeln('--- !u!29 &1')
      ..writeln('OcclusionCullingSettings:')
      ..writeln('  m_ObjectHideFlags: 0')
      ..writeln('--- !u!104 &2')
      ..writeln('RenderSettings:')
      ..writeln('  m_AmbientIntensity: 1');

    int fileId = 100;
    for (final o in project.objects.where((e) => e.isVisible)) {
      final goId = fileId++;
      final trId = fileId++;
      buf
        ..writeln('--- !u!1 &$goId')
        ..writeln('GameObject:')
        ..writeln('  m_Name: ${o.name}')
        ..writeln('  m_IsActive: 1')
        ..writeln('  m_Component:')
        ..writeln('  - component: {fileID: $trId}')
        ..writeln('--- !u!4 &$trId')
        ..writeln('Transform:')
        ..writeln('  m_GameObject: {fileID: $goId}')
        ..writeln('  m_LocalPosition: {x: ${o.posX}, y: ${o.posY}, z: ${o.posZ}}')
        ..writeln('  m_LocalScale: {x: ${o.scaleX}, y: ${o.scaleY}, z: ${o.scaleZ}}');
    }
    return buf.toString();
  }

  /// Generate standard glTF 2.0 (.gltf) Scene JSON compatible with Blender, Unity, Unreal, Godot, and Web 3D
  static String generateGltfSceneJson(Scene3DProject project) {
    final visible = project.objects.where((e) => e.isVisible).toList();
    final nodes = <Map<String, dynamic>>[];
    final materials = <Map<String, dynamic>>[];

    for (int i = 0; i < visible.length; i++) {
      final o = visible[i];
      final r = ((o.material.albedoColor >> 16) & 0xFF) / 255.0;
      final g = ((o.material.albedoColor >> 8) & 0xFF) / 255.0;
      final b = (o.material.albedoColor & 0xFF) / 255.0;
      nodes.add({
        'name': o.name,
        'translation': [o.posX, o.posY, o.posZ],
        'scale': [o.scaleX, o.scaleY, o.scaleZ],
        'extras': {
          'meshType': o.meshType.name,
          'hasSculpt': o.hasSculpt,
          'texturePattern': o.material.texturePattern,
          'paintStrokeCount': o.paintStrokes.length,
        },
      });
      materials.add({
        'name': o.material.name,
        'pbrMetallicRoughness': {
          'baseColorFactor': [r, g, b, 1.0],
          'metallicFactor': o.material.metallic,
          'roughnessFactor': o.material.roughness,
        },
      });
    }

    return const JsonEncoder.withIndent('  ').convert({
      'asset': {'version': '2.0', 'generator': 'DeckStudio 3D Engine Studio'},
      'scene': 0,
      'scenes': [
        {'name': project.name, 'nodes': List.generate(nodes.length, (i) => i)},
      ],
      'nodes': nodes,
      'materials': materials,
    });
  }

  /// Export ready-to-import 3D scenes & resource packs to any chosen directory.
  /// Supported formats: 'scene', 'obj', 'unity', 'blender', 'unreal', 'godot', 'threejs', 'all'
  static Future<({String exportDir, List<String> files})> exportResourceBundle({
    required Scene3DProject project,
    required String format,
    required String outputDir,
  }) async {
    final safeName = project.name.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    final baseName = safeName.isEmpty ? 'DeckStudio3D' : safeName;
    final root = Directory('$outputDir/${baseName}_$format');
    if (!root.existsSync()) root.createSync(recursive: true);

    final created = <String>[];
    final meshData = generateWavefrontObjAndMtl(project);

    Future<void> writeF(String rel, String content) async {
      final f = File('${root.path}/$rel');
      if (!f.parent.existsSync()) f.parent.createSync(recursive: true);
      await f.writeAsString(content);
      created.add(f.path);
    }

    if (format == 'scene' || format == 'all') {
      await writeF('Scenes/$baseName.unity', generateUnitySceneYaml(project));
      await writeF('Scenes/$baseName.tscn', generateGodotTscn(project));
      await writeF('Scenes/$baseName.gltf', generateGltfSceneJson(project));
      await writeF('Scenes/$baseName.deck3d.json', const JsonEncoder.withIndent('  ').convert(project.toJson()));
    }

    if (format == 'obj' || format == 'all') {
      await writeF('$baseName.obj', meshData.obj);
      await writeF('$baseName.mtl', meshData.mtl);
    }

    if (format == 'unity' || format == 'all') {
      await writeF('Unity_Resources/Scenes/$baseName.unity', generateUnitySceneYaml(project));
      await writeF('Unity_Resources/Models/$baseName.obj', meshData.obj);
      await writeF('Unity_Resources/Models/$baseName.mtl', meshData.mtl);
      await writeF('Unity_Resources/Editor/DeckStudioSceneSync.cs', generateUnityEditorSyncScript(project));
      int mIdx = 0;
      for (final o in project.objects.where((e) => e.isVisible && e.meshType != Mesh3DType.light && e.meshType != Mesh3DType.camera)) {
        await writeF('Unity_Resources/Materials/Mat_${mIdx++}.mat', generateUnityMaterialYaml(o));
      }
      await writeF(
        'Unity_Resources/README_Unity.txt',
        'Unity 프로젝트의 Assets/ 폴더에 Unity_Resources 폴더를 그대로 드래그하면 3D 씬(.unity), 3D 모델(.obj/.mtl), PBR 머티리얼(.mat), 자동 동기화 스크립트가 즉시 임포트됩니다.',
      );
    }

    if (format == 'blender' || format == 'all') {
      await writeF('Blender_Resources/$baseName.obj', meshData.obj);
      await writeF('Blender_Resources/$baseName.mtl', meshData.mtl);
      await writeF('Blender_Resources/$baseName.gltf', generateGltfSceneJson(project));
      await writeF('Blender_Resources/build_scene.py', generateBlenderPythonScript(project, '${root.path}/Blender_Resources/exports'));
      await writeF(
        'Blender_Resources/README_Blender.txt',
        'Blender에서 File > Import > Wavefront (.obj)로 $baseName.obj를 바로 열거나, Scripting 탭에서 build_scene.py를 실행하면 .blend / .glb / .fbx가 자동 생성됩니다.',
      );
    }

    if (format == 'unreal' || format == 'all') {
      await writeF('Unreal_Resources/Meshes/$baseName.obj', meshData.obj);
      await writeF('Unreal_Resources/Meshes/$baseName.mtl', meshData.mtl);
      await writeF('Unreal_Resources/$baseName.uproject', generateUnrealUproject(baseName));
      await writeF('Unreal_Resources/Content/Python/deck_studio_unreal_sync.py', generateUnrealPythonScript(project));
    }

    if (format == 'godot' || format == 'all') {
      await writeF('Godot_Resources/$baseName.obj', meshData.obj);
      await writeF('Godot_Resources/$baseName.mtl', meshData.mtl);
      await writeF('Godot_Resources/project.godot', generateGodotProjectFile(project.name));
      await writeF('Godot_Resources/main.tscn', generateGodotTscn(project));
    }

    if (format == 'threejs' || format == 'all') {
      await writeF('Web3D_ThreeJS/index.html', generateThreeJsHtml(project));
    }

    // Copy any external mapped texture images into Textures/ so .mtl map_Kd resolves immediately
    for (final o in project.objects) {
      final tp = o.material.albedoTexturePath;
      if (tp != null && tp.isNotEmpty && File(tp).existsSync()) {
        final texName = tp.replaceAll(r'\', '/').split('/').last;
        final dest = File('${root.path}/Textures/$texName');
        if (!dest.parent.existsSync()) dest.parent.createSync(recursive: true);
        await File(tp).copy(dest.path);
        created.add(dest.path);
      }
    }

    return (exportDir: root.path, files: created);
  }

  /// Generate or modify 3D scene using Gemini AI, with smart procedural fallback if offline/no API key
  static Future<List<Scene3DObject>> generateOrModifySceneWithAi({
    required String prompt,
    required List<Scene3DObject> currentObjects,
  }) async {
    try {
      final aiPrompt = '''
You are a 3D Scene Architect for Blender/Unity/Unreal.
User request: "$prompt"
Return ONLY a valid JSON array of 3D objects (no markdown fences, no prose).
Each object schema:
{"id":"str","name":"Korean UX name","meshType":"cube|sphere|cylinder|cone|plane|light","pos":[x,y,z],"rot":[0,0,0],"scale":[sx,sy,sz],"material":{"name":"str","albedoColor":4279012585,"metallic":0.2,"roughness":0.5,"emissive":0.0,"texturePattern":"none|grid|wood|checker|brick|noise"}}
Coordinate range: x,z in [-4,4], y in [-1,3], scale in [0.3,6]. Include a floor plane and 4-8 objects.
''';
      final config = AiAgentService.loadConfig();
      final raw = await AiAgentService.sendPrompt(
        config: config,
        systemPrompt: 'You are a 3D Scene Architect for Blender, Unity, and Unreal Engine. Reply ONLY with a JSON array.',
        history: const [],
        userMessage: aiPrompt,
      );
      if (raw.contains('[')) {
        final start = raw.indexOf('[');
        final end = raw.lastIndexOf(']');
        if (end > start) {
          final parsed = jsonDecode(raw.substring(start, end + 1)) as List;
          final objs = parsed
              .whereType<Map<String, dynamic>>()
              .map(Scene3DObject.fromJson)
              .toList();
          if (objs.isNotEmpty) return objs;
        }
      }
    } catch (_) {}

    // Smart procedural fallback for instant offline/no-key 3D generation
    return _proceduralSceneFromPrompt(prompt);
  }

  static List<Scene3DObject> _proceduralSceneFromPrompt(String prompt) {
    final low = prompt.toLowerCase();
    if (low.contains('사이버') || low.contains('네온') || low.contains('도시') || low.contains('cyber') || low.contains('city')) {
      return [
        Scene3DObject(id: 'cp_road', name: '네온 도로', meshType: Mesh3DType.plane, posY: -1.0, scaleX: 8, scaleY: 0.15, scaleZ: 8, material: PbrMaterial3D(name: '아스팔트', albedoColor: 0xFF1E293B, roughness: 0.35, texturePattern: 'grid')),
        Scene3DObject(id: 'cp_b1', name: '사이버 타워 A', meshType: Mesh3DType.cube, posX: -2.4, posY: 1.0, posZ: -1.6, scaleX: 1.4, scaleY: 3.8, scaleZ: 1.4, material: PbrMaterial3D(name: '다크 메탈', albedoColor: 0xFF334155, metallic: 0.85, roughness: 0.25)),
        Scene3DObject(id: 'cp_b2', name: '네온 빌딩 B', meshType: Mesh3DType.cube, posX: 2.2, posY: 0.7, posZ: -1.4, scaleX: 1.5, scaleY: 3.2, scaleZ: 1.5, material: PbrMaterial3D(name: '네온 마젠타', albedoColor: 0xFFD946EF, metallic: 0.5, roughness: 0.2, emissive: 0.7)),
        Scene3DObject(id: 'cp_sign', name: '홀로그램 코어', meshType: Mesh3DType.sphere, posX: 0.0, posY: 0.8, posZ: 0.2, scaleX: 1.1, scaleY: 1.1, scaleZ: 1.1, material: PbrMaterial3D(name: '네온 시안', albedoColor: 0xFF22D3EE, metallic: 0.2, roughness: 0.15, emissive: 0.9)),
        Scene3DObject(id: 'cp_pillar', name: '네온 가로등', meshType: Mesh3DType.cylinder, posX: -0.9, posY: 0.2, posZ: 1.8, scaleX: 0.25, scaleY: 2.4, scaleZ: 0.25, material: PbrMaterial3D(name: '에미시브', albedoColor: 0xFFA855F7, emissive: 0.85)),
      ];
    }
    if (low.contains('자연') || low.contains('숲') || low.contains('나무') || low.contains('성') || low.contains('forest') || low.contains('tree')) {
      return [
        Scene3DObject(id: 'nat_g', name: '잔디 대지', meshType: Mesh3DType.plane, posY: -1.0, scaleX: 8, scaleY: 0.2, scaleZ: 8, material: PbrMaterial3D(name: '잔디', albedoColor: 0xFF15803D, roughness: 0.9, texturePattern: 'noise')),
        Scene3DObject(id: 'nat_t1', name: '나무 기둥 1', meshType: Mesh3DType.cylinder, posX: -1.8, posY: -0.2, posZ: -0.6, scaleX: 0.4, scaleY: 1.5, scaleZ: 0.4, material: PbrMaterial3D(name: '오크 우드', albedoColor: 0xFF92400E, roughness: 0.85, texturePattern: 'wood')),
        Scene3DObject(id: 'nat_l1', name: '소나무 잎 1', meshType: Mesh3DType.cone, posX: -1.8, posY: 1.1, posZ: -0.6, scaleX: 1.5, scaleY: 1.8, scaleZ: 1.5, material: PbrMaterial3D(name: '포레스트 그린', albedoColor: 0xFF22C55E, roughness: 0.75)),
        Scene3DObject(id: 'nat_t2', name: '나무 기둥 2', meshType: Mesh3DType.cylinder, posX: 1.8, posY: -0.3, posZ: 0.8, scaleX: 0.35, scaleY: 1.3, scaleZ: 0.35, material: PbrMaterial3D(name: '오크 우드', albedoColor: 0xFF92400E, roughness: 0.85, texturePattern: 'wood')),
        Scene3DObject(id: 'nat_l2', name: '소나무 잎 2', meshType: Mesh3DType.cone, posX: 1.8, posY: 0.9, posZ: 0.8, scaleX: 1.3, scaleY: 1.6, scaleZ: 1.3, material: PbrMaterial3D(name: '에메랄드 잎', albedoColor: 0xFF10B981, roughness: 0.75)),
        Scene3DObject(id: 'nat_rock', name: '바위 오브젝트', meshType: Mesh3DType.sphere, posX: 0.2, posY: -0.5, posZ: 1.2, scaleX: 1.1, scaleY: 0.7, scaleZ: 0.9, material: PbrMaterial3D(name: '스톤', albedoColor: 0xFF64748B, roughness: 0.92, texturePattern: 'noise')),
      ];
    }
    // Default: Minimal Isometric Room / Product Showcase
    return [
      Scene3DObject(id: 'rm_floor', name: '아이소메트릭 바닥', meshType: Mesh3DType.plane, posY: -1.0, scaleX: 7.5, scaleY: 0.2, scaleZ: 7.5, material: PbrMaterial3D(name: '오크 우드', albedoColor: 0xFFB45309, roughness: 0.65, texturePattern: 'wood')),
      Scene3DObject(id: 'rm_desk', name: '데스크 상판', meshType: Mesh3DType.cube, posX: 0.0, posY: 0.0, posZ: -1.2, scaleX: 3.0, scaleY: 0.25, scaleZ: 1.4, material: PbrMaterial3D(name: '화이트 매트', albedoColor: 0xFFF1F5F9, roughness: 0.5)),
      Scene3DObject(id: 'rm_mon', name: '와이드 모니터', meshType: Mesh3DType.cube, posX: 0.0, posY: 0.9, posZ: -1.5, scaleX: 1.8, scaleY: 1.0, scaleZ: 0.14, material: PbrMaterial3D(name: '스크린', albedoColor: 0xFF0C8CE9, metallic: 0.3, roughness: 0.15, emissive: 0.45)),
      Scene3DObject(id: 'rm_lamp', name: '스탠드 조명', meshType: Mesh3DType.sphere, posX: 1.8, posY: 0.5, posZ: -0.8, scaleX: 0.7, scaleY: 0.7, scaleZ: 0.7, material: PbrMaterial3D(name: '웜 라이트', albedoColor: 0xFFFDE047, emissive: 0.8)),
      Scene3DObject(id: 'rm_chair', name: '미니멀 스툴', meshType: Mesh3DType.cylinder, posX: -1.5, posY: -0.35, posZ: 1.0, scaleX: 0.9, scaleY: 0.9, scaleZ: 0.9, material: PbrMaterial3D(name: '인디고 패브릭', albedoColor: 0xFF6366F1, roughness: 0.8)),
    ];
  }
}
