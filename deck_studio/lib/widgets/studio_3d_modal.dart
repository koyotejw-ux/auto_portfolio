import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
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
  late Scene3DProject _project;
  String? _selectedObjectId;

  // Interactive 3D Orbit Camera
  double _yaw = -0.65;
  double _pitch = 0.42;
  double _zoom = 1.0;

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

  void _selectObject(Scene3DObject? obj) {
    setState(() {
      _selectedObjectId = obj?.id;
      if (obj != null) _objNameCtrl.text = obj.name;
    });
  }

  void _addPrimitive(Mesh3DType type) {
    final idx = _project.objects.length + 1;
    final label = switch (type) {
      Mesh3DType.cube => '큐브 $idx',
      Mesh3DType.sphere => '구체 $idx',
      Mesh3DType.cylinder => '원기둥 $idx',
      Mesh3DType.cone => '원뿔 $idx',
      Mesh3DType.plane => '바닥 평면 $idx',
      Mesh3DType.light => '조명 $idx',
      Mesh3DType.camera => '카메라 $idx',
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
      ('unity', 'Unity 리소스 팩 (.obj + .mtl + .mat + C# Sync)', 'Assets/ 폴더에 드래그 앤 드롭으로 즉시 임포트'),
      ('blender', 'Blender 리소스 팩 (.obj + .mtl + .py 스크립트)', 'Blender에서 바로 임포트 및 .blend/.glb/.fbx 자동 빌드'),
      ('obj', '범용 3D 모델 (Wavefront .obj + .mtl)', 'Unity / Unreal / Blender / Godot 모두 호환'),
      ('unreal', 'Unreal Engine 5 리소스 팩 (.uproject + .obj + Python)', 'Unreal Content Browser 임포트 및 레벨 자동 배치'),
      ('godot', 'Godot 4 리소스 팩 (project.godot + main.tscn + .obj)', 'Godot 4에서 즉시 3D 씬으로 열기'),
      ('threejs', 'Web 3D 패키지 (Three.js index.html)', '설치 없이 브라우저에서 즉시 3D 미리보기'),
      ('all', '전체 엔진 일괄 내보내기 (All-in-One)', '위 모든 리소스 팩을 한 번에 생성'),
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
                          final picked = await FilePicker.getDirectoryPath(dialogTitle: '3D 리소스 내보내기 폴더 선택');
                          if (picked != null && picked.isNotEmpty) {
                            setLocal(() => targetDir = picked);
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
                if (!mounted) return;
                Navigator.pop(ctx);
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

                  // Center: Real Interactive 3D Viewport
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            key: _viewportCaptureKey,
                            child: GestureDetector(
                              onPanUpdate: (d) {
                                setState(() {
                                  _yaw += d.delta.dx * 0.01;
                                  _pitch = (_pitch + d.delta.dy * 0.01).clamp(-1.2, 1.35);
                                });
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
                                  ),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Top-left viewport HUD
                        Positioned(
                          left: 14,
                          top: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xCC2C2C2C),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF424242)),
                            ),
                            child: Text(
                              '${_project.name}  ·  ${_project.targetEngine.name.toUpperCase()}  ·  드래그하여 360° 회전',
                              style: const TextStyle(color: Color(0xFFD4D4D4), fontSize: 11),
                            ),
                          ),
                        ),

                        // Top-right Zoom controls
                        Positioned(
                          right: 14,
                          top: 12,
                          child: Row(
                            children: [
                              _hudIconBtn(Icons.zoom_out, () => setState(() => _zoom = (_zoom - 0.15).clamp(0.4, 2.4))),
                              const SizedBox(width: 4),
                              _hudIconBtn(Icons.center_focus_strong, () => setState(() {
                                _yaw = -0.65;
                                _pitch = 0.42;
                                _zoom = 1.0;
                              })),
                              const SizedBox(width: 4),
                              _hudIconBtn(Icons.zoom_in, () => setState(() => _zoom = (_zoom + 0.15).clamp(0.4, 2.4))),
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

  Widget _hudIconBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: const Color(0xCC2C2C2C),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF424242)),
        ),
        child: Icon(icon, size: 15, color: Colors.white),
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
                  _headerAction(Icons.add_box_outlined, '신규', _createNewProjectDialog),
                  const SizedBox(width: 4),
                  _headerAction(Icons.folder_open_outlined, '열기', _openProjectPickerDialog),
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
        const SizedBox(height: 12),
        const Text('위치 (Position)', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
        _sliderRow('X', obj.posX, -5, 5, (v) => setState(() => obj.posX = v)),
        _sliderRow('Y', obj.posY, -3, 5, (v) => setState(() => obj.posY = v)),
        _sliderRow('Z', obj.posZ, -5, 5, (v) => setState(() => obj.posZ = v)),
        const SizedBox(height: 8),
        const Text('크기 (Scale)', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
        _sliderRow('W', obj.scaleX, 0.2, 8, (v) => setState(() => obj.scaleX = v)),
        _sliderRow('H', obj.scaleY, 0.1, 6, (v) => setState(() => obj.scaleY = v)),
        _sliderRow('D', obj.scaleZ, 0.2, 8, (v) => setState(() => obj.scaleZ = v)),

        const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1, color: Color(0xFF3E3E3E))),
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
      ],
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

  _Viewport3DPainter({
    required this.objects,
    required this.selectedId,
    required this.yaw,
    required this.pitch,
    required this.zoom,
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

  Offset _project(_Vec3 r, Size size) {
    final dist = 12.0;
    final persp = (dist / (dist - r.z).clamp(1.5, 40.0)) * 68.0 * zoom;
    return Offset(size.width / 2 + r.x * persp, size.height / 2 - r.y * persp);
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

      // Box / Plane / Cylinder approximated as shaded 3D prism
      final hx = o.scaleX * 0.5;
      final hy = o.scaleY * 0.5;
      final hz = o.scaleZ * 0.5;
      final verts = [
        _rotate(_Vec3(o.posX - hx, o.posY - hy, o.posZ - hz)),
        _rotate(_Vec3(o.posX + hx, o.posY - hy, o.posZ - hz)),
        _rotate(_Vec3(o.posX + hx, o.posY + hy, o.posZ - hz)),
        _rotate(_Vec3(o.posX - hx, o.posY + hy, o.posZ - hz)),
        _rotate(_Vec3(o.posX - hx, o.posY - hy, o.posZ + hz)),
        _rotate(_Vec3(o.posX + hx, o.posY - hy, o.posZ + hz)),
        _rotate(_Vec3(o.posX + hx, o.posY + hy, o.posZ + hz)),
        _rotate(_Vec3(o.posX - hx, o.posY + hy, o.posZ + hz)),
      ];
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
      canvas.drawPath(path, Paint()..color = f.color);
      canvas.drawPath(
        path,
        Paint()
          ..color = f.isSelected ? const Color(0xFF0C8CE9) : Colors.black.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = f.isSelected ? 1.8 : 0.8,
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
