import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../models/deck_model.dart';
import '../utils/studio_3d_service.dart';

/// Interactive 3D Engine & Asset Studio inside DeckStudio.
/// Supports creating/editing/deleting 3D projects for Unity, Unreal, Godot, Blender, and Three.js,
/// free PBR material mapping, Blender headless GLB/FBX export, and AI 3D scene generation.
class Studio3DModal extends StatefulWidget {
  final String? workspaceRoot;
  final ValueChanged<DeckElement>? onInsertToCanvas;

  const Studio3DModal({
    super.key,
    this.workspaceRoot,
    this.onInsertToCanvas,
  });

  @override
  State<Studio3DModal> createState() => _Studio3DModalState();
}

class _Studio3DModalState extends State<Studio3DModal> {
  final GlobalKey _viewportCaptureKey = GlobalKey();
  final GlobalKey _uvCanvasCaptureKey = GlobalKey();
  late Scene3DProject _project;
  String? _selectedObjectId;

  // Interactive 3D Orbit Camera + Wireframe + Pan + 3ds Max Snapping
  double _yaw = -0.65;
  double _pitch = 0.42;
  double _zoom = 1.0;
  Offset _panOffset = Offset.zero;
  bool _wireframeMode = false;
  bool _gridSnap = false;
  bool _angleSnap = false;

  // 3D Scene Undo / Redo Snapshot Stacks
  final List<String> _undoStack = [];
  final List<String> _redoStack = [];

  // ZBrush Sculpting & UV Texture Paint Mode
  String _editMode = 'object'; // 'object', 'sculpt', 'paint'
  String _sculptBrush = 'clay'; // 'clay', 'carve', 'smooth'
  double _sculptRadius = 0.28;
  double _sculptStrength = 0.14;
  bool _sculptSymmetryX = true;

  int _paintColor = 0xFF38BDF8;
  double _paintWidth = 10.0;
  PaintStroke3D? _activePaintStroke;

  bool _isGeneratingAi = false;
  bool _isExporting = false;

  final TextEditingController _aiPromptCtrl = TextEditingController();
  final TextEditingController _objNameCtrl = TextEditingController();

  static const List<int> _colorPalette = [
    0xFF0C8CE9,
    0xFF9747FF,
    0xFF10B981,
    0xFFF59E0B,
    0xFFF43F5E,
    0xFF22D3EE,
    0xFFE2E8F0,
    0xFF334155,
    0xFFB45309,
    0xFFFDE047,
  ];

