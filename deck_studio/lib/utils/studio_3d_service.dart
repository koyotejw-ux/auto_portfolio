import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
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
  String? normalMapPath; // Optional external or generated tangent-space Normal Map PNG/JPG path
  String? ormMapPath; // Optional Unity/Unreal ORM packed map (R=AO, G=Roughness, B=Metallic)
  double normalStrength; // Normal map intensity (0.0 ~ 3.0)
  String normalPattern; // 'none', 'brick', 'wood', 'noise', 'grid', 'waves', 'carbon'
  bool normalFlipY; // false = OpenGL (Y+), true = DirectX / Unreal (Y-)

  PbrMaterial3D({
    this.name = 'Default PBR',
    this.albedoColor = 0xFF38BDF8,
    this.metallic = 0.15,
    this.roughness = 0.45,
    this.emissive = 0.0,
    this.texturePattern = 'none',
    this.albedoTexturePath,
    this.normalMapPath,
    this.ormMapPath,
    this.normalStrength = 1.0,
    this.normalPattern = 'none',
    this.normalFlipY = false,
  });

  bool get hasNormalMap =>
      (normalMapPath != null && normalMapPath!.isNotEmpty) || normalPattern != 'none';

  Map<String, dynamic> toJson() => {
        'name': name,
        'albedoColor': albedoColor,
        'metallic': metallic,
        'roughness': roughness,
        'emissive': emissive,
        'texturePattern': texturePattern,
        'albedoTexturePath': ?albedoTexturePath,
        'normalMapPath': ?normalMapPath,
        'ormMapPath': ?ormMapPath,
        'normalStrength': normalStrength,
        'normalPattern': normalPattern,
        'normalFlipY': normalFlipY,
      };

  factory PbrMaterial3D.fromJson(Map<String, dynamic> j) => PbrMaterial3D(
        name: j['name'] as String? ?? 'Default PBR',
        albedoColor: (j['albedoColor'] as num?)?.toInt() ?? 0xFF38BDF8,
        metallic: (j['metallic'] as num?)?.toDouble() ?? 0.15,
        roughness: (j['roughness'] as num?)?.toDouble() ?? 0.45,
        emissive: (j['emissive'] as num?)?.toDouble() ?? 0.0,
        texturePattern: j['texturePattern'] as String? ?? 'none',
        albedoTexturePath: j['albedoTexturePath'] as String?,
        normalMapPath: j['normalMapPath'] as String?,
        ormMapPath: j['ormMapPath'] as String?,
        normalStrength: (j['normalStrength'] as num?)?.toDouble() ?? 1.0,
        normalPattern: j['normalPattern'] as String? ?? 'none',
        normalFlipY: j['normalFlipY'] as bool? ?? false,
      );

  PbrMaterial3D clone() => PbrMaterial3D(
        name: name,
        albedoColor: albedoColor,
        metallic: metallic,
        roughness: roughness,
        emissive: emissive,
        texturePattern: texturePattern,
        albedoTexturePath: albedoTexturePath,
        normalMapPath: normalMapPath,
        ormMapPath: ormMapPath,
        normalStrength: normalStrength,
        normalPattern: normalPattern,
        normalFlipY: normalFlipY,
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
        ..writeln('    bsdf.inputs["Roughness"].default_value = ${o.material.roughness.toStringAsFixed(2)}');
      if (o.material.normalMapPath != null && o.material.normalMapPath!.isNotEmpty) {
        final safeNorm = o.material.normalMapPath!.replaceAll(r'\', '/');
        buf
          ..writeln('    norm_tex = mat.node_tree.nodes.new("ShaderNodeTexImage")')
          ..writeln('    norm_tex.image = bpy.data.images.load(r"$safeNorm", check_existing=True)')
          ..writeln('    norm_tex.image.colorspace_settings.name = "Non-Color"')
          ..writeln('    norm_map = mat.node_tree.nodes.new("ShaderNodeNormalMap")')
          ..writeln('    norm_map.inputs["Strength"].default_value = ${o.material.normalStrength.toStringAsFixed(2)}')
          ..writeln('    mat.node_tree.links.new(norm_tex.outputs["Color"], norm_map.inputs["Color"])')
          ..writeln('    mat.node_tree.links.new(norm_map.outputs["Normal"], bsdf.inputs["Normal"])');
      }
      buf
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
        ..writeln('            mat.SetFloat("_Glossiness", ${(1.0 - o.material.roughness).toStringAsFixed(2)}f);');
      if (o.material.hasNormalMap) {
        buf
          ..writeln('            mat.EnableKeyword("_NORMALMAP");')
          ..writeln('            mat.SetFloat("_BumpScale", ${o.material.normalStrength.toStringAsFixed(2)}f);');
      }
      buf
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

  static Scene3DObject? _buildNormalizedCustomObject({
    required String baseName,
    required List<List<double>> rawVerts,
    required List<List<int>> faces,
    PbrMaterial3D? material,
  }) {
    if (rawVerts.isEmpty || faces.isEmpty) return null;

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

    return Scene3DObject(
      id: 'obj_import_${DateTime.now().microsecondsSinceEpoch}',
      name: '$baseName (Imported)',
      meshType: Mesh3DType.customObj,
      posY: 0.2,
      scaleX: 1.5,
      scaleY: 1.5,
      scaleZ: 1.5,
      material: material ?? PbrMaterial3D(name: '${baseName}_Mat', albedoColor: 0xFF38BDF8, metallic: 0.25, roughness: 0.4),
      customVertices: normVerts,
      customFaces: faces.take(2400).toList(),
    );
  }

  /// Universal 3D model importer supporting `.obj`, `.stl` (ASCII & Binary), `.gltf`, `.glb`, `.ply`.
  static Scene3DObject? import3DModelFile(String filePath) {
    final lower = filePath.toLowerCase();
    if (lower.endsWith('.obj')) return importObjFile(filePath);
    if (lower.endsWith('.stl')) return importStlFile(filePath);
    if (lower.endsWith('.gltf')) return importGltfFile(filePath);
    if (lower.endsWith('.glb')) return importGlbFile(filePath);
    if (lower.endsWith('.ply')) return importPlyFile(filePath);
    return null;
  }

  /// Async 3D model importer that also supports `.fbx`, `.blend`, `.dae` via local Blender CLI fallback.
  static Future<Scene3DObject?> import3DModelFileAsync(String filePath) async {
    final direct = import3DModelFile(filePath);
    if (direct != null) return direct;

    final lower = filePath.toLowerCase();
    if (lower.endsWith('.fbx') || lower.endsWith('.blend') || lower.endsWith('.dae')) {
      final blender = detectBlenderExecutable();
      if (blender == null) return null;
      final tmpDir = Directory.systemTemp.createTempSync('deck3d_blender_imp_');
      try {
        final outObj = '${tmpDir.path}/converted.obj'.replaceAll(r'\', '/');
        final srcPath = filePath.replaceAll(r'\', '/');
        String importCmd;
        if (lower.endsWith('.fbx')) {
          importCmd = 'bpy.ops.import_scene.fbx(filepath=r"$srcPath")';
        } else if (lower.endsWith('.dae')) {
          importCmd = 'bpy.ops.wm.collada_import(filepath=r"$srcPath")';
        } else {
          importCmd = 'bpy.ops.wm.open_mainfile(filepath=r"$srcPath")';
        }
        final py = '''
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
$importCmd
try:
    bpy.ops.wm.obj_export(filepath=r"$outObj")
except Exception:
    bpy.ops.export_scene.obj(filepath=r"$outObj")
''';
        final pyFile = File('${tmpDir.path}/convert.py')..writeAsStringSync(py);
        await Process.run(blender, ['--background', '--python', pyFile.path]);
        if (File(outObj).existsSync()) {
          final imported = importObjFile(outObj);
          if (imported != null) {
            final baseName = filePath.replaceAll(r'\', '/').split('/').last.replaceAll(RegExp(r'\.[^.]+$'), '');
            imported.name = '$baseName (Imported)';
          }
          return imported;
        }
      } finally {
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      }
    }
    return null;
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

    final baseName = file.path.replaceAll(r'\', '/').split('/').last.replaceAll(RegExp(r'\.obj$', caseSensitive: false), '');
    return _buildNormalizedCustomObject(baseName: baseName, rawVerts: rawVerts, faces: faces);
  }

  /// Import an external `.stl` 3D model file (both ASCII STL and Binary STL supported).
  static Scene3DObject? importStlFile(String filePath) {
    final file = File(filePath);
    if (!file.existsSync()) return null;
    final bytes = file.readAsBytesSync();
    if (bytes.length < 15) return null;

    final rawVerts = <List<double>>[];
    final faces = <List<int>>[];
    final vertIndexMap = <String, int>{};

    int addVert(double x, double y, double z) {
      final key = '${(x * 10000).round()}_${(y * 10000).round()}_${(z * 10000).round()}';
      return vertIndexMap.putIfAbsent(key, () {
        final idx = rawVerts.length;
        rawVerts.add([x, y, z]);
        return idx;
      });
    }

    bool isBinary = false;
    if (bytes.length >= 84) {
      final bd = ByteData.sublistView(bytes);
      final triCount = bd.getUint32(80, Endian.little);
      if (84 + triCount * 50 == bytes.length && triCount > 0) {
        isBinary = true;
      }
    }

    if (isBinary) {
      final bd = ByteData.sublistView(bytes);
      final triCount = bd.getUint32(80, Endian.little);
      int offset = 84;
      for (int t = 0; t < triCount && offset + 50 <= bytes.length; t++) {
        // skip 12-byte normal
        final v0 = addVert(
          bd.getFloat32(offset + 12, Endian.little),
          bd.getFloat32(offset + 16, Endian.little),
          bd.getFloat32(offset + 20, Endian.little),
        );
        final v1 = addVert(
          bd.getFloat32(offset + 24, Endian.little),
          bd.getFloat32(offset + 28, Endian.little),
          bd.getFloat32(offset + 32, Endian.little),
        );
        final v2 = addVert(
          bd.getFloat32(offset + 36, Endian.little),
          bd.getFloat32(offset + 40, Endian.little),
          bd.getFloat32(offset + 44, Endian.little),
        );
        faces.add([v0, v1, v2]);
        offset += 50;
      }
    } else {
      final text = utf8.decode(bytes, allowMalformed: true);
      final curTri = <int>[];
      for (final rawLine in const LineSplitter().convert(text)) {
        final line = rawLine.trim();
        if (line.toLowerCase().startsWith('vertex ')) {
          final parts = line.split(RegExp(r'\s+'));
          if (parts.length >= 4) {
            final x = double.tryParse(parts[1]);
            final y = double.tryParse(parts[2]);
            final z = double.tryParse(parts[3]);
            if (x != null && y != null && z != null) {
              curTri.add(addVert(x, y, z));
              if (curTri.length == 3) {
                faces.add(List<int>.from(curTri));
                curTri.clear();
              }
            }
          }
        }
      }
    }

    final baseName = file.path.replaceAll(r'\', '/').split('/').last.replaceAll(RegExp(r'\.stl$', caseSensitive: false), '');
    return _buildNormalizedCustomObject(baseName: baseName, rawVerts: rawVerts, faces: faces);
  }

  /// Import an external `.gltf` (glTF 2.0 JSON with embedded base64 or external `.bin` buffer).
  static Scene3DObject? importGltfFile(String filePath) {
    final file = File(filePath);
    if (!file.existsSync()) return null;
    try {
      final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final baseDir = file.parent.path;
      final baseName = file.path.replaceAll(r'\', '/').split('/').last.replaceAll(RegExp(r'\.gltf$', caseSensitive: false), '');
      return _parseGltfJsonAndBuffers(json, baseName: baseName, baseDir: baseDir);
    } catch (_) {
      return null;
    }
  }

  /// Import an external `.glb` (glTF 2.0 Binary container).
  static Scene3DObject? importGlbFile(String filePath) {
    final file = File(filePath);
    if (!file.existsSync()) return null;
    try {
      final bytes = file.readAsBytesSync();
      if (bytes.length < 20) return null;
      final bd = ByteData.sublistView(bytes);
      final magic = bd.getUint32(0, Endian.little);
      if (magic != 0x46546C67) return null; // 'glTF'

      Map<String, dynamic>? gltfJson;
      Uint8List? binChunk;
      int offset = 12;
      while (offset + 8 <= bytes.length) {
        final chunkLen = bd.getUint32(offset, Endian.little);
        final chunkType = bd.getUint32(offset + 4, Endian.little);
        offset += 8;
        if (offset + chunkLen > bytes.length) break;
        final slice = bytes.sublist(offset, offset + chunkLen);
        if (chunkType == 0x4E4F534A) {
          // JSON
          gltfJson = jsonDecode(utf8.decode(slice)) as Map<String, dynamic>;
        } else if (chunkType == 0x004E4942) {
          // BIN
          binChunk = slice;
        }
        offset += chunkLen;
      }
      if (gltfJson == null) return null;
      final baseName = file.path.replaceAll(r'\', '/').split('/').last.replaceAll(RegExp(r'\.glb$', caseSensitive: false), '');
      return _parseGltfJsonAndBuffers(gltfJson, baseName: baseName, embeddedBin: binChunk);
    } catch (_) {
      return null;
    }
  }

  static Scene3DObject? _parseGltfJsonAndBuffers(
    Map<String, dynamic> json, {
    required String baseName,
    String? baseDir,
    Uint8List? embeddedBin,
  }) {
    final buffers = <Uint8List>[];
    final rawBuffers = (json['buffers'] as List?) ?? [];
    for (int i = 0; i < rawBuffers.length; i++) {
      final b = rawBuffers[i] as Map?;
      final uri = b?['uri']?.toString();
      if (uri == null || uri.isEmpty) {
        buffers.add(embeddedBin ?? Uint8List(0));
      } else if (uri.startsWith('data:')) {
        final comma = uri.indexOf(',');
        buffers.add(comma >= 0 ? base64Decode(uri.substring(comma + 1)) : Uint8List(0));
      } else if (baseDir != null) {
        final f = File('$baseDir/$uri');
        buffers.add(f.existsSync() ? f.readAsBytesSync() : Uint8List(0));
      } else {
        buffers.add(Uint8List(0));
      }
    }

    final bufferViews = (json['bufferViews'] as List?) ?? [];
    final accessors = (json['accessors'] as List?) ?? [];
    final meshes = (json['meshes'] as List?) ?? [];

    final rawVerts = <List<double>>[];
    final faces = <List<int>>[];

    for (final m in meshes) {
      if (m is! Map) continue;
      final primitives = (m['primitives'] as List?) ?? [];
      for (final p in primitives) {
        if (p is! Map) continue;
        final attrs = p['attributes'] as Map?;
        final posIdx = (attrs?['POSITION'] as num?)?.toInt();
        if (posIdx == null || posIdx >= accessors.length) continue;

        final posAcc = accessors[posIdx] as Map;
        final bvIdx = (posAcc['bufferView'] as num?)?.toInt();
        if (bvIdx == null || bvIdx >= bufferViews.length) continue;
        final bv = bufferViews[bvIdx] as Map;
        final bufIdx = (bv['buffer'] as num?)?.toInt() ?? 0;
        if (bufIdx >= buffers.length) continue;

        final buf = buffers[bufIdx];
        final bd = ByteData.sublistView(buf);
        final baseOffset = ((bv['byteOffset'] as num?)?.toInt() ?? 0) + ((posAcc['byteOffset'] as num?)?.toInt() ?? 0);
        final stride = (bv['byteStride'] as num?)?.toInt() ?? 12;
        final count = (posAcc['count'] as num?)?.toInt() ?? 0;

        final vertBase = rawVerts.length;
        for (int i = 0; i < count; i++) {
          final off = baseOffset + i * stride;
          if (off + 12 > buf.length) break;
          rawVerts.add([
            bd.getFloat32(off, Endian.little),
            bd.getFloat32(off + 4, Endian.little),
            bd.getFloat32(off + 8, Endian.little),
          ]);
        }

        final idxAccIndex = (p['indices'] as num?)?.toInt();
        if (idxAccIndex != null && idxAccIndex < accessors.length) {
          final idxAcc = accessors[idxAccIndex] as Map;
          final idxBvIdx = (idxAcc['bufferView'] as num?)?.toInt();
          if (idxBvIdx != null && idxBvIdx < bufferViews.length) {
            final idxBv = bufferViews[idxBvIdx] as Map;
            final idxBufIdx = (idxBv['buffer'] as num?)?.toInt() ?? 0;
            if (idxBufIdx < buffers.length) {
              final ibuf = buffers[idxBufIdx];
              final ibd = ByteData.sublistView(ibuf);
              final ibase = ((idxBv['byteOffset'] as num?)?.toInt() ?? 0) + ((idxAcc['byteOffset'] as num?)?.toInt() ?? 0);
              final icount = (idxAcc['count'] as num?)?.toInt() ?? 0;
              final compType = (idxAcc['componentType'] as num?)?.toInt() ?? 5123;
              final indices = <int>[];
              for (int i = 0; i < icount; i++) {
                if (compType == 5121 && ibase + i < ibuf.length) {
                  indices.add(ibuf[ibase + i]);
                } else if (compType == 5123 && ibase + i * 2 + 2 <= ibuf.length) {
                  indices.add(ibd.getUint16(ibase + i * 2, Endian.little));
                } else if (compType == 5125 && ibase + i * 4 + 4 <= ibuf.length) {
                  indices.add(ibd.getUint32(ibase + i * 4, Endian.little));
                }
              }
              for (int i = 0; i + 2 < indices.length; i += 3) {
                faces.add([vertBase + indices[i], vertBase + indices[i + 1], vertBase + indices[i + 2]]);
              }
            }
          }
        } else {
          for (int i = 0; i + 2 < count; i += 3) {
            faces.add([vertBase + i, vertBase + i + 1, vertBase + i + 2]);
          }
        }
      }
    }

    // Extract first PBR material if available
    PbrMaterial3D? mat;
    final mats = (json['materials'] as List?) ?? [];
    if (mats.isNotEmpty && mats.first is Map) {
      final m = mats.first as Map;
      final pbr = m['pbrMetallicRoughness'] as Map?;
      int colorVal = 0xFF38BDF8;
      final bcf = pbr?['baseColorFactor'] as List?;
      if (bcf != null && bcf.length >= 3) {
        final r = (((bcf[0] as num).toDouble()) * 255).round().clamp(0, 255);
        final g = (((bcf[1] as num).toDouble()) * 255).round().clamp(0, 255);
        final b = (((bcf[2] as num).toDouble()) * 255).round().clamp(0, 255);
        colorVal = 0xFF000000 | (r << 16) | (g << 8) | b;
      }
      mat = PbrMaterial3D(
        name: m['name']?.toString() ?? '${baseName}_Mat',
        albedoColor: colorVal,
        metallic: (pbr?['metallicFactor'] as num?)?.toDouble() ?? 0.2,
        roughness: (pbr?['roughnessFactor'] as num?)?.toDouble() ?? 0.45,
      );
    }

    return _buildNormalizedCustomObject(baseName: baseName, rawVerts: rawVerts, faces: faces, material: mat);
  }

  /// Import an external ASCII `.ply` 3D polygon model file.
  static Scene3DObject? importPlyFile(String filePath) {
    final file = File(filePath);
    if (!file.existsSync()) return null;
    final lines = file.readAsLinesSync();
    int vertCount = 0;
    int faceCount = 0;
    int headerEnd = -1;
    bool isAscii = true;

    for (int i = 0; i < lines.length; i++) {
      final l = lines[i].trim();
      if (l.startsWith('format ') && !l.contains('ascii')) isAscii = false;
      if (l.startsWith('element vertex ')) vertCount = int.tryParse(l.split(RegExp(r'\s+')).last) ?? 0;
      if (l.startsWith('element face ')) faceCount = int.tryParse(l.split(RegExp(r'\s+')).last) ?? 0;
      if (l == 'end_header') {
        headerEnd = i;
        break;
      }
    }
    if (!isAscii || headerEnd < 0 || vertCount <= 0) return null;

    final rawVerts = <List<double>>[];
    final faces = <List<int>>[];
    int cursor = headerEnd + 1;

    for (int i = 0; i < vertCount && cursor < lines.length; i++, cursor++) {
      final parts = lines[cursor].trim().split(RegExp(r'\s+'));
      if (parts.length >= 3) {
        final x = double.tryParse(parts[0]);
        final y = double.tryParse(parts[1]);
        final z = double.tryParse(parts[2]);
        if (x != null && y != null && z != null) rawVerts.add([x, y, z]);
      }
    }
    for (int i = 0; i < faceCount && cursor < lines.length; i++, cursor++) {
      final parts = lines[cursor].trim().split(RegExp(r'\s+'));
      if (parts.length >= 4) {
        final n = int.tryParse(parts[0]) ?? 0;
        if (n >= 3 && parts.length >= 1 + n) {
          final idxs = <int>[];
          for (int k = 1; k <= n; k++) {
            final idx = int.tryParse(parts[k]);
            if (idx != null && idx >= 0 && idx < rawVerts.length) idxs.add(idx);
          }
          if (idxs.length >= 3) faces.add(idxs);
        }
      }
    }

    final baseName = file.path.replaceAll(r'\', '/').split('/').last.replaceAll(RegExp(r'\.ply$', caseSensitive: false), '');
    return _buildNormalizedCustomObject(baseName: baseName, rawVerts: rawVerts, faces: faces);
  }

  /// Mesh editing helper: flip face winding (normals) on a custom 3D object.
  static void flipNormals(Scene3DObject obj) {
    obj.customFaces = obj.customFaces.map((f) => f.reversed.toList()).toList();
  }

  /// Mesh editing helper: midpoint triangle subdivision for smoother custom meshes.
  static void subdivideMesh(Scene3DObject obj) {
    if (obj.customVertices.isEmpty || obj.customFaces.isEmpty || obj.customFaces.length > 600) return;
    final verts = obj.customVertices.map((v) => List<double>.from(v)).toList();
    final newFaces = <List<int>>[];
    final midCache = <String, int>{};

    int midpoint(int a, int b) {
      final lo = math.min(a, b), hi = math.max(a, b);
      final key = '${lo}_$hi';
      return midCache.putIfAbsent(key, () {
        final va = verts[a], vb = verts[b];
        final idx = verts.length;
        verts.add([(va[0] + vb[0]) * 0.5, (va[1] + vb[1]) * 0.5, (va[2] + vb[2]) * 0.5]);
        return idx;
      });
    }

    for (final f in obj.customFaces) {
      if (f.length < 3) continue;
      for (int i = 1; i + 1 < f.length; i++) {
        final a = f[0], b = f[i], c = f[i + 1];
        final ab = midpoint(a, b);
        final bc = midpoint(b, c);
        final ca = midpoint(c, a);
        newFaces.addAll([
          [a, ab, ca],
          [b, bc, ab],
          [c, ca, bc],
          [ab, bc, ca],
        ]);
      }
    }
    obj.customVertices = verts;
    obj.customFaces = newFaces;
  }

  /// 3ds Max "Convert to Editable Poly": converts any primitive (Cube, Sphere, Cylinder, Cone, Plane)
  /// into an editable polygon mesh (`Mesh3DType.customObj`) with real local vertices & faces.
  static void convertPrimitiveToEditablePoly(Scene3DObject obj) {
    if (obj.meshType == Mesh3DType.customObj && obj.customVertices.isNotEmpty) return;
    if (obj.meshType == Mesh3DType.light || obj.meshType == Mesh3DType.camera) return;

    final verts = <List<double>>[];
    final faces = <List<int>>[];

    switch (obj.meshType) {
      case Mesh3DType.cube:
      case Mesh3DType.plane:
        final hy = obj.meshType == Mesh3DType.plane ? 0.05 : 0.5;
        verts.addAll([
          [-0.5, -hy, -0.5],
          [0.5, -hy, -0.5],
          [0.5, hy, -0.5],
          [-0.5, hy, -0.5],
          [-0.5, -hy, 0.5],
          [0.5, -hy, 0.5],
          [0.5, hy, 0.5],
          [-0.5, hy, 0.5],
        ]);
        faces.addAll([
          [0, 3, 2, 1],
          [4, 5, 6, 7],
          [0, 4, 7, 3],
          [1, 2, 6, 5],
          [3, 7, 6, 2],
          [0, 1, 5, 4],
        ]);
        break;
      case Mesh3DType.cylinder:
        const segs = 12;
        for (int i = 0; i < segs; i++) {
          final a = 2 * math.pi * i / segs;
          verts.add([math.cos(a) * 0.5, -0.5, math.sin(a) * 0.5]);
          verts.add([math.cos(a) * 0.5, 0.5, math.sin(a) * 0.5]);
        }
        final topCenter = verts.length;
        verts.add([0, 0.5, 0]);
        final botCenter = verts.length;
        verts.add([0, -0.5, 0]);
        for (int i = 0; i < segs; i++) {
          final next = (i + 1) % segs;
          final b0 = i * 2, t0 = i * 2 + 1, b1 = next * 2, t1 = next * 2 + 1;
          faces.add([b0, b1, t1, t0]);
          faces.add([topCenter, t0, t1]);
          faces.add([botCenter, b1, b0]);
        }
        break;
      case Mesh3DType.cone:
        const segs = 12;
        for (int i = 0; i < segs; i++) {
          final a = 2 * math.pi * i / segs;
          verts.add([math.cos(a) * 0.5, -0.5, math.sin(a) * 0.5]);
        }
        final apex = verts.length;
        verts.add([0, 0.6, 0]);
        final botCenter = verts.length;
        verts.add([0, -0.5, 0]);
        for (int i = 0; i < segs; i++) {
          final next = (i + 1) % segs;
          faces.add([i, next, apex]);
          faces.add([botCenter, next, i]);
        }
        break;
      case Mesh3DType.sphere:
      default:
        const rings = 6;
        const sectors = 10;
        for (int r = 0; r <= rings; r++) {
          final phi = math.pi * r / rings;
          for (int s = 0; s <= sectors; s++) {
            final theta = 2 * math.pi * s / sectors;
            verts.add([
              math.sin(phi) * math.cos(theta) * 0.55,
              math.cos(phi) * 0.55,
              math.sin(phi) * math.sin(theta) * 0.55,
            ]);
          }
        }
        for (int r = 0; r < rings; r++) {
          for (int s = 0; s < sectors; s++) {
            final a = r * (sectors + 1) + s;
            final b = (r + 1) * (sectors + 1) + s;
            final c = (r + 1) * (sectors + 1) + (s + 1);
            final d = r * (sectors + 1) + (s + 1);
            faces.add([a, b, c, d]);
          }
        }
        break;
    }

    obj.meshType = Mesh3DType.customObj;
    obj.customVertices = verts;
    obj.customFaces = faces;
  }

  /// 3ds Max Edit Poly: Extrude a specific polygon face outward along its face normal.
  static void extrudeFace(Scene3DObject obj, int faceIndex, double distance) {
    convertPrimitiveToEditablePoly(obj);
    if (faceIndex < 0 || faceIndex >= obj.customFaces.length) return;
    final face = obj.customFaces[faceIndex];
    if (face.length < 3) return;

    final v0 = obj.customVertices[face[0]];
    final v1 = obj.customVertices[face[1]];
    final v2 = obj.customVertices[face[2]];
    final ux = v1[0] - v0[0], uy = v1[1] - v0[1], uz = v1[2] - v0[2];
    final vx = v2[0] - v0[0], vy = v2[1] - v0[1], vz = v2[2] - v0[2];
    double nx = uy * vz - uz * vy;
    double ny = uz * vx - ux * vz;
    double nz = ux * vy - uy * vx;
    final len = math.sqrt(nx * nx + ny * ny + nz * nz);
    if (len > 1e-6) {
      nx /= len;
      ny /= len;
      nz /= len;
    } else {
      ny = 1.0;
    }

    final newVertIndices = <int>[];
    for (final vi in face) {
      final p = obj.customVertices[vi];
      newVertIndices.add(obj.customVertices.length);
      obj.customVertices.add([p[0] + nx * distance, p[1] + ny * distance, p[2] + nz * distance]);
    }

    // Replace original cap with extruded cap
    obj.customFaces[faceIndex] = newVertIndices;
    // Build side quad walls
    for (int i = 0; i < face.length; i++) {
      final next = (i + 1) % face.length;
      obj.customFaces.add([face[i], face[next], newVertIndices[next], newVertIndices[i]]);
    }
  }

  /// 3ds Max Edit Poly: Bevel / Chamfer modifier (insets faces and connects beveled edges).
  static void bevelMesh(Scene3DObject obj, {double inset = 0.18, double extrude = 0.06}) {
    convertPrimitiveToEditablePoly(obj);
    if (obj.customFaces.isEmpty || obj.customFaces.length > 300) return;

    final origFaces = obj.customFaces.map((f) => List<int>.from(f)).toList();
    final newFaces = <List<int>>[];

    for (final f in origFaces) {
      if (f.length < 3) continue;
      double cx = 0, cy = 0, cz = 0;
      for (final vi in f) {
        cx += obj.customVertices[vi][0];
        cy += obj.customVertices[vi][1];
        cz += obj.customVertices[vi][2];
      }
      cx /= f.length;
      cy /= f.length;
      cz /= f.length;

      final v0 = obj.customVertices[f[0]], v1 = obj.customVertices[f[1]], v2 = obj.customVertices[f[2]];
      final ux = v1[0] - v0[0], uy = v1[1] - v0[1], uz = v1[2] - v0[2];
      final vx = v2[0] - v0[0], vy = v2[1] - v0[1], vz = v2[2] - v0[2];
      double nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
      final len = math.sqrt(nx * nx + ny * ny + nz * nz);
      if (len > 1e-6) {
        nx /= len;
        ny /= len;
        nz /= len;
      }

      final inner = <int>[];
      for (final vi in f) {
        final p = obj.customVertices[vi];
        inner.add(obj.customVertices.length);
        obj.customVertices.add([
          p[0] + (cx - p[0]) * inset + nx * extrude,
          p[1] + (cy - p[1]) * inset + ny * extrude,
          p[2] + (cz - p[2]) * inset + nz * extrude,
        ]);
      }
      newFaces.add(inner);
      for (int i = 0; i < f.length; i++) {
        final next = (i + 1) % f.length;
        newFaces.add([f[i], f[next], inner[next], inner[i]]);
      }
    }
    obj.customFaces = newFaces;
  }

  /// 3ds Max Twist Modifier: rotates vertices around the Y axis proportionally to vertex Y height.
  static void applyTwistModifier(Scene3DObject obj, double angleDeg) {
    convertPrimitiveToEditablePoly(obj);
    if (obj.customVertices.isEmpty) return;
    double minY = obj.customVertices[0][1], maxY = obj.customVertices[0][1];
    for (final v in obj.customVertices) {
      if (v[1] < minY) minY = v[1];
      if (v[1] > maxY) maxY = v[1];
    }
    final spanY = (maxY - minY).clamp(0.001, double.infinity);
    final radTotal = angleDeg * math.pi / 180.0;
    for (final v in obj.customVertices) {
      final t = (v[1] - minY) / spanY - 0.5;
      final a = t * radTotal;
      final c = math.cos(a), s = math.sin(a);
      final nx = v[0] * c - v[2] * s;
      final nz = v[0] * s + v[2] * c;
      v[0] = nx;
      v[2] = nz;
    }
  }

  /// 3ds Max Taper Modifier: tapers X/Z width smoothly along the Y axis.
  static void applyTaperModifier(Scene3DObject obj, double amount) {
    convertPrimitiveToEditablePoly(obj);
    if (obj.customVertices.isEmpty) return;
    double minY = obj.customVertices[0][1], maxY = obj.customVertices[0][1];
    for (final v in obj.customVertices) {
      if (v[1] < minY) minY = v[1];
      if (v[1] > maxY) maxY = v[1];
    }
    final spanY = (maxY - minY).clamp(0.001, double.infinity);
    for (final v in obj.customVertices) {
      final t = (v[1] - minY) / spanY;
      final factor = (1.0 - t * amount).clamp(0.15, 2.5);
      v[0] *= factor;
      v[2] *= factor;
    }
  }

  /// 3ds Max Spherify Modifier: morphs mesh vertices toward a uniform sphere.
  static void applySpherifyModifier(Scene3DObject obj, double factor) {
    convertPrimitiveToEditablePoly(obj);
    if (obj.customVertices.isEmpty) return;
    final f = factor.clamp(0.0, 1.0);
    double maxR = 0.001;
    for (final v in obj.customVertices) {
      final r = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
      if (r > maxR) maxR = r;
    }
    final targetR = maxR * 0.72;
    for (final v in obj.customVertices) {
      final r = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
      if (r > 1e-6) {
        final sx = v[0] / r * targetR;
        final sy = v[1] / r * targetR;
        final sz = v[2] / r * targetR;
        v[0] = v[0] * (1 - f) + sx * f;
        v[1] = v[1] * (1 - f) + sy * f;
        v[2] = v[2] * (1 - f) + sz * f;
      }
    }
  }

  /// Extract world-space vertices & triangle indices from any Scene3DProject (used by Binary STL & Binary GLB exporters).
  static ({List<List<double>> verts, List<List<int>> tris}) _collectWorldTriangles(Scene3DProject project) {
    final objStr = generateWavefrontObjAndMtl(project).obj;
    final verts = <List<double>>[];
    final tris = <List<int>>[];
    for (final rawLine in const LineSplitter().convert(objStr)) {
      final line = rawLine.trim();
      if (line.startsWith('v ')) {
        final p = line.split(RegExp(r'\s+'));
        if (p.length >= 4) {
          verts.add([double.parse(p[1]), double.parse(p[2]), double.parse(p[3])]);
        }
      } else if (line.startsWith('f ')) {
        final p = line.split(RegExp(r'\s+')).skip(1).map((t) => int.parse(t.split('/').first) - 1).toList();
        for (int i = 1; i + 1 < p.length; i++) {
          tris.add([p[0], p[i], p[i + 1]]);
        }
      }
    }
    return (verts: verts, tris: tris);
  }

  /// Export real Binary `.stl` bytes (ready for 3D printing, CAD, Blender, Unity).
  static Uint8List generateBinaryStlBytes(Scene3DProject project) {
    final geom = _collectWorldTriangles(project);
    final triCount = geom.tris.length;
    final out = Uint8List(84 + triCount * 50);
    final bd = ByteData.sublistView(out);
    final header = utf8.encode('DeckStudio 3D Binary STL Export');
    for (int i = 0; i < header.length && i < 80; i++) {
      out[i] = header[i];
    }
    bd.setUint32(80, triCount, Endian.little);

    int off = 84;
    for (final t in geom.tris) {
      final v0 = geom.verts[t[0]], v1 = geom.verts[t[1]], v2 = geom.verts[t[2]];
      final ux = v1[0] - v0[0], uy = v1[1] - v0[1], uz = v1[2] - v0[2];
      final vx = v2[0] - v0[0], vy = v2[1] - v0[1], vz = v2[2] - v0[2];
      double nx = uy * vz - uz * vy;
      double ny = uz * vx - ux * vz;
      double nz = ux * vy - uy * vx;
      final len = math.sqrt(nx * nx + ny * ny + nz * nz);
      if (len > 1e-6) {
        nx /= len;
        ny /= len;
        nz /= len;
      }
      bd.setFloat32(off, nx, Endian.little);
      bd.setFloat32(off + 4, ny, Endian.little);
      bd.setFloat32(off + 8, nz, Endian.little);
      bd.setFloat32(off + 12, v0[0], Endian.little);
      bd.setFloat32(off + 16, v0[1], Endian.little);
      bd.setFloat32(off + 20, v0[2], Endian.little);
      bd.setFloat32(off + 24, v1[0], Endian.little);
      bd.setFloat32(off + 28, v1[1], Endian.little);
      bd.setFloat32(off + 32, v1[2], Endian.little);
      bd.setFloat32(off + 36, v2[0], Endian.little);
      bd.setFloat32(off + 40, v2[1], Endian.little);
      bd.setFloat32(off + 44, v2[2], Endian.little);
      bd.setUint16(off + 48, 0, Endian.little);
      off += 50;
    }
    return out;
  }

  /// Export real self-contained glTF 2.0 Binary `.glb` bytes (embedded mesh geometry + PBR material).
  static Uint8List generateBinaryGlbBytes(Scene3DProject project) {
    final geom = _collectWorldTriangles(project);
    final verts = geom.verts;
    final tris = geom.tris;
    final vertBytesLen = verts.length * 12;
    final idxCount = tris.length * 3;
    final idxBytesLen = idxCount * 4;
    final rawBinLen = vertBytesLen + idxBytesLen;
    final paddedBinLen = (rawBinLen + 3) & ~3;
    final binBuf = Uint8List(paddedBinLen);
    final binBd = ByteData.sublistView(binBuf);

    double minX = double.infinity, minY = double.infinity, minZ = double.infinity;
    double maxX = -double.infinity, maxY = -double.infinity, maxZ = -double.infinity;
    for (int i = 0; i < verts.length; i++) {
      final v = verts[i];
      if (v[0] < minX) minX = v[0];
      if (v[1] < minY) minY = v[1];
      if (v[2] < minZ) minZ = v[2];
      if (v[0] > maxX) maxX = v[0];
      if (v[1] > maxY) maxY = v[1];
      if (v[2] > maxZ) maxZ = v[2];
      binBd.setFloat32(i * 12, v[0], Endian.little);
      binBd.setFloat32(i * 12 + 4, v[1], Endian.little);
      binBd.setFloat32(i * 12 + 8, v[2], Endian.little);
    }
    for (int i = 0; i < tris.length; i++) {
      final off = vertBytesLen + i * 12;
      binBd.setUint32(off, tris[i][0], Endian.little);
      binBd.setUint32(off + 4, tris[i][1], Endian.little);
      binBd.setUint32(off + 8, tris[i][2], Endian.little);
    }

    final firstMeshObj = project.objects.firstWhere(
      (o) => o.isVisible && o.meshType != Mesh3DType.light && o.meshType != Mesh3DType.camera,
      orElse: () => Scene3DObject(id: 'def', name: 'Default', meshType: Mesh3DType.cube),
    );
    final r = ((firstMeshObj.material.albedoColor >> 16) & 0xFF) / 255.0;
    final g = ((firstMeshObj.material.albedoColor >> 8) & 0xFF) / 255.0;
    final b = (firstMeshObj.material.albedoColor & 0xFF) / 255.0;

    final gltf = {
      'asset': {'version': '2.0', 'generator': 'DeckStudio 3D Binary GLB Exporter'},
      'scene': 0,
      'scenes': [
        {'name': project.name, 'nodes': [0]},
      ],
      'nodes': [
        {'name': project.name, 'mesh': 0},
      ],
      'meshes': [
        {
          'name': '${project.name}_Mesh',
          'primitives': [
            {
              'attributes': {'POSITION': 0},
              'indices': 1,
              'material': 0,
            },
          ],
        },
      ],
      'materials': [
        {
          'name': firstMeshObj.material.name,
          'pbrMetallicRoughness': {
            'baseColorFactor': [r, g, b, 1.0],
            'metallicFactor': firstMeshObj.material.metallic,
            'roughnessFactor': firstMeshObj.material.roughness,
          },
        },
      ],
      'buffers': [
        {'byteLength': rawBinLen},
      ],
      'bufferViews': [
        {'buffer': 0, 'byteOffset': 0, 'byteLength': vertBytesLen, 'target': 34962},
        {'buffer': 0, 'byteOffset': vertBytesLen, 'byteLength': idxBytesLen, 'target': 34963},
      ],
      'accessors': [
        {
          'bufferView': 0,
          'componentType': 5126,
          'count': verts.length,
          'type': 'VEC3',
          'min': verts.isEmpty ? [0, 0, 0] : [minX, minY, minZ],
          'max': verts.isEmpty ? [0, 0, 0] : [maxX, maxY, maxZ],
        },
        {
          'bufferView': 1,
          'componentType': 5125,
          'count': idxCount,
          'type': 'SCALAR',
        },
      ],
    };

    final jsonBytesRaw = utf8.encode(jsonEncode(gltf));
    final paddedJsonLen = (jsonBytesRaw.length + 3) & ~3;
    final totalLen = 12 + 8 + paddedJsonLen + 8 + paddedBinLen;
    final out = Uint8List(totalLen);
    final outBd = ByteData.sublistView(out);

    // GLB Header
    outBd.setUint32(0, 0x46546C67, Endian.little); // 'glTF'
    outBd.setUint32(4, 2, Endian.little); // version 2
    outBd.setUint32(8, totalLen, Endian.little);

    // JSON Chunk
    outBd.setUint32(12, paddedJsonLen, Endian.little);
    outBd.setUint32(16, 0x4E4F534A, Endian.little); // 'JSON'
    out.setRange(20, 20 + jsonBytesRaw.length, jsonBytesRaw);
    for (int i = 20 + jsonBytesRaw.length; i < 20 + paddedJsonLen; i++) {
      out[i] = 0x20; // space padding per glTF spec
    }

    // BIN Chunk
    final binChunkOffset = 20 + paddedJsonLen;
    outBd.setUint32(binChunkOffset, paddedBinLen, Endian.little);
    outBd.setUint32(binChunkOffset + 4, 0x004E4942, Endian.little); // 'BIN\0'
    out.setRange(binChunkOffset + 8, binChunkOffset + 8 + paddedBinLen, binBuf);

    return out;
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
      if (o.material.normalMapPath != null && o.material.normalMapPath!.isNotEmpty) {
        final normName = o.material.normalMapPath!.replaceAll(r'\', '/').split('/').last;
        mtl
          ..writeln('map_Bump -bm ${o.material.normalStrength.toStringAsFixed(2)} Textures/$normName')
          ..writeln('norm Textures/$normName');
      } else if (o.material.normalPattern != 'none') {
        mtl
          ..writeln('map_Bump -bm ${o.material.normalStrength.toStringAsFixed(2)} Textures/${safeName}_normal.png')
          ..writeln('norm Textures/${safeName}_normal.png');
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

  /// Generate a tangent-space RGB Normal Map PNG (`Uint8List`) from a procedural pattern
  /// (`'brick'`, `'wood'`, `'noise'`, `'grid'`, `'waves'`, `'carbon'`).
  /// Uses Sobel finite-difference derivatives on a heightmap; supports OpenGL (Y+) & DirectX (Y- / flipY).
  static Uint8List generateProceduralNormalMapPng(
    String pattern, {
    int size = 128,
    double strength = 1.0,
    bool flipY = false,
  }) {
    final s = size.clamp(16, 512);
    final height = List.generate(s, (_) => List<double>.filled(s, 0.5));

    double hash2(int x, int y) {
      int n = x * 374761393 + y * 668265263;
      n = (n ^ (n >> 13)) * 1274126177;
      return ((n ^ (n >> 16)) & 0x7FFFFFFF) / 0x7FFFFFFF;
    }

    for (int y = 0; y < s; y++) {
      final v = y / s;
      for (int x = 0; x < s; x++) {
        final u = x / s;
        double h = 0.5;
        switch (pattern) {
          case 'brick':
            final row = (v * 6).floor();
            final uShift = (u * 3 + (row.isOdd ? 0.5 : 0.0)) % 1.0;
            final vFrac = (v * 6) % 1.0;
            final inMortar = uShift < 0.07 || uShift > 0.93 || vFrac < 0.12 || vFrac > 0.88;
            h = inMortar ? 0.15 : (0.82 + 0.08 * hash2(x ~/ 2, y ~/ 2));
            break;
          case 'wood':
            final grain = math.sin((u * 14 + math.sin(v * 6.283) * 0.45) * math.pi);
            h = 0.5 + 0.35 * grain + 0.08 * hash2(x, y ~/ 4);
            break;
          case 'grid':
            final gx = (u * 8) % 1.0;
            final gy = (v * 8) % 1.0;
            final groove = gx < 0.08 || gx > 0.92 || gy < 0.08 || gy > 0.92;
            h = groove ? 0.15 : 0.85;
            break;
          case 'waves':
            h = 0.5 + 0.4 * math.sin(u * 4 * math.pi) * math.cos(v * 4 * math.pi);
            break;
          case 'carbon':
            final cx = ((u * 12).floor() + (v * 12).floor()).isEven;
            final fx = (u * 12) % 1.0;
            final fy = (v * 12) % 1.0;
            h = cx ? (0.3 + 0.6 * math.sin(fx * math.pi)) : (0.3 + 0.6 * math.sin(fy * math.pi));
            break;
          case 'noise':
            final gx0 = x ~/ 4;
            final gy0 = y ~/ 4;
            final tx = (x % 4) / 4.0;
            final ty = (y % 4) / 4.0;
            final a = hash2(gx0, gy0);
            final b = hash2(gx0 + 1, gy0);
            final c = hash2(gx0, gy0 + 1);
            final d = hash2(gx0 + 1, gy0 + 1);
            h = (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty;
            break;
          default:
            h = 0.5;
        }
        height[y][x] = h;
      }
    }

    return generateNormalMapFromHeightGrid(height, strength: strength, flipY: flipY);
  }

  /// Convert any 2D heightmap grid (`0.0..1.0`) into a tangent-space RGB Normal Map PNG (`Uint8List`).
  static Uint8List generateNormalMapFromHeightGrid(
    List<List<double>> height, {
    double strength = 1.0,
    bool flipY = false,
  }) {
    final h = height.length;
    final w = h > 0 ? height[0].length : 0;
    if (w == 0 || h == 0) return Uint8List(0);

    final rgb = Uint8List(w * h * 3);
    final str = strength.clamp(0.0, 5.0) * 2.5;

    double sample(int x, int y) {
      final wx = ((x % w) + w) % w;
      final wy = ((y % h) + h) % h;
      return height[wy][wx];
    }

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        // Sobel kernel
        final tl = sample(x - 1, y - 1);
        final t = sample(x, y - 1);
        final tr = sample(x + 1, y - 1);
        final l = sample(x - 1, y);
        final r = sample(x + 1, y);
        final bl = sample(x - 1, y + 1);
        final b = sample(x, y + 1);
        final br = sample(x + 1, y + 1);

        final dX = (tr + 2 * r + br) - (tl + 2 * l + bl);
        final dY = (bl + 2 * b + br) - (tl + 2 * t + tr);

        double nx = -dX * str;
        double ny = (flipY ? dY : -dY) * str;
        double nz = 1.0;
        final len = math.sqrt(nx * nx + ny * ny + nz * nz);
        if (len > 1e-6) {
          nx /= len;
          ny /= len;
          nz /= len;
        }

        final idx = (y * w + x) * 3;
        rgb[idx] = ((nx * 0.5 + 0.5) * 255).round().clamp(0, 255);
        rgb[idx + 1] = ((ny * 0.5 + 0.5) * 255).round().clamp(0, 255);
        rgb[idx + 2] = ((nz * 0.5 + 0.5) * 255).round().clamp(0, 255);
      }
    }

    return _encodeRgbPng(w, h, rgb);
  }

  /// Rasterize freehand UV paint strokes onto a flat tangent-space base to produce a new Normal Map PNG.
  static Uint8List generateNormalMapFromPaintStrokes(
    List<PaintStroke3D> strokes, {
    int size = 128,
    double strength = 1.0,
    bool flipY = false,
  }) {
    final s = size.clamp(16, 512);
    final flatRgba = Uint8List(s * s * 4);
    for (int i = 0; i < s * s; i++) {
      flatRgba[i * 4] = 128;
      flatRgba[i * 4 + 1] = 128;
      flatRgba[i * 4 + 2] = 255;
      flatRgba[i * 4 + 3] = 255;
    }
    return blendNormalMapWithPaintStrokesRnm(
      width: s,
      height: s,
      baseRgba: flatRgba,
      strokes: strokes,
      detailStrength: strength,
      flipY: flipY,
      flattenMode: false,
    );
  }

  /// Bake an object's UV paint strokes directly into a Tangent-Space Normal Map PNG and bind `normalMapPath`.
  static Future<String> bakePaintStrokesToNormalMapToDisk(
    Scene3DObject obj,
    String outputDir, {
    int size = 128,
  }) async {
    final dir = Directory(outputDir);
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final png = generateNormalMapFromPaintStrokes(
      obj.paintStrokes,
      size: size,
      strength: obj.material.normalStrength,
      flipY: obj.material.normalFlipY,
    );
    final safe = obj.name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
    final outPath = '${dir.path}/${safe}_painted_normal_${DateTime.now().millisecondsSinceEpoch}.png';
    await File(outPath).writeAsBytes(png);
    obj.material.normalMapPath = outPath;
    return outPath;
  }

  /// Bake and save an object's current procedural normal map settings to a PNG file and bind `normalMapPath`.
  static Future<String> bakeNormalMapToDisk(
    Scene3DObject obj,
    String outputDir, {
    int size = 128,
  }) async {
    final dir = Directory(outputDir);
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final pattern = obj.material.normalPattern == 'none' ? 'noise' : obj.material.normalPattern;
    final png = generateProceduralNormalMapPng(
      pattern,
      size: size,
      strength: obj.material.normalStrength,
      flipY: obj.material.normalFlipY,
    );
    final safe = obj.name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
    final outPath = '${dir.path}/${safe}_normal_${DateTime.now().millisecondsSinceEpoch}.png';
    await File(outPath).writeAsBytes(png);
    obj.material.normalMapPath = outPath;
    return outPath;
  }

  /// Convert any RGBA image buffer (Albedo texture, photo, heightmap) into a Tangent-Space RGB Normal Map PNG.
  static Uint8List convertImageRgbaToNormalMapPng({
    required int width,
    required int height,
    required Uint8List rgba,
    double strength = 1.5,
    bool flipY = false,
    bool invertHeight = false,
    int smoothPasses = 0,
  }) {
    if (width <= 0 || height <= 0 || rgba.length < width * height * 4) return Uint8List(0);
    var grid = List.generate(height, (y) {
      return List<double>.generate(width, (x) {
        final i = (y * width + x) * 4;
        final lum = (0.299 * rgba[i] + 0.587 * rgba[i + 1] + 0.114 * rgba[i + 2]) / 255.0;
        return invertHeight ? (1.0 - lum) : lum;
      });
    });

    for (int pass = 0; pass < smoothPasses.clamp(0, 4); pass++) {
      final next = List.generate(height, (_) => List<double>.filled(width, 0.5));
      for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
          double sum = 0;
          for (int dy = -1; dy <= 1; dy++) {
            final wy = ((y + dy) % height + height) % height;
            for (int dx = -1; dx <= 1; dx++) {
              final wx = ((x + dx) % width + width) % width;
              sum += grid[wy][wx];
            }
          }
          next[y][x] = sum / 9.0;
        }
      }
      grid = next;
    }

    return generateNormalMapFromHeightGrid(grid, strength: strength, flipY: flipY);
  }

  /// Generate a full 4-map PBR Texture Suite + Unity/Unreal ORM Channel-Packed Map from a single RGBA texture:
  /// - `normalPng`: Tangent-Space RGB Normal Map
  /// - `aoPng`: Ambient Occlusion cavity map (grayscale)
  /// - `roughnessPng`: Roughness map derived from local luminance variance (grayscale)
  /// - `metallicPng`: Metallic map derived from chroma/luminance contrast (grayscale)
  /// - `ormPng`: Industry-standard ORM packed RGB PNG (`R = AO`, `G = Roughness`, `B = Metallic`)
  static ({
    Uint8List normalPng,
    Uint8List aoPng,
    Uint8List roughnessPng,
    Uint8List metallicPng,
    Uint8List ormPng,
  }) generatePbrMapSuiteFromRgba({
    required int width,
    required int height,
    required Uint8List rgba,
    double normalStrength = 1.5,
    bool flipY = false,
    double baseRoughness = 0.5,
    double baseMetallic = 0.15,
  }) {
    final normalPng = convertImageRgbaToNormalMapPng(
      width: width,
      height: height,
      rgba: rgba,
      strength: normalStrength,
      flipY: flipY,
      smoothPasses: 1,
    );

    final lum = Float64List(width * height);
    final sat = Float64List(width * height);
    for (int i = 0; i < width * height; i++) {
      final r = rgba[i * 4] / 255.0;
      final g = rgba[i * 4 + 1] / 255.0;
      final b = rgba[i * 4 + 2] / 255.0;
      lum[i] = 0.299 * r + 0.587 * g + 0.114 * b;
      final maxC = math.max(r, math.max(g, b));
      final minC = math.min(r, math.min(g, b));
      sat[i] = maxC > 1e-5 ? (maxC - minC) / maxC : 0.0;
    }

    final aoRgb = Uint8List(width * height * 3);
    final roughRgb = Uint8List(width * height * 3);
    final metalRgb = Uint8List(width * height * 3);
    final ormRgb = Uint8List(width * height * 3);

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final idx = y * width + x;
        double sum = 0;
        double sqSum = 0;
        for (int dy = -1; dy <= 1; dy++) {
          final wy = ((y + dy) % height + height) % height;
          for (int dx = -1; dx <= 1; dx++) {
            final wx = ((x + dx) % width + width) % width;
            final l = lum[wy * width + wx];
            sum += l;
            sqSum += l * l;
          }
        }
        final mean = sum / 9.0;
        final variance = (sqSum / 9.0 - mean * mean).clamp(0.0, 1.0);
        final stdDev = math.sqrt(variance);

        // AO: cavities darker than neighborhood get stronger occlusion
        final cavity = (mean - lum[idx]).clamp(0.0, 0.6);
        final aoVal = (1.0 - cavity * 1.4 - (1.0 - lum[idx]) * 0.2).clamp(0.15, 1.0);
        // Roughness: high local variance -> rougher surface
        final roughVal = (baseRoughness * 0.7 + stdDev * 1.8 + (1.0 - lum[idx]) * 0.15).clamp(0.05, 1.0);
        // Metallic: low saturation + higher luminance highlights -> more metallic
        final metalVal = (baseMetallic * 0.6 + (1.0 - sat[idx]) * lum[idx] * 0.5).clamp(0.0, 1.0);

        final aoByte = (aoVal * 255).round().clamp(0, 255);
        final roughByte = (roughVal * 255).round().clamp(0, 255);
        final metalByte = (metalVal * 255).round().clamp(0, 255);

        aoRgb[idx * 3] = aoByte;
        aoRgb[idx * 3 + 1] = aoByte;
        aoRgb[idx * 3 + 2] = aoByte;

        roughRgb[idx * 3] = roughByte;
        roughRgb[idx * 3 + 1] = roughByte;
        roughRgb[idx * 3 + 2] = roughByte;

        metalRgb[idx * 3] = metalByte;
        metalRgb[idx * 3 + 1] = metalByte;
        metalRgb[idx * 3 + 2] = metalByte;

        // ORM packed: R=AO, G=Roughness, B=Metallic
        ormRgb[idx * 3] = aoByte;
        ormRgb[idx * 3 + 1] = roughByte;
        ormRgb[idx * 3 + 2] = metalByte;
      }
    }

    return (
      normalPng: normalPng,
      aoPng: _encodeRgbPng(width, height, aoRgb),
      roughnessPng: _encodeRgbPng(width, height, roughRgb),
      metallicPng: _encodeRgbPng(width, height, metalRgb),
      ormPng: _encodeRgbPng(width, height, ormRgb),
    );
  }

  /// Precision pixel-level Normal Map editor for an existing Normal Map RGBA buffer:
  /// supports intensity scaling, OpenGL<->DirectX G-channel flip, R-channel flip,
  /// box/gaussian smoothing, unsharp-mask detail sharpening, and unit-vector re-normalization.
  static Uint8List editNormalMapPixels({
    required int width,
    required int height,
    required Uint8List rgba,
    double strength = 1.0,
    bool flipX = false,
    bool flipY = false,
    int smoothPasses = 0,
    double sharpen = 0.0,
    bool renormalize = true,
  }) {
    if (width <= 0 || height <= 0 || rgba.length < width * height * 4) return Uint8List(0);

    var nx = Float64List(width * height);
    var ny = Float64List(width * height);
    var nz = Float64List(width * height);

    for (int i = 0; i < width * height; i++) {
      nx[i] = (rgba[i * 4] / 255.0) * 2.0 - 1.0;
      ny[i] = (rgba[i * 4 + 1] / 255.0) * 2.0 - 1.0;
      nz[i] = ((rgba[i * 4 + 2] / 255.0) * 2.0 - 1.0).clamp(0.01, 1.0);
    }

    // Optional smoothing passes
    for (int pass = 0; pass < smoothPasses.clamp(0, 4); pass++) {
      final snx = Float64List(width * height);
      final sny = Float64List(width * height);
      final snz = Float64List(width * height);
      for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
          double ax = 0, ay = 0, az = 0;
          for (int dy = -1; dy <= 1; dy++) {
            final wy = ((y + dy) % height + height) % height;
            for (int dx = -1; dx <= 1; dx++) {
              final wx = ((x + dx) % width + width) % width;
              final k = wy * width + wx;
              ax += nx[k];
              ay += ny[k];
              az += nz[k];
            }
          }
          final idx = y * width + x;
          snx[idx] = ax / 9.0;
          sny[idx] = ay / 9.0;
          snz[idx] = az / 9.0;
        }
      }
      nx = snx;
      ny = sny;
      nz = snz;
    }

    // Optional detail sharpening (unsharp mask on X/Y derivatives)
    if (sharpen > 0.01) {
      final amt = sharpen.clamp(0.0, 2.5);
      final shx = Float64List(width * height);
      final shy = Float64List(width * height);
      for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
          double ax = 0, ay = 0;
          for (int dy = -1; dy <= 1; dy++) {
            final wy = ((y + dy) % height + height) % height;
            for (int dx = -1; dx <= 1; dx++) {
              final wx = ((x + dx) % width + width) % width;
              final k = wy * width + wx;
              ax += nx[k];
              ay += ny[k];
            }
          }
          final idx = y * width + x;
          shx[idx] = nx[idx] + (nx[idx] - ax / 9.0) * amt;
          shy[idx] = ny[idx] + (ny[idx] - ay / 9.0) * amt;
        }
      }
      nx = shx;
      ny = shy;
    }

    // Apply strength, channel flips, and re-normalization
    final outRgb = Uint8List(width * height * 3);
    final str = strength.clamp(0.0, 4.0);
    for (int i = 0; i < width * height; i++) {
      double vx = nx[i] * str * (flipX ? -1.0 : 1.0);
      double vy = ny[i] * str * (flipY ? -1.0 : 1.0);
      double vz = nz[i];
      if (renormalize) {
        final len = math.sqrt(vx * vx + vy * vy + vz * vz);
        if (len > 1e-6) {
          vx /= len;
          vy /= len;
          vz /= len;
        } else {
          vx = 0;
          vy = 0;
          vz = 1;
        }
      }
      outRgb[i * 3] = ((vx * 0.5 + 0.5) * 255.0).round().clamp(0, 255);
      outRgb[i * 3 + 1] = ((vy * 0.5 + 0.5) * 255.0).round().clamp(0, 255);
      outRgb[i * 3 + 2] = ((vz * 0.5 + 0.5) * 255.0).round().clamp(0, 255);
    }

    return _encodeRgbPng(width, height, outRgb);
  }

  /// Reoriented Normal Mapping (RNM) blender:
  /// Paints emboss/engrave brush strokes directly ON TOP of an existing Normal Map while preserving base details,
  /// OR when `flattenMode == true`, acts as a Normal Map Eraser that flattens painted areas toward (128, 128, 255).
  static Uint8List blendNormalMapWithPaintStrokesRnm({
    required int width,
    required int height,
    required Uint8List baseRgba,
    required List<PaintStroke3D> strokes,
    double detailStrength = 1.0,
    bool flipY = false,
    bool flattenMode = false,
  }) {
    if (width <= 0 || height <= 0 || baseRgba.length < width * height * 4) return Uint8List(0);

    // 1. Build stroke height & mask grids
    final heightGrid = List.generate(height, (_) => List<double>.filled(width, 0.5));
    final maskGrid = List.generate(height, (_) => List<double>.filled(width, 0.0));

    void stamp(double cx, double cy, double radPx, double delta) {
      final rCeil = radPx.ceil();
      final minX = math.max(0, (cx - rCeil).floor());
      final maxX = math.min(width - 1, (cx + rCeil).ceil());
      final minY = math.max(0, (cy - rCeil).floor());
      final maxY = math.min(height - 1, (cy + rCeil).ceil());
      for (int y = minY; y <= maxY; y++) {
        for (int x = minX; x <= maxX; x++) {
          final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
          if (d <= radPx) {
            final falloff = math.cos((d / radPx) * (math.pi * 0.5));
            final w = falloff * falloff;
            heightGrid[y][x] = (heightGrid[y][x] + delta * w).clamp(0.0, 1.0);
            maskGrid[y][x] = math.max(maskGrid[y][x], w);
          }
        }
      }
    }

    for (final st in strokes) {
      if (st.points.isEmpty) continue;
      final r = ((st.colorValue >> 16) & 0xFF) / 255.0;
      final g = ((st.colorValue >> 8) & 0xFF) / 255.0;
      final b = (st.colorValue & 0xFF) / 255.0;
      final lum = 0.299 * r + 0.587 * g + 0.114 * b;
      final delta = lum >= 0.25 ? (0.15 + lum * 0.35) : -0.35;
      final radPx = (st.strokeWidth / 256.0 * math.min(width, height)).clamp(1.5, math.min(width, height) * 0.18);

      for (int i = 0; i < st.points.length; i++) {
        final x0 = st.points[i][0].clamp(0.0, 1.0) * (width - 1);
        final y0 = st.points[i][1].clamp(0.0, 1.0) * (height - 1);
        if (i == 0 || st.points.length == 1) {
          stamp(x0, y0, radPx, delta);
        } else {
          final px = st.points[i - 1][0].clamp(0.0, 1.0) * (width - 1);
          final py = st.points[i - 1][1].clamp(0.0, 1.0) * (height - 1);
          final dist = math.sqrt((x0 - px) * (x0 - px) + (y0 - py) * (y0 - py));
          final steps = math.max(1, (dist / math.max(1.0, radPx * 0.4)).ceil());
          for (int k = 1; k <= steps; k++) {
            final t = k / steps;
            stamp(px + (x0 - px) * t, py + (y0 - py) * t, radPx, delta * 0.45);
          }
        }
      }
    }

    // 2. Blend base normal with detail normal via RNM (or flatten toward (0,0,1))
    final outRgb = Uint8List(width * height * 3);
    final str = detailStrength.clamp(0.0, 5.0) * 2.5;

    double sampleH(int x, int y) =>
        heightGrid[((y % height) + height) % height][((x % width) + width) % width];

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final i = y * width + x;
        double bx = (baseRgba[i * 4] / 255.0) * 2.0 - 1.0;
        double by = (baseRgba[i * 4 + 1] / 255.0) * 2.0 - 1.0;
        double bz = ((baseRgba[i * 4 + 2] / 255.0) * 2.0 - 1.0).clamp(0.01, 1.0);
        final bLen = math.sqrt(bx * bx + by * by + bz * bz);
        if (bLen > 1e-6) {
          bx /= bLen;
          by /= bLen;
          bz /= bLen;
        }

        double rx = bx, ry = by, rz = bz;
        if (flattenMode) {
          final m = maskGrid[y][x].clamp(0.0, 1.0);
          rx = bx * (1.0 - m);
          ry = by * (1.0 - m);
          rz = bz * (1.0 - m) + 1.0 * m;
        } else {
          final dX = (sampleH(x + 1, y - 1) + 2 * sampleH(x + 1, y) + sampleH(x + 1, y + 1)) -
              (sampleH(x - 1, y - 1) + 2 * sampleH(x - 1, y) + sampleH(x - 1, y + 1));
          final dY = (sampleH(x - 1, y + 1) + 2 * sampleH(x, y + 1) + sampleH(x + 1, y + 1)) -
              (sampleH(x - 1, y - 1) + 2 * sampleH(x, y - 1) + sampleH(x + 1, y - 1));
          double ux = -dX * str;
          double uy = (flipY ? dY : -dY) * str;
          double uz = 1.0;
          final uLen = math.sqrt(ux * ux + uy * uy + uz * uz);
          if (uLen > 1e-6) {
            ux /= uLen;
            uy /= uLen;
            uz /= uLen;
          }
          // RNM formula: t = base + (0,0,1), u = (-ux,-uy,uz), r = t * dot(t,u)/t.z - u
          final tx = bx, ty = by, tz = bz + 1.0;
          final dot = tx * (-ux) + ty * (-uy) + tz * uz;
          rx = tx * (dot / tz) + ux;
          ry = ty * (dot / tz) + uy;
          rz = tz * (dot / tz) - uz;
        }

        final rLen = math.sqrt(rx * rx + ry * ry + rz * rz);
        if (rLen > 1e-6) {
          rx /= rLen;
          ry /= rLen;
          rz /= rLen;
        }
        outRgb[i * 3] = ((rx * 0.5 + 0.5) * 255.0).round().clamp(0, 255);
        outRgb[i * 3 + 1] = ((ry * 0.5 + 0.5) * 255.0).round().clamp(0, 255);
        outRgb[i * 3 + 2] = ((rz * 0.5 + 0.5) * 255.0).round().clamp(0, 255);
      }
    }

    return _encodeRgbPng(width, height, outRgb);
  }

  /// Pure-Dart PNG decoder for standard 8-bit RGB/RGBA PNGs (filter 0..4) for headless pixel editing & testing.
  static ({int width, int height, Uint8List rgba})? decodePngToRgba(Uint8List pngBytes) {
    if (pngBytes.length < 33) return null;
    if (pngBytes[0] != 137 || pngBytes[1] != 80 || pngBytes[2] != 78 || pngBytes[3] != 71) return null;
    final bd = ByteData.sublistView(pngBytes);
    int offset = 8;
    int width = 0, height = 0, bitDepth = 0, colorType = 0;
    final idat = BytesBuilder();

    while (offset + 12 <= pngBytes.length) {
      final len = bd.getUint32(offset, Endian.big);
      final type = ascii.decode(pngBytes.sublist(offset + 4, offset + 8));
      final dataStart = offset + 8;
      if (dataStart + len + 4 > pngBytes.length) break;
      if (type == 'IHDR' && len >= 13) {
        width = bd.getUint32(dataStart, Endian.big);
        height = bd.getUint32(dataStart + 4, Endian.big);
        bitDepth = pngBytes[dataStart + 8];
        colorType = pngBytes[dataStart + 9];
      } else if (type == 'IDAT') {
        idat.add(pngBytes.sublist(dataStart, dataStart + len));
      } else if (type == 'IEND') {
        break;
      }
      offset = dataStart + len + 4;
    }

    if (width <= 0 || height <= 0 || bitDepth != 8 || (colorType != 2 && colorType != 6)) return null;
    final bpp = colorType == 6 ? 4 : 3;
    final raw = Uint8List.fromList(ZLibDecoder().convert(idat.toBytes()));
    final stride = width * bpp;
    if (raw.length < height * (stride + 1)) return null;

    final recon = Uint8List(height * stride);
    int paeth(int a, int b, int c) {
      final p = a + b - c;
      final pa = (p - a).abs();
      final pb = (p - b).abs();
      final pc = (p - c).abs();
      if (pa <= pb && pa <= pc) return a;
      if (pb <= pc) return b;
      return c;
    }

    for (int y = 0; y < height; y++) {
      final filter = raw[y * (stride + 1)];
      final srcRow = y * (stride + 1) + 1;
      final dstRow = y * stride;
      for (int x = 0; x < stride; x++) {
        final v = raw[srcRow + x];
        final a = x >= bpp ? recon[dstRow + x - bpp] : 0;
        final b = y > 0 ? recon[dstRow - stride + x] : 0;
        final c = (x >= bpp && y > 0) ? recon[dstRow - stride + x - bpp] : 0;
        int out;
        switch (filter) {
          case 1:
            out = (v + a) & 0xFF;
            break;
          case 2:
            out = (v + b) & 0xFF;
            break;
          case 3:
            out = (v + ((a + b) >> 1)) & 0xFF;
            break;
          case 4:
            out = (v + paeth(a, b, c)) & 0xFF;
            break;
          default:
            out = v;
        }
        recon[dstRow + x] = out;
      }
    }

    final rgba = Uint8List(width * height * 4);
    for (int i = 0; i < width * height; i++) {
      rgba[i * 4] = recon[i * bpp];
      rgba[i * 4 + 1] = recon[i * bpp + 1];
      rgba[i * 4 + 2] = recon[i * bpp + 2];
      rgba[i * 4 + 3] = bpp == 4 ? recon[i * bpp + 3] : 255;
    }
    return (width: width, height: height, rgba: rgba);
  }

  /// Minimal pure-Dart RGB PNG encoder (colorType=2, bitDepth=8, ZLib compressed IDAT).
  static Uint8List _encodeRgbPng(int width, int height, Uint8List rgb) {
    final rawScanlines = BytesBuilder();
    final rowLen = width * 3;
    for (int y = 0; y < height; y++) {
      rawScanlines.addByte(0); // filter type 0 (None)
      rawScanlines.add(rgb.sublist(y * rowLen, (y + 1) * rowLen));
    }
    final compressed = Uint8List.fromList(ZLibEncoder().convert(rawScanlines.toBytes()));

    int crc32(List<int> data) {
      int crc = 0xFFFFFFFF;
      for (final b in data) {
        crc ^= b;
        for (int k = 0; k < 8; k++) {
          crc = (crc & 1) != 0 ? (crc >>> 1) ^ 0xEDB88320 : (crc >>> 1);
        }
      }
      return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
    }

    Uint8List makeChunk(String type, Uint8List data) {
      final typeBytes = ascii.encode(type);
      final out = Uint8List(12 + data.length);
      final bd = ByteData.sublistView(out);
      bd.setUint32(0, data.length, Endian.big);
      out.setRange(4, 8, typeBytes);
      out.setRange(8, 8 + data.length, data);
      final crcInput = Uint8List(4 + data.length)
        ..setRange(0, 4, typeBytes)
        ..setRange(4, 4 + data.length, data);
      bd.setUint32(8 + data.length, crc32(crcInput), Endian.big);
      return out;
    }

    final ihdr = Uint8List(13);
    final ihdrBd = ByteData.sublistView(ihdr);
    ihdrBd.setUint32(0, width, Endian.big);
    ihdrBd.setUint32(4, height, Endian.big);
    ihdr[8] = 8; // bit depth
    ihdr[9] = 2; // RGB
    ihdr[10] = 0;
    ihdr[11] = 0;
    ihdr[12] = 0;

    final png = BytesBuilder()
      ..add([137, 80, 78, 71, 13, 10, 26, 10])
      ..add(makeChunk('IHDR', ihdr))
      ..add(makeChunk('IDAT', compressed))
      ..add(makeChunk('IEND', Uint8List(0)));
    return png.toBytes();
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
    - _BumpScale: ${o.material.normalStrength.toStringAsFixed(3)}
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
        if (o.material.hasNormalMap)
          'extras': {
            'normalStrength': o.material.normalStrength,
            'normalPattern': o.material.normalPattern,
            'normalFlipY': o.material.normalFlipY,
            'normalMapPath': ?o.material.normalMapPath,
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

    Future<void> writeBin(String rel, Uint8List bytes) async {
      final f = File('${root.path}/$rel');
      if (!f.parent.existsSync()) f.parent.createSync(recursive: true);
      await f.writeAsBytes(bytes);
      created.add(f.path);
    }

    if (format == 'scene' || format == 'all') {
      await writeF('Scenes/$baseName.unity', generateUnitySceneYaml(project));
      await writeF('Scenes/$baseName.tscn', generateGodotTscn(project));
      await writeF('Scenes/$baseName.gltf', generateGltfSceneJson(project));
      await writeF('Scenes/$baseName.deck3d.json', const JsonEncoder.withIndent('  ').convert(project.toJson()));
    }

    if (format == 'obj' || format == 'glb' || format == 'stl' || format == 'all') {
      await writeF('$baseName.obj', meshData.obj);
      await writeF('$baseName.mtl', meshData.mtl);
      await writeBin('$baseName.glb', generateBinaryGlbBytes(project));
      await writeBin('$baseName.stl', generateBinaryStlBytes(project));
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

    // Copy any external mapped albedo & normal map texture images into Textures/ (or auto-bake procedural normal maps)
    int normObjIdx = 0;
    for (final o in project.objects) {
      final tp = o.material.albedoTexturePath;
      if (tp != null && tp.isNotEmpty && File(tp).existsSync()) {
        final texName = tp.replaceAll(r'\', '/').split('/').last;
        final dest = File('${root.path}/Textures/$texName');
        if (!dest.parent.existsSync()) dest.parent.createSync(recursive: true);
        await File(tp).copy(dest.path);
        created.add(dest.path);
      }

      final np = o.material.normalMapPath;
      if (np != null && np.isNotEmpty && File(np).existsSync()) {
        final normName = np.replaceAll(r'\', '/').split('/').last;
        final dest = File('${root.path}/Textures/$normName');
        if (!dest.parent.existsSync()) dest.parent.createSync(recursive: true);
        await File(np).copy(dest.path);
        created.add(dest.path);
      } else if (o.material.normalPattern != 'none' &&
          o.meshType != Mesh3DType.light &&
          o.meshType != Mesh3DType.camera) {
        final safeObj = 'Obj_${normObjIdx}_${o.name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_')}';
        final png = generateProceduralNormalMapPng(
          o.material.normalPattern,
          size: 128,
          strength: o.material.normalStrength,
          flipY: o.material.normalFlipY,
        );
        await writeBin('Textures/${safeObj}_normal.png', png);
      }
      if (o.isVisible && o.meshType != Mesh3DType.light && o.meshType != Mesh3DType.camera) {
        normObjIdx++;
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