  Scene3DObject? get _selectedObject {
    if (_selectedObjectId == null) return null;
    for (final o in _project.objects) {
      if (o.id == _selectedObjectId) return o;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    final saved = Studio3DService.listProjects(widget.workspaceRoot);
    _project = saved.isNotEmpty ? saved.first : Studio3DService.createDefaultProject();
    if (_project.objects.length > 1) {
      _selectObject(_project.objects[1]);
    }
  }

  @override
  void dispose() {
    _aiPromptCtrl.dispose();
    _objNameCtrl.dispose();
    super.dispose();
  }

  void _recordUndo() {
    _undoStack.add(jsonEncode(_project.toJson()));
    if (_undoStack.length > 30) _undoStack.removeAt(0);
    _redoStack.clear();
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(jsonEncode(_project.toJson()));
    final prev = jsonDecode(_undoStack.removeLast()) as Map<String, dynamic>;
    setState(() {
      _project = Scene3DProject.fromJson(prev, dir: _project.projectDir);
      if (!_project.objects.any((o) => o.id == _selectedObjectId)) {
        _selectedObjectId = null;
      }
    });
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(jsonEncode(_project.toJson()));
    final next = jsonDecode(_redoStack.removeLast()) as Map<String, dynamic>;
    setState(() {
      _project = Scene3DProject.fromJson(next, dir: _project.projectDir);
      if (!_project.objects.any((o) => o.id == _selectedObjectId)) {
        _selectedObjectId = null;
      }
    });
  }

  Future<void> _importExternalObjModel() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: '3D 모델(.obj / .stl / .gltf / .glb / .ply / .fbx / .blend) 불러오기',
      type: FileType.custom,
      allowedExtensions: ['obj', 'stl', 'gltf', 'glb', 'ply', 'fbx', 'blend', 'dae'],
    );
    if (picked.isEmpty || picked.first.path == null) return;
    final path = picked.first.path!;
    final imported = await Studio3DService.import3DModelFileAsync(path);
    if (!mounted) return;
    if (imported == null) {
      final lower = path.toLowerCase();
      final msg = (lower.endsWith('.fbx') || lower.endsWith('.blend') || lower.endsWith('.dae'))
          ? 'FBX/BLEND/DAE 임포트는 로컬 Blender 설치가 필요합니다. (.obj / .stl / .gltf / .glb / .ply는 즉시 지원)'
          : '유효한 3D 모델(.obj/.stl/.gltf/.glb/.ply) 메시를 읽지 못했습니다.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
      );
      return;
    }
    _recordUndo();
    setState(() {
      _project.objects.add(imported);
      _selectObject(imported);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ 3D 모델 [${imported.name}] 임포트 완료! (정점 ${imported.customVertices.length} · 면 ${imported.customFaces.length})'),
        backgroundColor: const Color(0xFF10B981),
      ),
    );
  }

  Future<void> _pickExternalTexture(Scene3DObject obj) async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'PBR 텍스처 이미지(.png / .jpg) 선택',
      type: FileType.image,
    );
    if (picked.isEmpty || picked.first.path == null || !mounted) return;
    _recordUndo();
    setState(() => obj.material.albedoTexturePath = picked.first.path!);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('🖼 텍스처 맵 연결 완료: ${picked.first.name}'), backgroundColor: const Color(0xFF0C8CE9)),
    );
  }

  Future<void> _pickNormalMap(Scene3DObject obj) async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: '노멀맵 이미지(.png / .jpg) 선택',
      type: FileType.image,
    );
    if (picked.isEmpty || picked.first.path == null || !mounted) return;
    _recordUndo();
    setState(() => obj.material.normalMapPath = picked.first.path!);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('🟣 노멀맵 연결 완료: ${picked.first.name}'), backgroundColor: const Color(0xFF8B5CF6)),
    );
  }

  Future<void> _bakeNormalMapPng(Scene3DObject obj) async {
    try {
      final texDir = '${Studio3DService.getProjectsRoot(widget.workspaceRoot).path}/Textures';
      _recordUndo();
      final outPath = await Studio3DService.bakeNormalMapToDisk(obj, texDir, size: 256);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ 노멀맵 PNG(256x256) 생성 및 연결 완료!\n$outPath'),
          backgroundColor: const Color(0xFF8B5CF6),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('노멀맵 PNG 생성 오류: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<({int width, int height, Uint8List rgba})?> _decodeImageFileToRgba(
    String filePath, {
    int maxDim = 256,
  }) async {
    final file = File(filePath);
    if (!file.existsSync()) return null;
    final bytes = await file.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: maxDim);
    final frame = await codec.getNextFrame();
    final img = frame.image;
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (bd == null) return null;
    return (width: img.width, height: img.height, rgba: bd.buffer.asUint8List());
  }

  Future<void> _bakePbrOrmSuite(Scene3DObject obj) async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'PBR 4종 + ORM 맵을 추출할 사진/알베도(.png / .jpg) 선택',
      type: FileType.image,
    );
    if (picked.isEmpty || picked.first.path == null) return;
    try {
      final decoded = await _decodeImageFileToRgba(picked.first.path!, maxDim: 256);
      if (decoded == null || !mounted) return;
      final suite = Studio3DService.generatePbrMapSuiteFromRgba(
        width: decoded.width,
        height: decoded.height,
        rgba: decoded.rgba,
        normalStrength: obj.material.normalStrength,
        flipY: obj.material.normalFlipY,
        baseRoughness: obj.material.roughness,
        baseMetallic: obj.material.metallic,
      );
      final texDir = Directory('${Studio3DService.getProjectsRoot(widget.workspaceRoot).path}/Textures');
      if (!texDir.existsSync()) texDir.createSync(recursive: true);
      final safe = obj.name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
      final ts = DateTime.now().millisecondsSinceEpoch;
      final normPath = '${texDir.path}/${safe}_normal_$ts.png';
      final aoPath = '${texDir.path}/${safe}_ao_$ts.png';
      final roughPath = '${texDir.path}/${safe}_roughness_$ts.png';
      final metalPath = '${texDir.path}/${safe}_metallic_$ts.png';
      final ormPath = '${texDir.path}/${safe}_orm_$ts.png';
      await File(normPath).writeAsBytes(suite.normalPng);
      await File(aoPath).writeAsBytes(suite.aoPng);
      await File(roughPath).writeAsBytes(suite.roughnessPng);
      await File(metalPath).writeAsBytes(suite.metallicPng);
      await File(ormPath).writeAsBytes(suite.ormPng);
      if (!mounted) return;
      _recordUndo();
      setState(() {
        obj.material.normalMapPath = normPath;
        obj.material.ormMapPath = ormPath;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ PBR 4종(Normal/AO/Roughness/Metallic) + ORM 패킹 PNG 생성 완료!\n$ormPath'),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PBR ORM 베이크 오류: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _convertImageToNormalMap(Scene3DObject obj) async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: '노멀맵으로 변환할 사진/알베도/하이트맵(.png / .jpg) 선택',
      type: FileType.image,
    );
    if (picked.isEmpty || picked.first.path == null) return;
    final srcPath = picked.first.path!;

    try {
      final decoded = await _decodeImageFileToRgba(srcPath, maxDim: 256);
      if (decoded == null || !mounted) return;
      final png = Studio3DService.convertImageRgbaToNormalMapPng(
        width: decoded.width,
        height: decoded.height,
        rgba: decoded.rgba,
        strength: obj.material.normalStrength,
        flipY: obj.material.normalFlipY,
        smoothPasses: 1,
      );
      final texDir = Directory('${Studio3DService.getProjectsRoot(widget.workspaceRoot).path}/Textures');
      if (!texDir.existsSync()) texDir.createSync(recursive: true);
      final safe = obj.name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
      final outPath = '${texDir.path}/${safe}_img2norm_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(outPath).writeAsBytes(png);
      if (!mounted) return;
      _recordUndo();
      setState(() => obj.material.normalMapPath = outPath);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ 사진/텍스처 → 노멀맵 변환 완료! (${decoded.width}x${decoded.height})\n$outPath'),
          backgroundColor: const Color(0xFF8B5CF6),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('이미지→노멀맵 변환 오류: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _blendPaintOntoNormalMap(Scene3DObject obj, {required bool flattenMode}) async {
    if (obj.paintStrokes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먼저 UV 캔버스에 브러시 스트로크를 그려주세요.'), backgroundColor: Colors.orange),
      );
      return;
    }
    try {
      ({int width, int height, Uint8List rgba})? base;
      if (obj.material.normalMapPath != null && File(obj.material.normalMapPath!).existsSync()) {
        base = await _decodeImageFileToRgba(obj.material.normalMapPath!, maxDim: 256);
      } else {
        final pat = obj.material.normalPattern == 'none' ? 'noise' : obj.material.normalPattern;
        final basePng = Studio3DService.generateProceduralNormalMapPng(
          pat,
          size: 128,
          strength: obj.material.normalStrength,
          flipY: obj.material.normalFlipY,
        );
        base = Studio3DService.decodePngToRgba(basePng);
      }
      if (base == null || !mounted) return;

      final blended = Studio3DService.blendNormalMapWithPaintStrokesRnm(
        width: base.width,
        height: base.height,
        baseRgba: base.rgba,
        strokes: obj.paintStrokes,
        detailStrength: obj.material.normalStrength,
        flipY: obj.material.normalFlipY,
        flattenMode: flattenMode,
      );
      final texDir = Directory('${Studio3DService.getProjectsRoot(widget.workspaceRoot).path}/Textures');
      if (!texDir.existsSync()) texDir.createSync(recursive: true);
      final safe = obj.name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
      final tag = flattenMode ? 'flat' : 'rnm';
      final outPath = '${texDir.path}/${safe}_${tag}_normal_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(outPath).writeAsBytes(blended);
      if (!mounted) return;
      _recordUndo();
      setState(() => obj.material.normalMapPath = outPath);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            flattenMode
                ? '✅ 선택 스트로크 부위 평탄화(Flat 지우개) 저장 완료!\n$outPath'
                : '✅ 기존 노멀맵 위 브러시 RNM 합성 저장 완료!\n$outPath',
          ),
          backgroundColor: const Color(0xFF8B5CF6),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('노멀맵 합성 오류: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _openNormalMapPixelEditorDialog(Scene3DObject obj) async {
    ({int width, int height, Uint8List rgba})? decoded;
    Uint8List? beforePng;

    if (obj.material.normalMapPath != null && File(obj.material.normalMapPath!).existsSync()) {
      beforePng = await File(obj.material.normalMapPath!).readAsBytes();
      decoded = await _decodeImageFileToRgba(obj.material.normalMapPath!, maxDim: 192);
    } else {
      final pat = obj.material.normalPattern == 'none' ? 'brick' : obj.material.normalPattern;
      beforePng = Studio3DService.generateProceduralNormalMapPng(
        pat,
        size: 128,
        strength: obj.material.normalStrength,
        flipY: obj.material.normalFlipY,
      );
      decoded = Studio3DService.decodePngToRgba(beforePng);
    }
    if (decoded == null || !mounted) return;

    double strength = 1.0;
    int smoothPasses = 0;
    double sharpen = 0.0;
    bool flipX = false;
    bool flipY = false;
    bool renormalize = true;

    Uint8List buildAfter() => Studio3DService.editNormalMapPixels(
          width: decoded!.width,
          height: decoded.height,
          rgba: decoded.rgba,
          strength: strength,
          flipX: flipX,
          flipY: flipY,
          smoothPasses: smoothPasses,
          sharpen: sharpen,
          renormalize: renormalize,
        );

    Uint8List afterPng = buildAfter();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF1F222A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text('노멀맵 픽셀 정밀 편집기', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        const Text('원본 (Before)', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(beforePng!, width: 150, height: 150, fit: BoxFit.cover),
                        ),
                      ],
                    ),
                    const Icon(Icons.arrow_forward_rounded, color: Color(0xFFA78BFA)),
                    Column(
                      children: [
                        const Text('편집 결과 (After)', style: TextStyle(color: Color(0xFFC4B5FD), fontSize: 11, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(afterPng, width: 150, height: 150, fit: BoxFit.cover, gaplessPlayback: true),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _sliderRow('강도', strength, 0.1, 3.0, (v) => setDlg(() { strength = v; afterPng = buildAfter(); })),
                _sliderRow('블러', smoothPasses.toDouble(), 0, 3, (v) => setDlg(() { smoothPasses = v.round(); afterPng = buildAfter(); })),
                _sliderRow('샤픈', sharpen, 0.0, 2.0, (v) => setDlg(() { sharpen = v; afterPng = buildAfter(); })),
                Wrap(
                  spacing: 12,
                  children: [
                    FilterChip(
                      label: const Text('X 반전 (R-)', style: TextStyle(fontSize: 11)),
                      selected: flipX,
                      onSelected: (v) => setDlg(() { flipX = v; afterPng = buildAfter(); }),
                    ),
                    FilterChip(
                      label: const Text('Y 반전 (OpenGL↔DX)', style: TextStyle(fontSize: 11)),
                      selected: flipY,
                      onSelected: (v) => setDlg(() { flipY = v; afterPng = buildAfter(); }),
                    ),
                    FilterChip(
                      label: const Text('재정규화', style: TextStyle(fontSize: 11)),
                      selected: renormalize,
                      onSelected: (v) => setDlg(() { renormalize = v; afterPng = buildAfter(); }),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
            ElevatedButton.icon(
              onPressed: () async {
                final texDir = Directory('${Studio3DService.getProjectsRoot(widget.workspaceRoot).path}/Textures');
                if (!texDir.existsSync()) texDir.createSync(recursive: true);
                final safe = obj.name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
                final outPath = '${texDir.path}/${safe}_edited_normal_${DateTime.now().millisecondsSinceEpoch}.png';
                await File(outPath).writeAsBytes(afterPng);
                if (!mounted) return;
                _recordUndo();
                setState(() => obj.material.normalMapPath = outPath);
                if (ctx.mounted) Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('✅ 정밀 편집된 노멀맵 PNG 저장 & 적용 완료!\n$outPath'), backgroundColor: const Color(0xFF8B5CF6)),
                );
              },
              icon: const Icon(Icons.save_rounded, size: 15),
              label: const Text('수정본 PNG 저장 & 적용'),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7C3AED), foregroundColor: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _bakePaintStrokesToNormalMap(Scene3DObject obj) async {
    if (obj.paintStrokes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먼저 UV 캔버스에 브러시로 요철을 그려주세요.'), backgroundColor: Colors.orange),
      );
      return;
    }
    try {
      final texDir = '${Studio3DService.getProjectsRoot(widget.workspaceRoot).path}/Textures';
      _recordUndo();
      final outPath = await Studio3DService.bakePaintStrokesToNormalMapToDisk(obj, texDir, size: 256);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ 브러시 페인트 → 노멀맵 PNG(256x256) 변환 및 적용 완료!\n$outPath'),
          backgroundColor: const Color(0xFF8B5CF6),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('페인트 노멀맵 변환 오류: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _bakeUvPaintToPng(Scene3DObject obj) async {
    try {
      final boundary = _uvCanvasCaptureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final texDir = Directory('${Studio3DService.getProjectsRoot(widget.workspaceRoot).path}/Textures');
      if (!texDir.existsSync()) texDir.createSync(recursive: true);
      final safe = obj.name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
      final path = '${texDir.path}/${safe}_uv_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(path).writeAsBytes(bytes.buffer.asUint8List());
      if (!mounted) return;
      setState(() => obj.material.albedoTexturePath = path);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ UV 페인트 텍스처 PNG 저장 및 머티리얼 연결 완료!\n$path'), backgroundColor: const Color(0xFF10B981)),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('텍스처 저장 오류: $e')));
      }
    }
  }

  /// 3D Screen Picking: find closest projected 3D object to tap position
  void _pickObjectInViewport(Offset tapPos, Size size) {
    Scene3DObject? best;
    double bestDist = 72.0;
    for (final o in _project.objects.where((e) => e.isVisible)) {
      final cy = math.cos(_yaw), sy = math.sin(_yaw);
      final x1 = o.posX * cy - o.posZ * sy;
      final z1 = o.posX * sy + o.posZ * cy;
      final cp = math.cos(_pitch), sp = math.sin(_pitch);
      final y2 = o.posY * cp - z1 * sp;
      final z2 = o.posY * sp + z1 * cp;
      final persp = (12.0 / (12.0 - z2).clamp(1.5, 40.0)) * 68.0 * _zoom;
      final screenPos = Offset(size.width / 2 + _panOffset.dx + x1 * persp, size.height / 2 + _panOffset.dy - y2 * persp);
      final dist = (screenPos - tapPos).distance;
      if (dist < bestDist) {
        bestDist = dist;
        best = o;
      }
    }
    _selectObject(best);
  }

  void _selectObject(Scene3DObject? obj) {
    setState(() {
      _selectedObjectId = obj?.id;
      if (obj != null) _objNameCtrl.text = obj.name;
    });
  }

  void _addPrimitive(Mesh3DType type) {
    _recordUndo();
    final idx = _project.objects.length + 1;
    final label = switch (type) {
      Mesh3DType.cube => '큐브 $idx',
      Mesh3DType.sphere => '구체 $idx',
      Mesh3DType.cylinder => '원기둥 $idx',
      Mesh3DType.cone => '원뿔 $idx',
      Mesh3DType.plane => '바닥 평면 $idx',
      Mesh3DType.light => '조명 $idx',
      Mesh3DType.camera => '카메라 $idx',
      Mesh3DType.customObj => '임포트 3D 모델 $idx',
    };
    final obj = Scene3DObject(
      id: 'obj_${DateTime.now().microsecondsSinceEpoch}',
      name: label,
      meshType: type,
      posX: ((idx % 4) - 1.5) * 1.1,
      posY: type == Mesh3DType.plane ? -1.0 : (type == Mesh3DType.light ? 3.5 : 0.2),
      posZ: ((idx ~/ 4) % 3) * 1.0,
      scaleX: type == Mesh3DType.plane ? 5.0 : 1.0,
      scaleY: type == Mesh3DType.plane ? 0.15 : 1.0,
      scaleZ: type == Mesh3DType.plane ? 5.0 : 1.0,
      material: PbrMaterial3D(
        albedoColor: type == Mesh3DType.light ? 0xFFFDE047 : _colorPalette[idx % _colorPalette.length],
        emissive: type == Mesh3DType.light ? 1.0 : 0.0,
      ),
    );
    setState(() {
      _project.objects.add(obj);
      _selectObject(obj);
    });
  }

  Future<void> _createNewProjectDialog() async {
    final nameCtrl = TextEditingController(text: 'New3DScene_${DateTime.now().minute}');
    Engine3DType chosenEngine = _project.targetEngine;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: const Color(0xFF2C2C2C),
          title: const Text('신규 3D 엔진 프로젝트 생성', style: TextStyle(color: Colors.white, fontSize: 14)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 12.5),
                decoration: const InputDecoration(
                  labelText: '프로젝트 이름',
                  labelStyle: TextStyle(color: Color(0xFFB3B3B3)),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<Engine3DType>(
                initialValue: chosenEngine,
                dropdownColor: const Color(0xFF2C2C2C),
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(labelText: '타겟 3D 엔진'),
                items: Engine3DType.values
                    .map((e) => DropdownMenuItem(value: e, child: Text(e.name.toUpperCase())))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setLocal(() => chosenEngine = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0C8CE9)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('생성'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      final newProj = Studio3DService.createDefaultProject(
        name: nameCtrl.text.trim().isEmpty ? 'New3DScene' : nameCtrl.text.trim(),
        engine: chosenEngine,
      );
      await Studio3DService.saveProjectToDisk(newProj, widget.workspaceRoot);
      if (!mounted) return;
      setState(() {
        _project = newProj;
        _selectedObjectId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('신규 ${chosenEngine.name.toUpperCase()} 3D 프로젝트 [${newProj.name}] 생성 완료!'), backgroundColor: const Color(0xFF10B981)),
      );
    }
  }

  Future<void> _openProjectPickerDialog() async {
    final projects = Studio3DService.listProjects(widget.workspaceRoot);
    if (projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('저장된 3D 프로젝트가 없습니다. [저장/동기화]로 먼저 저장해 주세요.')),
      );
      return;
    }
    final picked = await showDialog<Scene3DProject>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C2C),
        title: const Text('3D 프로젝트 열기', style: TextStyle(color: Colors.white, fontSize: 14)),
        content: SizedBox(
          width: 380,
          height: 260,
          child: ListView.builder(
            itemCount: projects.length,
            itemBuilder: (_, i) {
              final p = projects[i];
              return ListTile(
                dense: true,
                leading: const Icon(Icons.view_in_ar_rounded, color: Color(0xFF0C8CE9)),
                title: Text(p.name, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                subtitle: Text('${p.targetEngine.name.toUpperCase()} · 오브젝트 ${p.objects.length}개', style: const TextStyle(color: Color(0xFF999999), fontSize: 11)),
                onTap: () => Navigator.pop(ctx, p),
              );
            },
          ),
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _project = picked;
        _selectedObjectId = null;
      });
    }
  }

  Future<void> _saveAndSyncProject() async {
    final path = await Studio3DService.saveProjectToDisk(_project, widget.workspaceRoot);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ ${_project.targetEngine.name.toUpperCase()} + Blender 프로젝트 저장 완료: $path'),
        backgroundColor: const Color(0xFF10B981),
      ),
    );
  }

  Future<void> _deleteCurrentProject() async {
    final deleted = await Studio3DService.deleteProjectFromDisk(_project);
    if (!mounted) return;
    setState(() {
      _project = Studio3DService.createDefaultProject();
      _selectedObjectId = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(deleted ? '🗑 로컬 3D 프로젝트 폴더를 삭제했습니다.' : '저장되지 않은 임시 씬을 초기화했습니다.'),
        backgroundColor: const Color(0xFFF43F5E),
      ),
    );
  }

  Future<void> _openResourceExportDialog() async {
    String selectedFormat = 'unity';
    String targetDir = Studio3DService.getProjectsRoot(widget.workspaceRoot).path;

    final formats = [
      ('scene', '3D 씬 파일 내보내기 (.unity + .tscn + .gltf)', 'Unity / Godot / Blender / Unreal에서 바로 여는 네이티브 씬'),
      ('unity', 'Unity 리소스 팩 (.unity + .obj + .mtl + .mat + C#)', 'Assets/ 폴더에 드래그 앤 드롭으로 씬·모델·머티리얼 즉시 임포트'),
      ('blender', 'Blender 리소스 팩 (.obj + .mtl + .gltf + .py)', 'Blender에서 바로 임포트 및 .blend/.glb/.fbx 자동 빌드'),
      ('obj', '범용 3D 모델 (Wavefront .obj + .mtl · 스컬프트 반영)', 'Unity / Unreal / Blender / Godot 모두 호환'),
      ('unreal', 'Unreal Engine 5 리소스 팩 (.uproject + .obj + Python)', 'Unreal Content Browser 임포트 및 레벨 자동 배치'),
      ('godot', 'Godot 4 리소스 팩 (project.godot + main.tscn + .obj)', 'Godot 4에서 즉시 3D 씬으로 열기'),
      ('threejs', 'Web 3D 패키지 (Three.js index.html)', '설치 없이 브라우저에서 즉시 3D 미리보기'),
      ('all', '전체 씬 + 엔진 일괄 내보내기 (All-in-One)', '위 모든 씬과 리소스 팩을 한 번에 생성'),
    ];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: const Color(0xFF2C2C2C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFF424242)),
          ),
          title: const Row(
            children: [
              Icon(Icons.file_download_outlined, color: Color(0xFF38BDF8), size: 18),
              SizedBox(width: 8),
              Text('3D 리소스 파일 내보내기 (Export)', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SizedBox(
            width: 520,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Destination folder picker
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF3E3E3E)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.folder_outlined, size: 15, color: Color(0xFF999999)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          targetDir,
                          style: const TextStyle(color: Color(0xFFD4D4D4), fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final picked = await FilePicker.pickFiles(dialogTitle: '내보낼 위치의 임의 파일 선택 (또는 기본 폴더 사용)');
                          if (picked.isNotEmpty && picked.first.path != null) {
                            setLocal(() => targetDir = File(picked.first.path!).parent.path);
                          }
                        },
                        child: const Text('폴더 변경', style: TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ...formats.map((f) {
                  final isSel = selectedFormat == f.$1;
                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setLocal(() => selectedFormat = f.$1),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSel ? const Color(0xFF0C8CE9).withValues(alpha: 0.2) : const Color(0xFF363636),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: isSel ? const Color(0xFF0C8CE9) : Colors.transparent),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSel ? Icons.radio_button_checked : Icons.radio_button_off,
                            size: 15,
                            color: isSel ? const Color(0xFF38BDF8) : const Color(0xFF8C8C8C),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(f.$2, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
                                Text(f.$3, style: const TextStyle(color: Color(0xFFA3A3A3), fontSize: 10.5)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
            ElevatedButton.icon(
              icon: const Icon(Icons.file_download_rounded, size: 15),
              label: const Text('리소스 내보내기'),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0C8CE9), foregroundColor: Colors.white),
              onPressed: () async {
                final res = await Studio3DService.exportResourceBundle(
                  project: _project,
                  format: selectedFormat,
                  outputDir: targetDir,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('✅ 3D 리소스 ${res.files.length}개 파일 내보내기 완료!\n${res.exportDir}'),
                    backgroundColor: const Color(0xFF10B981),
                    duration: const Duration(seconds: 6),
                    action: Platform.isWindows
                        ? SnackBarAction(
                            label: '폴더 열기',
                            textColor: Colors.white,
                            onPressed: () => Process.run('explorer', [res.exportDir.replaceAll('/', r'\')]),
                          )
                        : null,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _applyZBrushSculptAt(Offset localPos, Size viewportSize) {
    final obj = _selectedObject;
    if (obj == null || obj.meshType == Mesh3DType.light || obj.meshType == Mesh3DType.camera) return;

    // Normalize brush position relative to viewport center -> spherical (u, v) on object
    final nx = ((localPos.dx - viewportSize.width / 2) / (viewportSize.width * 0.32)).clamp(-1.0, 1.0);
    final ny = ((localPos.dy - viewportSize.height / 2) / (viewportSize.height * 0.36)).clamp(-1.0, 1.0);
    final targetRing = ((ny + 1.0) * 0.5) * Scene3DObject.sculptRings;
    final targetSector = ((nx + 1.0) * 0.5) * Scene3DObject.sculptSectors;
    final mirrorSector = Scene3DObject.sculptSectors - targetSector;

    setState(() {
      const rings = Scene3DObject.sculptRings;
      const sectors = Scene3DObject.sculptSectors;
      final radGrid = _sculptRadius * 6.5;

      for (int r = 0; r <= rings; r++) {
        for (int s = 0; s <= sectors; s++) {
          final idx = r * (sectors + 1) + s;
          final d1 = math.sqrt(math.pow(r - targetRing, 2) + math.pow(s - targetSector, 2));
          final d2 = _sculptSymmetryX
              ? math.sqrt(math.pow(r - targetRing, 2) + math.pow(s - mirrorSector, 2))
              : 999.0;
          final d = math.min(d1, d2);
          if (d < radGrid) {
            final falloff = math.cos((d / radGrid) * (math.pi / 2));
            if (_sculptBrush == 'clay') {
              obj.sculptOffsets[idx] = (obj.sculptOffsets[idx] + _sculptStrength * falloff).clamp(-0.55, 0.85);
            } else if (_sculptBrush == 'carve') {
              obj.sculptOffsets[idx] = (obj.sculptOffsets[idx] - _sculptStrength * falloff).clamp(-0.55, 0.85);
            } else {
              // Smooth towards 0 / neighbor average
              obj.sculptOffsets[idx] *= (1.0 - 0.35 * falloff);
            }
          }
        }
      }
    });
  }

  Widget _buildModeSwitchBar() {
    final modes = [
      ('object', Icons.open_with_rounded, '오브젝트 (Orbit)'),
      ('sculpt', Icons.brush_rounded, 'ZBrush 스컬프트'),
      ('paint', Icons.palette_outlined, 'UV 맵핑 페인트'),
    ];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xDD2C2C2C),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF454545)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: modes.map((m) {
          final active = _editMode == m.$1;
          return InkWell(
            borderRadius: BorderRadius.circular(7),
            onTap: () => setState(() => _editMode = m.$1),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: active
                    ? (m.$1 == 'sculpt'
                        ? const Color(0xFFF59E0B)
                        : (m.$1 == 'paint' ? const Color(0xFF9747FF) : const Color(0xFF0C8CE9)))
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(m.$2, size: 13.5, color: active ? Colors.white : const Color(0xFFB3B3B3)),
                  const SizedBox(width: 5),
                  Text(
                    m.$3,
                    style: TextStyle(
                      color: active ? Colors.white : const Color(0xFFD4D4D4),
                      fontSize: 11,
                      fontWeight: active ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildUvTexturePaintCanvas(Scene3DObject? obj) {
    if (obj == null) {
      return const Center(
        child: Text('좌측에서 오브젝트를 선택하면 UV 텍스처 맵에 직접 페인팅할 수 있습니다.', style: TextStyle(color: Color(0xFF999999))),
      );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${obj.name} — UV 텍스처 맵핑 캔버스 (스트로크 ${obj.paintStrokes.length}개)',
                style: const TextStyle(color: Color(0xFFE5E5E5), fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                icon: const Icon(Icons.save_alt_rounded, size: 13),
                label: const Text('UV 텍스처 PNG 저장', style: TextStyle(fontSize: 11)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9747FF),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                ),
                onPressed: () => _bakeUvPaintToPng(obj),
              ),
            ],
          ),
          const SizedBox(height: 12),
          RepaintBoundary(
            key: _uvCanvasCaptureKey,
            child: Container(
              width: 440,
              height: 440,
              decoration: BoxDecoration(
                color: Color(obj.material.albedoColor),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF9747FF), width: 2),
                boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 24)],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: GestureDetector(
                  onPanStart: (d) {
                    final u = (d.localPosition.dx / 440.0).clamp(0.0, 1.0);
                    final v = (d.localPosition.dy / 440.0).clamp(0.0, 1.0);
                    final st = PaintStroke3D(colorValue: _paintColor, strokeWidth: _paintWidth, points: [[u, v]]);
                    setState(() {
                      _activePaintStroke = st;
                      obj.paintStrokes.add(st);
                    });
                  },
                  onPanUpdate: (d) {
                    if (_activePaintStroke == null) return;
                    final u = (d.localPosition.dx / 440.0).clamp(0.0, 1.0);
                    final v = (d.localPosition.dy / 440.0).clamp(0.0, 1.0);
                    setState(() => _activePaintStroke!.points.add([u, v]));
                  },
                  onPanEnd: (_) => _activePaintStroke = null,
                  child: CustomPaint(
                    painter: _UvTexturePainter(strokes: obj.paintStrokes),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _runBlenderExport() async {
    setState(() => _isExporting = true);
    final msg = await Studio3DService.runBlenderHeadlessExport(_project, widget.workspaceRoot);
    if (!mounted) return;
    setState(() => _isExporting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: const Color(0xFF0C8CE9), duration: const Duration(seconds: 5)),
    );
  }

  void _showEngineCodePreview() {
    final code = switch (_project.targetEngine) {
      Engine3DType.unity => Studio3DService.generateUnityEditorSyncScript(_project),
      Engine3DType.unreal => Studio3DService.generateUnrealPythonScript(_project),
      Engine3DType.godot => Studio3DService.generateGodotTscn(_project),
      Engine3DType.threejs => Studio3DService.generateThreeJsHtml(_project),
      Engine3DType.blender => Studio3DService.generateBlenderPythonScript(_project, './exports'),
    };
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: Text('${_project.targetEngine.name.toUpperCase()} 연동 스크립트 / 씬 코드', style: const TextStyle(color: Colors.white, fontSize: 13.5)),
        content: SizedBox(
          width: 680,
          height: 440,
          child: SingleChildScrollView(
            child: SelectableText(
              code,
              style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 11, fontFamily: 'monospace'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('코드를 클립보드에 복사했습니다!')));
            },
            child: const Text('복사'),
          ),
          ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('닫기')),
        ],
      ),
    );
  }

  Future<void> _runAiGenerate(String prompt) async {
    if (prompt.trim().isEmpty || _isGeneratingAi) return;
    setState(() => _isGeneratingAi = true);
    final newObjs = await Studio3DService.generateOrModifySceneWithAi(
      prompt: prompt,
      currentObjects: _project.objects,
    );
    if (!mounted) return;
    setState(() {
      _project.objects = newObjs;
      _selectedObjectId = newObjs.isNotEmpty ? newObjs.first.id : null;
      _isGeneratingAi = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('✨ AI가 "${prompt.trim()}" 3D 씬(${newObjs.length}개 오브젝트)을 구성했습니다!'), backgroundColor: const Color(0xFF9747FF)),
    );
  }

  Future<void> _insertViewportToSlide() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    await Future.delayed(const Duration(milliseconds: 50));
    try {
      final boundary = _viewportCaptureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('뷰포트 캡처 실패');
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw Exception('PNG 인코딩 실패');

      final dir = Studio3DService.getProjectsRoot(widget.workspaceRoot);
      final filePath = '${dir.path}/render_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(filePath).writeAsBytes(bytes.buffer.asUint8List());

      if (widget.onInsertToCanvas != null) {
        widget.onInsertToCanvas!(DeckElement(
          id: 'render3d_${DateTime.now().millisecondsSinceEpoch}',
          type: ElementType.mockupPlaceholder,
          name: '3D 씬 (${_project.name})',
          x: 240,
          y: 140,
          width: 960,
          height: 620,
          boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF1A1A1E), borderRadius: 14),
          props: {'title': _project.name, 'imagePath': filePath, 'isCapturedScreen': true},
        ));
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('캡처 오류: $e')));
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sel = _selectedObject;
    return Dialog(
      backgroundColor: const Color(0xFF1E1E1E),
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFF3E3E3E)),
      ),
      child: SizedBox(
        width: 1340,
        height: 830,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Row(
                children: [
                  // Left Sidebar: AI 3D Generator + Scene Hierarchy
                  Container(
                    width: 265,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2C2C2C),
                      border: Border(right: BorderSide(color: Color(0xFF3E3E3E))),
                    ),
                    child: Column(
                      children: [
                        _buildAiPromptBox(),
                        const Divider(height: 1, color: Color(0xFF3E3E3E)),
                        Expanded(child: _buildHierarchyPanel()),
                      ],
                    ),
                  ),

                  // Center: Real Interactive 3D Viewport (Object / ZBrush Sculpt / UV Paint)
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: _editMode == 'paint'
                              ? Container(
                                  color: const Color(0xFF18181C),
                                  child: _buildUvTexturePaintCanvas(sel),
                                )
                              : LayoutBuilder(
                                  builder: (ctx, constraints) => Listener(
                                    onPointerSignal: (signal) {
                                      if (signal is PointerScrollEvent) {
                                        setState(() {
                                          final delta = signal.scrollDelta.dy > 0 ? -0.1 : 0.1;
                                          _zoom = (_zoom + delta).clamp(0.35, 3.0);
                                        });
                                      }
                                    },
                                    child: RepaintBoundary(
                                      key: _viewportCaptureKey,
                                      child: GestureDetector(
                                        onTapDown: _editMode == 'object'
                                            ? (d) => _pickObjectInViewport(d.localPosition, constraints.biggest)
                                            : null,
                                        onPanStart: _editMode == 'sculpt'
                                            ? (d) {
                                                _recordUndo();
                                                _applyZBrushSculptAt(d.localPosition, constraints.biggest);
                                              }
                                            : null,
                                        onPanUpdate: (d) {
                                          if (_editMode == 'sculpt') {
                                            _applyZBrushSculptAt(d.localPosition, constraints.biggest);
                                          } else if (HardwareKeyboard.instance.isShiftPressed) {
                                            setState(() => _panOffset += d.delta);
                                          } else {
                                            setState(() {
                                              _yaw += d.delta.dx * 0.01;
                                              _pitch = (_pitch + d.delta.dy * 0.01).clamp(-1.35, 1.35);
                                            });
                                          }
                                        },
                                        child: Container(
                                          color: const Color(0xFF18181C),
                                          child: CustomPaint(
                                            painter: _Viewport3DPainter(
                                              objects: _project.objects,
                                              selectedId: _selectedObjectId,
                                              yaw: _yaw,
                                              pitch: _pitch,
                                              zoom: _zoom,
                                              panOffset: _panOffset,
                                              wireframeMode: _wireframeMode,
                                              sculptMode: _editMode == 'sculpt',
                                            ),
                                            child: const SizedBox.expand(),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                        ),

                        // Top-left Mode Switcher (Object / ZBrush Sculpt / UV Paint)
                        Positioned(
                          top: 12,
                          left: 14,
                          child: _buildModeSwitchBar(),
                        ),

                        // Top-right Camera Presets, Wireframe & Zoom controls
                        Positioned(
                          right: 14,
                          top: 12,
                          child: Row(
                            children: [
                              _hudTextBtn('Front', () => setState(() { _yaw = 0.0; _pitch = 0.0; _panOffset = Offset.zero; })),
                              const SizedBox(width: 3),
                              _hudTextBtn('Top', () => setState(() { _yaw = 0.0; _pitch = 1.35; _panOffset = Offset.zero; })),
                              const SizedBox(width: 3),
                              _hudTextBtn('Side', () => setState(() { _yaw = -1.57; _pitch = 0.0; _panOffset = Offset.zero; })),
                              const SizedBox(width: 6),
                              _hudIconBtn(
                                _wireframeMode ? Icons.grid_on_rounded : Icons.grid_4x4_rounded,
                                () => setState(() => _wireframeMode = !_wireframeMode),
                                isActive: _wireframeMode,
                              ),
                              const SizedBox(width: 4),
                              _hudIconBtn(Icons.zoom_out, () => setState(() => _zoom = (_zoom - 0.15).clamp(0.35, 3.0))),
                              const SizedBox(width: 4),
                              _hudIconBtn(Icons.center_focus_strong, () => setState(() {
                                _yaw = -0.65;
                                _pitch = 0.42;
                                _zoom = 1.0;
                                _panOffset = Offset.zero;
                              })),
                              const SizedBox(width: 4),
                              _hudIconBtn(Icons.zoom_in, () => setState(() => _zoom = (_zoom + 0.15).clamp(0.35, 3.0))),
                            ],
                          ),
                        ),

                        // Bottom Floating 3D Add Primitive Dock
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 16,
                          child: Center(child: _buildBottomPrimitiveDock()),
                        ),
                      ],
                    ),
                  ),

                  // Right Sidebar: Transform & Free PBR Material Inspector
                  Container(
                    width: 285,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2C2C2C),
                      border: Border(left: BorderSide(color: Color(0xFF3E3E3E))),
                    ),
                    child: sel == null
                        ? const Center(
                            child: Text(
                              '오브젝트를 선택하면\n위치·크기·PBR 머티리얼을 편집합니다.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF8C8C8C), fontSize: 11.5, height: 1.5),
                            ),
                          )
                        : _buildObjectInspector(sel),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hudIconBtn(IconData icon, VoidCallback onTap, {bool isActive = false}) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF0C8CE9) : const Color(0xCC2C2C2C),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isActive ? const Color(0xFF38BDF8) : const Color(0xFF424242)),
        ),
        child: Icon(icon, size: 15, color: Colors.white),
      ),
    );
  }

  Widget _hudTextBtn(String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xCC2C2C2C),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF424242)),
        ),
        child: Text(label, style: const TextStyle(color: Color(0xFFE0E0E0), fontSize: 10.5, fontWeight: FontWeight.w500)),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: Color(0xFF2C2C2C),
        border: Border(bottom: BorderSide(color: Color(0xFF3E3E3E))),
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0C8CE9).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.view_in_ar_rounded, size: 15, color: Color(0xFF38BDF8)),
                        SizedBox(width: 6),
                        Text('3D Engine Studio', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Engine selector pills
                  ...Engine3DType.values.map((eng) {
                    final active = _project.targetEngine == eng;
                    return Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => setState(() => _project.targetEngine = eng),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: active ? const Color(0xFF0C8CE9) : const Color(0xFF383838),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            eng.name.toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(width: 10),
                  _headerAction(Icons.undo_rounded, '실행취소', _undoStack.isNotEmpty ? _undo : () {}),
                  const SizedBox(width: 4),
                  _headerAction(Icons.redo_rounded, '다시실행', _redoStack.isNotEmpty ? _redo : () {}),
                  const SizedBox(width: 6),
                  _headerAction(Icons.add_box_outlined, '신규', _createNewProjectDialog),
                  const SizedBox(width: 4),
                  _headerAction(Icons.folder_open_outlined, '열기', _openProjectPickerDialog),
                  const SizedBox(width: 4),
                  _headerAction(Icons.upload_file_outlined, '3D 모델 불러오기', _importExternalObjModel),
                  const SizedBox(width: 4),
                  _headerAction(Icons.save_outlined, '저장/동기화', _saveAndSyncProject),
                  const SizedBox(width: 4),
                  _headerAction(Icons.delete_outline, '삭제', _deleteCurrentProject),
                  const SizedBox(width: 6),
                  _headerAction(Icons.blender_outlined, 'Blender GLB/FBX', _runBlenderExport),
                  const SizedBox(width: 4),
                  _headerAction(Icons.file_download_outlined, '리소스 내보내기', _openResourceExportDialog),
                  const SizedBox(width: 4),
                  _headerAction(Icons.code_rounded, '엔진 코드', _showEngineCodePreview),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add_to_photos_rounded, size: 14),
                    label: const Text('슬라이드 삽입', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0C8CE9),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    ),
                    onPressed: _isExporting ? null : _insertViewportToSlide,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: Color(0xFFB3B3B3)),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _headerAction(IconData icon, String label, VoidCallback onTap) {
    return OutlinedButton.icon(
      icon: Icon(icon, size: 13.5, color: const Color(0xFFD4D4D4)),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFF444444)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      ),
      onPressed: onTap,
    );
  }

  Widget _buildAiPromptBox() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, size: 14, color: Color(0xFFC084FC)),
              SizedBox(width: 5),
              Text('AI 3D 씬 자동 생성', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _aiPromptCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 11.5),
                  decoration: InputDecoration(
                    hintText: '예: 사이버펑크 네온 도시...',
                    hintStyle: const TextStyle(color: Color(0xFF7A7A7A), fontSize: 11),
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFF383838),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
                  ),
                  onSubmitted: _runAiGenerate,
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => _runAiGenerate(_aiPromptCtrl.text),
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(color: const Color(0xFF9747FF), borderRadius: BorderRadius.circular(6)),
                  child: Icon(_isGeneratingAi ? Icons.hourglass_top : Icons.send_rounded, size: 14, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: ['사이버펑크 도시', '미니멀 방', '자연 숲'].map((preset) {
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  _aiPromptCtrl.text = preset;
                  _runAiGenerate(preset);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(10)),
                  child: Text(preset, style: const TextStyle(color: Color(0xFFD4D4D4), fontSize: 10)),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHierarchyPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('씬 계층 (${_project.objects.length})', style: const TextStyle(color: Color(0xFFE5E5E5), fontSize: 11, fontWeight: FontWeight.w600)),
              InkWell(
                onTap: () => _addPrimitive(Mesh3DType.cube),
                child: const Icon(Icons.add, size: 15, color: Color(0xFFB3B3B3)),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: _project.objects.length,
            itemBuilder: (_, i) {
              final o = _project.objects[i];
              final sel = o.id == _selectedObjectId;
              return InkWell(
                onTap: () => _selectObject(o),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: sel ? const Color(0xFF0C8CE9).withValues(alpha: 0.25) : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        o.meshType == Mesh3DType.light ? Icons.wb_sunny_outlined : Icons.view_in_ar_outlined,
                        size: 14,
                        color: sel ? const Color(0xFF38BDF8) : const Color(0xFF999999),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          o.name,
                          style: TextStyle(color: o.isVisible ? Colors.white : const Color(0xFF666666), fontSize: 11.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      InkWell(
                        onTap: () => setState(() => o.isVisible = !o.isVisible),
                        child: Icon(o.isVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 13, color: const Color(0xFF8C8C8C)),
                      ),
                      const SizedBox(width: 5),
                      InkWell(
                        onTap: () {
                          setState(() {
                            final copy = o.clone();
                            _project.objects.add(copy);
                            _selectObject(copy);
                          });
                        },
                        child: const Icon(Icons.copy_rounded, size: 13, color: Color(0xFF8C8C8C)),
                      ),
                      const SizedBox(width: 5),
                      InkWell(
                        onTap: () {
                          setState(() {
                            _project.objects.removeWhere((x) => x.id == o.id);
                            if (_selectedObjectId == o.id) _selectedObjectId = null;
                          });
                        },
                        child: const Icon(Icons.delete_outline, size: 13, color: Color(0xFFF87171)),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBottomPrimitiveDock() {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C2C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF424242)),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 6))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dockBtn(Icons.check_box_outline_blank, '큐브', () => _addPrimitive(Mesh3DType.cube)),
          _dockBtn(Icons.circle_outlined, '구체', () => _addPrimitive(Mesh3DType.sphere)),
          _dockBtn(Icons.battery_full_outlined, '원기둥', () => _addPrimitive(Mesh3DType.cylinder)),
          _dockBtn(Icons.change_history, '원뿔', () => _addPrimitive(Mesh3DType.cone)),
          _dockBtn(Icons.crop_landscape, '바닥', () => _addPrimitive(Mesh3DType.plane)),
          _dockBtn(Icons.wb_sunny_outlined, '조명', () => _addPrimitive(Mesh3DType.light)),
        ],
      ),
    );
  }

  Widget _dockBtn(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: const Color(0xFFE0E0E0)),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Color(0xFFE0E0E0), fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildObjectInspector(Scene3DObject obj) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text('Transform & PBR 속성', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),

        // ZBrush Sculpt Brush Controls
        if (_editMode == 'sculpt') ...[
          Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ZBrush 스컬프트 브러시', style: TextStyle(color: Color(0xFFFBBF24), fontSize: 11.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ('clay', '돋우기'),
                    ('carve', '파내기'),
                    ('smooth', '다듬기'),
                  ].map((b) {
                    final act = _sculptBrush == b.$1;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => setState(() => _sculptBrush = b.$1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: act ? const Color(0xFFF59E0B) : const Color(0xFF383838),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(b.$2, style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
                _sliderRow('크기', _sculptRadius, 0.1, 0.7, (v) => setState(() => _sculptRadius = v)),
                _sliderRow('강도', _sculptStrength, 0.03, 0.35, (v) => setState(() => _sculptStrength = v)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Checkbox(
                          value: _sculptSymmetryX,
                          visualDensity: VisualDensity.compact,
                          onChanged: (v) => setState(() => _sculptSymmetryX = v ?? true),
                        ),
                        const Text('X 대칭 조각', style: TextStyle(color: Colors.white, fontSize: 11)),
                      ],
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        for (int i = 0; i < obj.sculptOffsets.length; i++) {
                          obj.sculptOffsets[i] = 0.0;
                        }
                      }),
                      child: const Text('초기화', style: TextStyle(fontSize: 10.5, color: Color(0xFFF87171))),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        // UV Texture Paint Controls
        if (_editMode == 'paint') ...[
          Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF9747FF).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF9747FF).withValues(alpha: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('UV 텍스처 페인트 브러시', style: TextStyle(color: Color(0xFFC084FC), fontSize: 11.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _colorPalette.map((c) {
                    final act = _paintColor == c;
                    return GestureDetector(
                      onTap: () => setState(() => _paintColor = c),
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: act ? Border.all(color: Colors.white, width: 2.2) : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
                _sliderRow('굵기', _paintWidth, 2, 36, (v) => setState(() => _paintWidth = v)),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _bakePaintStrokesToNormalMap(obj),
                    icon: const Icon(Icons.auto_fix_high_rounded, size: 13),
                    label: const Text('페인트 → 노멀맵 변환', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFC4B5FD),
                      side: const BorderSide(color: Color(0xFF7C3AED)),
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _blendPaintOntoNormalMap(obj, flattenMode: false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF38BDF8),
                          side: const BorderSide(color: Color(0xFF0284C7)),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                        ),
                        child: const Text('RNM 덧그리기', style: TextStyle(fontSize: 10)),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _blendPaintOntoNormalMap(obj, flattenMode: true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFBBF24),
                          side: const BorderSide(color: Color(0xFFD97706)),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                        ),
                        child: const Text('평탄화 지우개', style: TextStyle(fontSize: 10)),
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => setState(() => obj.paintStrokes.clear()),
                    child: const Text('페인트 지우기', style: TextStyle(fontSize: 10.5, color: Color(0xFFF87171))),
                  ),
                ),
              ],
            ),
          ),
        ],
        TextField(
          controller: _objNameCtrl,
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: const Color(0xFF383838),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
          ),
          onChanged: (v) => setState(() => obj.name = v),
        ),
        if (obj.meshType != Mesh3DType.light && obj.meshType != Mesh3DType.camera) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF232936),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  obj.meshType == Mesh3DType.customObj
                      ? '3ds Max Edit Poly (정점 ${obj.customVertices.length} · 면 ${obj.customFaces.length})'
                      : '3ds Max Edit Poly / Modifier Stack',
                  style: const TextStyle(color: Color(0xFF7DD3FC), fontSize: 10.5, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    _modBtn('Extrude', () {
                      _recordUndo();
                      setState(() => Studio3DService.extrudeFace(obj, 0, 0.25));
                    }),
                    _modBtn('Bevel', () {
                      _recordUndo();
                      setState(() => Studio3DService.bevelMesh(obj));
                    }),
                    _modBtn('Twist 45°', () {
                      _recordUndo();
                      setState(() => Studio3DService.applyTwistModifier(obj, 45));
                    }),
                    _modBtn('Taper', () {
                      _recordUndo();
                      setState(() => Studio3DService.applyTaperModifier(obj, 0.35));
                    }),
                    _modBtn('Spherify', () {
                      _recordUndo();
                      setState(() => Studio3DService.applySpherifyModifier(obj, 0.45));
                    }),
                    _modBtn('세분화', () {
                      _recordUndo();
                      setState(() {
                        Studio3DService.convertPrimitiveToEditablePoly(obj);
                        Studio3DService.subdivideMesh(obj);
                      });
                    }),
                    _modBtn('노멀 반전', () {
                      _recordUndo();
                      setState(() {
                        Studio3DService.convertPrimitiveToEditablePoly(obj);
                        Studio3DService.flipNormals(obj);
                      });
                    }),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                '위치 (Position)',
                style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(4),
                  onTap: () => setState(() => _gridSnap = !_gridSnap),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: _gridSnap ? const Color(0xFF0C8CE9) : const Color(0xFF383838),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('스냅 0.25', style: TextStyle(color: Colors.white, fontSize: 9.5)),
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  borderRadius: BorderRadius.circular(4),
                  onTap: () => setState(() => _angleSnap = !_angleSnap),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: _angleSnap ? const Color(0xFF7C3AED) : const Color(0xFF383838),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('각도 15°', style: TextStyle(color: Colors.white, fontSize: 9.5)),
                  ),
                ),
              ],
            ),
          ],
        ),
        _sliderRow('X', obj.posX, -5, 5, (v) => setState(() => obj.posX = _gridSnap ? (v * 4).round() / 4.0 : v)),
        _sliderRow('Y', obj.posY, -3, 5, (v) => setState(() => obj.posY = _gridSnap ? (v * 4).round() / 4.0 : v)),
        _sliderRow('Z', obj.posZ, -5, 5, (v) => setState(() => obj.posZ = _gridSnap ? (v * 4).round() / 4.0 : v)),
        const SizedBox(height: 8),
        const Text('회전 (Rotation °)', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
        _sliderRow('RX', obj.rotX, -180, 180, (v) => setState(() => obj.rotX = _angleSnap ? (v / 15).round() * 15.0 : v)),
        _sliderRow('RY', obj.rotY, -180, 180, (v) => setState(() => obj.rotY = _angleSnap ? (v / 15).round() * 15.0 : v)),
        _sliderRow('RZ', obj.rotZ, -180, 180, (v) => setState(() => obj.rotZ = _angleSnap ? (v / 15).round() * 15.0 : v)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            _modBtn('Persp', () => setState(() { _yaw = -0.65; _pitch = 0.42; _panOffset = Offset.zero; })),
            _modBtn('Top', () => setState(() { _yaw = 0.0; _pitch = 1.48; _panOffset = Offset.zero; })),
            _modBtn('Front', () => setState(() { _yaw = 0.0; _pitch = 0.0; _panOffset = Offset.zero; })),
            _modBtn('Right', () => setState(() { _yaw = 1.57; _pitch = 0.0; _panOffset = Offset.zero; })),
          ],
        ),
        const SizedBox(height: 8),
        const Text('크기 (Scale)', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
        _sliderRow('W', obj.scaleX, 0.2, 8, (v) => setState(() => obj.scaleX = v)),
        _sliderRow('H', obj.scaleY, 0.1, 6, (v) => setState(() => obj.scaleY = v)),
        _sliderRow('D', obj.scaleZ, 0.2, 8, (v) => setState(() => obj.scaleZ = v)),

        const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1, color: Color(0xFF3E3E3E))),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('텍스처 이미지 맵핑', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
            InkWell(
              borderRadius: BorderRadius.circular(5),
              onTap: () => _pickExternalTexture(obj),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(5)),
                child: const Text('이미지 선택', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 10.5)),
              ),
            ),
          ],
        ),
        if (obj.material.albedoTexturePath != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '연결됨: ${obj.material.albedoTexturePath!.replaceAll(r"\", "/").split("/").last}',
              style: const TextStyle(color: Color(0xFF34D399), fontSize: 10),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        const SizedBox(height: 10),
        const Text('무료 PBR 머티리얼 프리셋', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: Studio3DService.freePbrPresets.map((preset) {
            return InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => setState(() => obj.material = preset.clone()),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF383838),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 9, height: 9, decoration: BoxDecoration(color: Color(preset.albedoColor), shape: BoxShape.circle)),
                    const SizedBox(width: 5),
                    Text(preset.name, style: const TextStyle(color: Colors.white, fontSize: 10)),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        const Text('Albedo 색상', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: _colorPalette.map((c) {
            final active = obj.material.albedoColor == c;
            return GestureDetector(
              onTap: () => setState(() => obj.material.albedoColor = c),
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: Color(c),
                  shape: BoxShape.circle,
                  border: active ? Border.all(color: Colors.white, width: 2) : null,
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        _sliderRow('금속성', obj.material.metallic, 0, 1, (v) => setState(() => obj.material.metallic = v)),
        _sliderRow('거칠기', obj.material.roughness, 0, 1, (v) => setState(() => obj.material.roughness = v)),
        _sliderRow('발광', obj.material.emissive, 0, 1, (v) => setState(() => obj.material.emissive = v)),

        const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1, color: Color(0xFF3E3E3E))),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                '노멀맵 (Normal Map)',
                style: TextStyle(color: Color(0xFFC4B5FD), fontSize: 11, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (obj.material.normalMapPath != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(5),
                      onTap: () {
                        _recordUndo();
                        setState(() => obj.material.normalMapPath = null);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(5)),
                        child: const Text('해제', style: TextStyle(color: Color(0xFFF87171), fontSize: 10)),
                      ),
                    ),
                  ),
                InkWell(
                  borderRadius: BorderRadius.circular(5),
                  onTap: () => _pickNormalMap(obj),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(5)),
                    child: const Text('노멀맵 선택', style: TextStyle(color: Color(0xFFA78BFA), fontSize: 10.5)),
                  ),
                ),
              ],
            ),
          ],
        ),
        if (obj.material.normalMapPath != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '노멀맵 연결됨: ${obj.material.normalMapPath!.replaceAll(r"\", "/").split("/").last}',
              style: const TextStyle(color: Color(0xFFA78BFA), fontSize: 10),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFF8080FF),
                  border: Border.all(color: const Color(0xFF6D28D9), width: 1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: obj.material.normalMapPath != null && File(obj.material.normalMapPath!).existsSync()
                    ? Image.file(File(obj.material.normalMapPath!), fit: BoxFit.cover)
                    : (obj.material.normalPattern != 'none'
                        ? Image.memory(
                            Studio3DService.generateProceduralNormalMapPng(
                              obj.material.normalPattern,
                              size: 48,
                              strength: obj.material.normalStrength,
                              flipY: obj.material.normalFlipY,
                            ),
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          )
                        : const Center(
                            child: Text('Flat\nNormal', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                          )),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: const [
                  ('none', '없음'),
                  ('brick', '벽돌'),
                  ('wood', '우드'),
                  ('noise', '노이즈'),
                  ('grid', '그리드'),
                  ('waves', '웨이브'),
                  ('carbon', '카본'),
                ].map((entry) {
                  final active = obj.material.normalPattern == entry.$1;
                  return InkWell(
                    borderRadius: BorderRadius.circular(5),
                    onTap: () {
                      _recordUndo();
                      setState(() {
                        obj.material.normalPattern = entry.$1;
                        obj.material.normalMapPath = null;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFF7C3AED) : const Color(0xFF383838),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(entry.$2, style: const TextStyle(color: Colors.white, fontSize: 10)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _sliderRow('강도', obj.material.normalStrength, 0, 3, (v) => setState(() => obj.material.normalStrength = v)),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('DirectX Y반전 (G-)', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 10.5)),
            Switch(
              value: obj.material.normalFlipY,
              activeThumbColor: const Color(0xFFA78BFA),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onChanged: (v) {
                _recordUndo();
                setState(() => obj.material.normalFlipY = v);
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _bakeNormalMapPng(obj),
            icon: const Icon(Icons.layers_rounded, size: 13),
            label: const Text('노멀맵 PNG 베이크 & 적용', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFC4B5FD),
              side: const BorderSide(color: Color(0xFF7C3AED)),
              padding: const EdgeInsets.symmetric(vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _convertImageToNormalMap(obj),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF38BDF8),
                  side: const BorderSide(color: Color(0xFF0284C7)),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                child: const Text('사진→노멀맵', style: TextStyle(fontSize: 10)),
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _openNormalMapPixelEditorDialog(obj),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFA78BFA),
                  side: const BorderSide(color: Color(0xFF7C3AED)),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                child: const Text('픽셀 정밀편집', style: TextStyle(fontSize: 10)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _bakePbrOrmSuite(obj),
            icon: const Icon(Icons.auto_awesome_mosaic_rounded, size: 13),
            label: const Text('PBR 4종 + ORM 베이크 (AO·R·M)', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF34D399),
              side: const BorderSide(color: Color(0xFF059669)),
              padding: const EdgeInsets.symmetric(vertical: 7),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _modBtn(String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(5),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF334155),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: const Color(0xFF475569)),
        ),
        child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _sliderRow(String label, double value, double min, double max, ValueChanged<double> onChanged) {
    return Row(
      children: [
        SizedBox(width: 34, child: Text(label, style: const TextStyle(color: Color(0xFF999999), fontSize: 10.5))),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              activeColor: const Color(0xFF0C8CE9),
              inactiveColor: const Color(0xFF424242),
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(width: 32, child: Text(value.toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontSize: 10))),
      ],
    );
  }
}

class _Vec3 {
  final double x, y, z;
  const _Vec3(this.x, this.y, this.z);
}

class _Face3D {
  final List<Offset> pts;
  final double depth;
  final Color color;
  final bool isSelected;
  _Face3D(this.pts, this.depth, this.color, this.isSelected);
}

/// Real-time 3D Perspective Projection Viewport with Z-sorting, Lambert shading, and 3D floor grid.
class _Viewport3DPainter extends CustomPainter {
  final List<Scene3DObject> objects;
  final String? selectedId;
  final double yaw;
  final double pitch;
  final double zoom;
  final Offset panOffset;
  final bool wireframeMode;
  final bool sculptMode;

  _Viewport3DPainter({
    required this.objects,
    required this.selectedId,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    this.panOffset = Offset.zero,
    this.wireframeMode = false,
    this.sculptMode = false,
  });

  _Vec3 _rotate(_Vec3 p) {
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final x1 = p.x * cy - p.z * sy;
    final z1 = p.x * sy + p.z * cy;
    final cp = math.cos(pitch), sp = math.sin(pitch);
    final y2 = p.y * cp - z1 * sp;
    final z2 = p.y * sp + z1 * cp;
    return _Vec3(x1, y2, z2);
  }

  _Vec3 _worldRot(double lx, double ly, double lz, Scene3DObject o) {
    final p = Studio3DService.transformLocalPoint(lx, ly, lz, o);
    return _rotate(_Vec3(p[0], p[1], p[2]));
  }

  Offset _project(_Vec3 r, Size size) {
    const dist = 12.0;
    final persp = (dist / (dist - r.z).clamp(1.5, 40.0)) * 68.0 * zoom;
    return Offset(size.width / 2 + panOffset.dx + r.x * persp, size.height / 2 + panOffset.dy - r.y * persp);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // 1. 3D Floor Grid
    final gridPaint = Paint()
      ..color = const Color(0xFF2B2B32)
      ..strokeWidth = 1;
    for (int i = -6; i <= 6; i++) {
      final a = _project(_rotate(_Vec3(i.toDouble(), -1.0, -6.0)), size);
      final b = _project(_rotate(_Vec3(i.toDouble(), -1.0, 6.0)), size);
      canvas.drawLine(a, b, gridPaint);
      final c = _project(_rotate(_Vec3(-6.0, -1.0, i.toDouble())), size);
      final d = _project(_rotate(_Vec3(6.0, -1.0, i.toDouble())), size);
      canvas.drawLine(c, d, gridPaint);
    }

    // 2. XYZ Axis Gizmo
    final origin = _project(_rotate(const _Vec3(0, -1, 0)), size);
    canvas.drawLine(origin, _project(_rotate(const _Vec3(2.5, -1, 0)), size), Paint()..color = const Color(0xFFEF4444)..strokeWidth = 1.6);
    canvas.drawLine(origin, _project(_rotate(const _Vec3(0, 1.5, 0)), size), Paint()..color = const Color(0xFF22C55E)..strokeWidth = 1.6);
    canvas.drawLine(origin, _project(_rotate(const _Vec3(0, -1, 2.5)), size), Paint()..color = const Color(0xFF3B82F6)..strokeWidth = 1.6);

    // 3. Collect all 3D mesh faces & sort back-to-front
    final faces = <_Face3D>[];
    final sphereDraws = <(double depth, Offset center, double radius, Color color, bool sel, bool isLight)>[];

    for (final o in objects.where((e) => e.isVisible)) {
      final isSel = o.id == selectedId;
      final baseColor = Color(o.material.albedoColor);

      if (o.meshType == Mesh3DType.customObj && o.customVertices.isNotEmpty) {
        final transformed = o.customVertices.map((v) => _worldRot(v[0], v[1], v[2], o)).toList();
        for (int fIdx = 0; fIdx < o.customFaces.length; fIdx++) {
          final f = o.customFaces[fIdx];
          if (f.length < 3) continue;
          double depth = 0;
          final pts = <Offset>[];
          bool valid = true;
          for (final vi in f) {
            if (vi < 0 || vi >= transformed.length) {
              valid = false;
              break;
            }
            depth += transformed[vi].z;
            pts.add(_project(transformed[vi], size));
          }
          if (!valid) continue;
          depth /= f.length;
          final shade = (0.58 + (fIdx % 5) * 0.08 + o.material.emissive * 0.25).clamp(0.3, 1.0);
          faces.add(_Face3D(pts, depth, _shadeColor(baseColor, shade), isSel));
        }
        continue;
      }

      if (o.hasSculpt || (sculptMode && isSel && o.meshType != Mesh3DType.light && o.meshType != Mesh3DType.camera)) {
        const rings = Scene3DObject.sculptRings;
        const sectors = Scene3DObject.sculptSectors;
        final hx = o.scaleX * 0.55;
        final hy = o.scaleY * 0.55;
        final hz = o.scaleZ * 0.55;
        final grid = <List<_Vec3>>[];
        int idx = 0;
        for (int r = 0; r <= rings; r++) {
          final phi = math.pi * r / rings;
          final row = <_Vec3>[];
          for (int s = 0; s <= sectors; s++) {
            final theta = 2 * math.pi * s / sectors;
            final disp = 1.0 + (idx < o.sculptOffsets.length ? o.sculptOffsets[idx] : 0.0);
            row.add(_rotate(_Vec3(
              o.posX + math.sin(phi) * math.cos(theta) * hx * disp,
              o.posY + math.cos(phi) * hy * disp,
              o.posZ + math.sin(phi) * math.sin(theta) * hz * disp,
            )));
            idx++;
          }
          grid.add(row);
        }
        for (int r = 0; r < rings; r++) {
          for (int s = 0; s < sectors; s++) {
            final v1 = grid[r][s];
            final v2 = grid[r + 1][s];
            final v3 = grid[r + 1][s + 1];
            final v4 = grid[r][s + 1];
            final depth = (v1.z + v2.z + v3.z + v4.z) / 4.0;
            final dispVal = o.sculptOffsets[r * (sectors + 1) + s];
            final shade = (0.65 + (rings - r) / rings * 0.25 + dispVal * 0.45).clamp(0.28, 1.0);
            faces.add(_Face3D(
              [_project(v1, size), _project(v2, size), _project(v3, size), _project(v4, size)],
              depth,
              _shadeColor(baseColor, shade),
              isSel,
            ));
          }
        }
        continue;
      }

      if (o.meshType == Mesh3DType.sphere || o.meshType == Mesh3DType.light) {
        final r = _rotate(_Vec3(o.posX, o.posY, o.posZ));
        final center = _project(r, size);
        final persp = (12.0 / (12.0 - r.z).clamp(1.5, 40.0)) * 38.0 * zoom;
        final rad = persp * ((o.scaleX + o.scaleY) / 2.0);
        sphereDraws.add((r.z, center, rad.clamp(8.0, 220.0), baseColor, isSel, o.meshType == Mesh3DType.light));
        continue;
      }

      if (o.meshType == Mesh3DType.cone) {
        final hx = o.scaleX * 0.55, hy = o.scaleY * 0.6, hz = o.scaleZ * 0.55;
        final apex = _rotate(_Vec3(o.posX, o.posY + hy, o.posZ));
        final baseVerts = List.generate(6, (k) {
          final ang = k * math.pi / 3;
          return _rotate(_Vec3(o.posX + math.cos(ang) * hx, o.posY - hy, o.posZ + math.sin(ang) * hz));
        });
        for (int k = 0; k < 6; k++) {
          final v1 = baseVerts[k];
          final v2 = baseVerts[(k + 1) % 6];
          final depth = (apex.z + v1.z + v2.z) / 3.0;
          final shade = (0.55 + (k % 3) * 0.14 + o.material.emissive * 0.3).clamp(0.25, 1.0);
          faces.add(_Face3D(
            [_project(apex, size), _project(v1, size), _project(v2, size)],
            depth,
            _shadeColor(baseColor, shade),
            isSel,
          ));
        }
        continue;
      }

      // Box / Plane / Cylinder with full 3-axis Euler Rotation
      const localBoxVerts = [
        [-0.5, -0.5, -0.5],
        [0.5, -0.5, -0.5],
        [0.5, 0.5, -0.5],
        [-0.5, 0.5, -0.5],
        [-0.5, -0.5, 0.5],
        [0.5, -0.5, 0.5],
        [0.5, 0.5, 0.5],
        [-0.5, 0.5, 0.5],
      ];
      final verts = localBoxVerts.map((v) => _worldRot(v[0], v[1], v[2], o)).toList();
      const quadIdx = [
        [0, 1, 2, 3], // back
        [4, 5, 6, 7], // front
        [0, 4, 7, 3], // left
        [1, 5, 6, 2], // right
        [3, 2, 6, 7], // top
        [0, 1, 5, 4], // bottom
      ];
      const faceShades = [0.65, 0.85, 0.72, 0.78, 1.0, 0.45];
      for (int f = 0; f < 6; f++) {
        final idx = quadIdx[f];
        final depth = (verts[idx[0]].z + verts[idx[1]].z + verts[idx[2]].z + verts[idx[3]].z) / 4.0;
        final shade = (faceShades[f] + o.material.emissive * 0.25).clamp(0.3, 1.0);
        faces.add(_Face3D(
          idx.map((vi) => _project(verts[vi], size)).toList(),
          depth,
          _shadeColor(baseColor, shade),
          isSel,
        ));
      }
    }

    faces.sort((a, b) => a.depth.compareTo(b.depth));
    for (final f in faces) {
      final path = Path()..moveTo(f.pts[0].dx, f.pts[0].dy);
      for (int i = 1; i < f.pts.length; i++) {
        path.lineTo(f.pts[i].dx, f.pts[i].dy);
      }
      path.close();
      if (!wireframeMode) {
        canvas.drawPath(path, Paint()..color = f.color);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = f.isSelected
              ? const Color(0xFF0C8CE9)
              : (wireframeMode ? const Color(0xFF38BDF8).withValues(alpha: 0.75) : Colors.black.withValues(alpha: 0.25))
          ..style = PaintingStyle.stroke
          ..strokeWidth = f.isSelected ? 1.8 : (wireframeMode ? 1.0 : 0.8),
      );
    }

    sphereDraws.sort((a, b) => a.$1.compareTo(b.$1));
    for (final s in sphereDraws) {
      final rect = Rect.fromCircle(center: s.$2, radius: s.$3);
      final grad = RadialGradient(
        center: const Alignment(-0.35, -0.35),
        colors: [Colors.white.withValues(alpha: 0.9), s.$4, _shadeColor(s.$4, 0.35)],
        stops: const [0.0, 0.45, 1.0],
      );
      canvas.drawCircle(s.$2, s.$3, Paint()..shader = grad.createShader(rect));
      if (s.$5) {
        canvas.drawCircle(
          s.$2,
          s.$3 + 2,
          Paint()
            ..color = const Color(0xFF0C8CE9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  Color _shadeColor(Color c, double factor) {
    return Color.fromARGB(
      255,
      ((c.r * 255) * factor).round().clamp(0, 255),
      ((c.g * 255) * factor).round().clamp(0, 255),
      ((c.b * 255) * factor).round().clamp(0, 255),
    );
  }

  @override
  bool shouldRepaint(covariant _Viewport3DPainter oldDelegate) => true;
}

class _UvTexturePainter extends CustomPainter {
  final List<PaintStroke3D> strokes;

  _UvTexturePainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle UV tile grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    for (int i = 1; i < 8; i++) {
      final p = size.width * i / 8;
      canvas.drawLine(Offset(p, 0), Offset(p, size.height), gridPaint);
      canvas.drawLine(Offset(0, p), Offset(size.width, p), gridPaint);
    }

    for (final st in strokes) {
      if (st.points.isEmpty) continue;
      final paint = Paint()
        ..color = Color(st.colorValue)
        ..strokeWidth = st.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (st.points.length == 1) {
        final pt = Offset(st.points.first[0] * size.width, st.points.first[1] * size.height);
        canvas.drawCircle(pt, st.strokeWidth / 2, Paint()..color = Color(st.colorValue));
      } else {
        final path = Path()..moveTo(st.points.first[0] * size.width, st.points.first[1] * size.height);
        for (int i = 1; i < st.points.length; i++) {
          path.lineTo(st.points[i][0] * size.width, st.points[i][1] * size.height);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _UvTexturePainter oldDelegate) => true;
}
