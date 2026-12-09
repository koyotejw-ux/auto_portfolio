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
import '../utils/map_3d_editor_service.dart';

enum _Map3DViewPreset { perspective, topXZ, sideYZ }

enum _DragAxisMode { horizontalXZ, verticalY }

/// Interactive 3D Map Editor Modal inside DeckStudio.
/// Opens, edits, previews in 3D, and saves `chapters.json` (e.g., cliff_edge_drive 3D tracks).
class Map3DEditorModal extends StatefulWidget {
  final String? workspaceRoot;
  final ValueChanged<DeckElement>? onInsertToCanvas;

  const Map3DEditorModal({
    super.key,
    this.workspaceRoot,
    this.onInsertToCanvas,
  });

  @override
  State<Map3DEditorModal> createState() => _Map3DEditorModalState();
}

class _Map3DEditorModalState extends State<Map3DEditorModal> {
  static const Color _bgDark = Color(0xFF1E1E1E);
  static const Color _panelBg = Color(0xFF262626);
  static const Color _cardBg = Color(0xFF2F2F2F);
  static const Color _border = Color(0xFF3E3E3E);
  static const Color _accent = Color(0xFF0C8CE9);
  static const Color _emerald = Color(0xFF10B981);

  final GlobalKey _viewportCaptureKey = GlobalKey();

  late Map3DDocument _doc;
  int _chapterIdx = 0;
  int _stageIdx = 0;
  int _selectedNodeIdx = 0;
  bool _hasUnsavedChanges = false;

  // Undo / Redo snapshots
  final List<String> _undoStack = [];
  final List<String> _redoStack = [];

  // 3D Viewport Camera
  _Map3DViewPreset _viewPreset = _Map3DViewPreset.perspective;
  _DragAxisMode _dragAxisMode = _DragAxisMode.horizontalXZ;
  double _yaw = -0.68;
  double _pitch = 0.52;
  double _zoom = 1.0;
  Offset _panOffset = Offset.zero;
  bool _showGrid = true;
  bool _showRoadRibbon = true;
  final bool _showDropLines = true;
  bool _showSlopeColors = true;

  // Viewport pointer interaction state
  int? _draggingNodeIdx;
  int? _selectedPropIdx;
  int? _draggingPropIdx;
  String _propBrushKind = 'pine_tree';
  bool _isPanning = false;
  bool _isOrbiting = false;
  Offset _lastPointerPos = Offset.zero;
  List<Offset> _projectedNodes = const [];
  List<Offset> _projectedMidpoints = const [];
  List<Offset> _projectedProps = const [];

  // Inspector text controllers
  final TextEditingController _nameKoCtrl = TextEditingController();
  final TextEditingController _nameEnCtrl = TextEditingController();

  Map3DChapter get _currentChapter =>
      _doc.chapters[_chapterIdx.clamp(0, _doc.chapters.length - 1)];

  Map3DStage get _currentStage => _currentChapter
      .stages[_stageIdx.clamp(0, _currentChapter.stages.length - 1)];

  Map3DWaypoint get _selectedNode => _currentStage
      .waypoints[_selectedNodeIdx.clamp(0, _currentStage.waypoints.length - 1)];

  @override
  void initState() {
    super.initState();
    final detected = Map3DEditorService.detectChaptersJsonPath(
      widget.workspaceRoot,
    );
    if (detected != null) {
      try {
        _doc = Map3DEditorService.loadFromFile(detected);
      } catch (_) {
        _doc = Map3DEditorService.createDefaultDocument();
      }
    } else {
      _doc = Map3DEditorService.createDefaultDocument();
    }
    _syncControllersFromStage();
  }

  @override
  void dispose() {
    _nameKoCtrl.dispose();
    _nameEnCtrl.dispose();
    super.dispose();
  }

  void _syncControllersFromStage() {
    if (_doc.chapters.isEmpty || _currentChapter.stages.isEmpty) return;
    _nameKoCtrl.text = _currentStage.nameKo;
    _nameEnCtrl.text = _currentStage.nameEn;
  }

  void _recordUndo() {
    _undoStack.add(jsonEncode(_doc.toJson()));
    if (_undoStack.length > 40) _undoStack.removeAt(0);
    _redoStack.clear();
    _hasUnsavedChanges = true;
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(jsonEncode(_doc.toJson()));
    final prev = jsonDecode(_undoStack.removeLast()) as Map<String, dynamic>;
    setState(() {
      final path = _doc.sourceFilePath;
      _doc = Map3DDocument.fromJson(prev, sourcePath: path);
      _clampSelection();
      _syncControllersFromStage();
      _hasUnsavedChanges = true;
    });
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(jsonEncode(_doc.toJson()));
    final next = jsonDecode(_redoStack.removeLast()) as Map<String, dynamic>;
    setState(() {
      final path = _doc.sourceFilePath;
      _doc = Map3DDocument.fromJson(next, sourcePath: path);
      _clampSelection();
      _syncControllersFromStage();
      _hasUnsavedChanges = true;
    });
  }

  void _clampSelection() {
    if (_doc.chapters.isEmpty) {
      _doc = Map3DEditorService.createDefaultDocument();
    }
    _chapterIdx = _chapterIdx.clamp(0, _doc.chapters.length - 1);
    if (_currentChapter.stages.isEmpty) {
      _currentChapter.stages.add(
        Map3DEditorService.createDefaultDocument().chapters.first.stages.first,
      );
    }
    _stageIdx = _stageIdx.clamp(0, _currentChapter.stages.length - 1);
    _selectedNodeIdx = _selectedNodeIdx.clamp(
      0,
      _currentStage.waypoints.length - 1,
    );
    if (_selectedPropIdx != null &&
        (_currentStage.props.isEmpty ||
            _selectedPropIdx! >= _currentStage.props.length)) {
      _selectedPropIdx = null;
    }
  }

  void _addPropNearSelectedNode(String kind) {
    _recordUndo();
    final anchor = _selectedNode;
    final sideOffset = (_currentStage.props.length.isEven ? 1.0 : -1.0) *
        (_currentStage.roadWidthMeters * 0.9 + 3.5);
    final prop = Map3DProp(
      id: 'prop_${DateTime.now().microsecondsSinceEpoch}',
      kind: kind,
      x: anchor.x + sideOffset,
      y: anchor.y,
      z: anchor.z,
      scale: 1.0,
      yawDeg: 0.0,
    );
    setState(() {
      _currentStage.props.add(prop);
      _selectedPropIdx = _currentStage.props.length - 1;
    });
  }

  void _deleteSelectedProp() {
    if (_selectedPropIdx == null ||
        _selectedPropIdx! < 0 ||
        _selectedPropIdx! >= _currentStage.props.length) {
      return;
    }
    _recordUndo();
    setState(() {
      _currentStage.props.removeAt(_selectedPropIdx!);
      _selectedPropIdx = null;
    });
  }

  Future<void> _openChaptersJsonFile() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: '3D 맵 파일(chapters.json) 열기',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (picked.isEmpty || picked.first.path == null) return;
    try {
      final loaded = Map3DEditorService.loadFromFile(picked.first.path!);
      if (loaded.chapters.isEmpty) {
        _showSnack('chapters 항목이 없는 JSON 파일입니다.', isError: true);
        return;
      }
      setState(() {
        _doc = loaded;
        _chapterIdx = 0;
        _stageIdx = 0;
        _selectedNodeIdx = 0;
        _undoStack.clear();
        _redoStack.clear();
        _hasUnsavedChanges = false;
        _resetCamera();
        _syncControllersFromStage();
      });
      _showSnack('3D 맵 불러오기 완료: ${picked.first.path}');
    } catch (e) {
      _showSnack('JSON 파싱 실패: $e', isError: true);
    }
  }

  Future<void> _saveCurrentFile({bool saveAs = false}) async {
    try {
      Map3DEditorService.syncStageMetrics(_currentStage);
      final String? existingPath = saveAs ? null : _doc.sourceFilePath;
      if (existingPath != null && existingPath.isNotEmpty) {
        Map3DEditorService.saveToFile(_doc, existingPath);
        setState(() => _hasUnsavedChanges = false);
        _showSnack('저장 완료: $existingPath');
        return;
      }

      final prettyJson = Map3DEditorService.encodePrettyJson(_doc);
      final savedUri = await FilePicker.saveFile(
        dialogTitle: '3D 맵 JSON 저장',
        fileName: 'chapters.json',
        bytes: Uint8List.fromList(utf8.encode(prettyJson)),
      );
      if (savedUri == null) return;
      final savedPath = savedUri.scheme == 'file'
          ? savedUri.toFilePath()
          : savedUri.toString();
      _doc.sourceFilePath = savedPath;
      setState(() => _hasUnsavedChanges = false);
      _showSnack('저장 완료: $savedPath');
    } catch (e) {
      _showSnack('저장 실패: $e', isError: true);
    }
  }

  void _applyViewPreset(_Map3DViewPreset preset) {
    setState(() {
      _viewPreset = preset;
      _panOffset = Offset.zero;
      switch (preset) {
        case _Map3DViewPreset.perspective:
          _yaw = -0.68;
          _pitch = 0.52;
          _zoom = 1.0;
          break;
        case _Map3DViewPreset.topXZ:
          _yaw = 0.0;
          _pitch = 1.54;
          _zoom = 1.05;
          _dragAxisMode = _DragAxisMode.horizontalXZ;
          break;
        case _Map3DViewPreset.sideYZ:
          _yaw = -math.pi * 0.5;
          _pitch = 0.04;
          _zoom = 1.05;
          _dragAxisMode = _DragAxisMode.verticalY;
          break;
      }
    });
  }

  void _resetCamera() {
    _viewPreset = _Map3DViewPreset.perspective;
    _yaw = -0.68;
    _pitch = 0.52;
    _zoom = 1.0;
    _panOffset = Offset.zero;
  }

  void _insertNodeAfter(int index) {
    _recordUndo();
    final wps = _currentStage.waypoints;
    Map3DWaypoint newWp;
    if (index < wps.length - 1) {
      newWp = Map3DEditorService.evalCatmullRom(wps, index, 0.5);
    } else {
      final last = wps.last;
      final prev = wps.length >= 2 ? wps[wps.length - 2] : Map3DWaypoint(0, 0, -50);
      final dx = last.x - prev.x;
      final dz = last.z - prev.z;
      final len = math.sqrt(dx * dx + dz * dz);
      final nx = len > 0.01 ? dx / len : 0.0;
      final nz = len > 0.01 ? dz / len : 1.0;
      newWp = Map3DWaypoint(last.x + nx * 60.0, last.y + 4.0, last.z + nz * 60.0);
    }
    setState(() {
      wps.insert(index + 1, newWp);
      _selectedNodeIdx = index + 1;
      Map3DEditorService.syncStageMetrics(_currentStage);
    });
  }

  void _deleteSelectedNode() {
    if (_currentStage.waypoints.length <= 2) {
      _showSnack('최소 2개 이상의 웨이포인트가 필요합니다.', isError: true);
      return;
    }
    _recordUndo();
    setState(() {
      _currentStage.waypoints.removeAt(_selectedNodeIdx);
      _selectedNodeIdx = _selectedNodeIdx.clamp(
        0,
        _currentStage.waypoints.length - 1,
      );
      Map3DEditorService.syncStageMetrics(_currentStage);
    });
  }

  void _duplicateCurrentStage() {
    _recordUndo();
    final nextNum = _currentChapter.stages.length + 1;
    final cloned = _currentStage.copy(
      newId: '${_currentChapter.id}_s$nextNum',
      newStageNumber: nextNum,
    );
    cloned.nameKo = '${cloned.nameKo} (복사)';
    cloned.nameEn = '${cloned.nameEn} (Copy)';
    setState(() {
      _currentChapter.stages.add(cloned);
      _stageIdx = _currentChapter.stages.length - 1;
      _selectedNodeIdx = 0;
      _syncControllersFromStage();
    });
  }

  void _deleteCurrentStage() {
    if (_currentChapter.stages.length <= 1) {
      _showSnack('챕터에는 최소 1개의 스테이지가 필요합니다.', isError: true);
      return;
    }
    _recordUndo();
    setState(() {
      _currentChapter.stages.removeAt(_stageIdx);
      _stageIdx = _stageIdx.clamp(0, _currentChapter.stages.length - 1);
      _selectedNodeIdx = 0;
      _syncControllersFromStage();
    });
  }

  Future<void> _insertSnapshotToCanvas() async {
    if (widget.onInsertToCanvas == null) return;
    try {
      final boundary =
          _viewportCaptureKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final pngBytes = byteData.buffer.asUint8List();
      final tempDir = Directory.systemTemp;
      final file = File(
        '${tempDir.path}${Platform.pathSeparator}map3d_${_currentStage.id}_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(pngBytes);

      final elem = DeckElement(
        id: 'map3d_${DateTime.now().millisecondsSinceEpoch}',
        name: '3D Map · ${_currentStage.nameKo}',
        type: ElementType.mockupPlaceholder,
        x: 160,
        y: 120,
        width: 820,
        height: 520,
        boxStyle: DeckBoxStyle(
          backgroundColor: const Color(0xFF0F172A),
          borderRadius: 14,
        ),
        props: {
          'title': '3D Map · ${_currentStage.nameKo}',
          'imagePath': file.path,
          'isCapturedScreen': true,
        },
      );
      widget.onInsertToCanvas!(elem);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      _showSnack('슬라이드 캡처 삽입 실패: $e', isError: true);
    }
  }

  void _copyUnityCSharpSnippet() {
    final code = Map3DEditorService.exportUnityWaypointsSnippet(_currentStage);
    Clipboard.setData(ClipboardData(text: code));
    _showSnack('Unity C# Waypoints 코드를 클립보드에 복사했습니다.');
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFDC2626) : _accent,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ---- 3D Viewport Pointer Handlers ----

  void _onPointerDown(PointerDownEvent e) {
    _lastPointerPos = e.localPosition;
    final isRightOrMiddle =
        (e.buttons & kSecondaryMouseButton) != 0 ||
        (e.buttons & kMiddleMouseButton) != 0;

    if (isRightOrMiddle) {
      _isPanning = true;
      return;
    }

    // 1. Hit-test waypoint nodes first
    int? hitNode;
    double bestDist = 18.0;
    for (int i = 0; i < _projectedNodes.length; i++) {
      final d = (_projectedNodes[i] - e.localPosition).distance;
      if (d < bestDist) {
        bestDist = d;
        hitNode = i;
      }
    }
    if (hitNode != null) {
      _recordUndo();
      setState(() {
        _selectedNodeIdx = hitNode!;
        _selectedPropIdx = null;
        _draggingNodeIdx = hitNode;
      });
      return;
    }

    // 1.5 Hit-test placed 3D props
    int? hitProp;
    double bestPropDist = 16.0;
    for (int i = 0; i < _projectedProps.length; i++) {
      final d = (_projectedProps[i] - e.localPosition).distance;
      if (d < bestPropDist) {
        bestPropDist = d;
        hitProp = i;
      }
    }
    if (hitProp != null) {
      _recordUndo();
      setState(() {
        _selectedPropIdx = hitProp;
        _draggingPropIdx = hitProp;
      });
      return;
    }

    // 2. Hit-test midpoint '+' insert buttons
    for (int i = 0; i < _projectedMidpoints.length; i++) {
      final d = (_projectedMidpoints[i] - e.localPosition).distance;
      if (d < 13.0) {
        _insertNodeAfter(i);
        return;
      }
    }

    // 3. Otherwise orbit 3D camera
    _isOrbiting = true;
  }

  void _onPointerMove(PointerMoveEvent e) {
    final delta = e.localPosition - _lastPointerPos;
    _lastPointerPos = e.localPosition;

    if (_isPanning) {
      setState(() {
        _panOffset += delta;
      });
      return;
    }

    if (_draggingNodeIdx != null) {
      final node = _currentStage.waypoints[_draggingNodeIdx!];
      final shiftHeld = HardwareKeyboard.instance.isShiftPressed;
      final verticalMode =
          _dragAxisMode == _DragAxisMode.verticalY ||
          _viewPreset == _Map3DViewPreset.sideYZ ||
          shiftHeld;

      final worldScale = _computeWorldUnitsPerPixel();
      setState(() {
        if (verticalMode) {
          node.y = ((node.y - delta.dy * worldScale) * 10).round() / 10.0;
          if (_viewPreset == _Map3DViewPreset.sideYZ) {
            node.z = ((node.z + delta.dx * worldScale) * 10).round() / 10.0;
          }
        } else {
          // Project screen drag onto XZ ground plane respecting camera yaw
          final cosY = math.cos(_yaw);
          final sinY = math.sin(_yaw);
          final dxWorld = (delta.dx * cosY - delta.dy * sinY) * worldScale;
          final dzWorld = (-delta.dx * sinY - delta.dy * cosY) * worldScale;
          node.x = ((node.x + dxWorld) * 10).round() / 10.0;
          node.z = ((node.z + dzWorld) * 10).round() / 10.0;
        }
        Map3DEditorService.syncStageMetrics(_currentStage);
      });
      return;
    }

    if (_draggingPropIdx != null &&
        _draggingPropIdx! < _currentStage.props.length) {
      final prop = _currentStage.props[_draggingPropIdx!];
      final shiftHeld = HardwareKeyboard.instance.isShiftPressed;
      final verticalMode =
          _dragAxisMode == _DragAxisMode.verticalY ||
          _viewPreset == _Map3DViewPreset.sideYZ ||
          shiftHeld;
      final worldScale = _computeWorldUnitsPerPixel();
      setState(() {
        if (verticalMode) {
          prop.y = ((prop.y - delta.dy * worldScale) * 10).round() / 10.0;
          if (_viewPreset == _Map3DViewPreset.sideYZ) {
            prop.z = ((prop.z + delta.dx * worldScale) * 10).round() / 10.0;
          }
        } else {
          final cosY = math.cos(_yaw);
          final sinY = math.sin(_yaw);
          final dxWorld = (delta.dx * cosY - delta.dy * sinY) * worldScale;
          final dzWorld = (-delta.dx * sinY - delta.dy * cosY) * worldScale;
          prop.x = ((prop.x + dxWorld) * 10).round() / 10.0;
          prop.z = ((prop.z + dzWorld) * 10).round() / 10.0;
        }
      });
      return;
    }

    if (_isOrbiting) {
      setState(() {
        _viewPreset = _Map3DViewPreset.perspective;
        _yaw += delta.dx * 0.0085;
        _pitch = (_pitch + delta.dy * 0.0085).clamp(-1.35, 1.54);
      });
    }
  }

  void _onPointerUp(PointerUpEvent e) {
    _draggingNodeIdx = null;
    _draggingPropIdx = null;
    _isPanning = false;
    _isOrbiting = false;
  }

  double _computeWorldUnitsPerPixel() {
    final totalLen = math.max(
      120.0,
      Map3DEditorService.computeTotalLength(_currentStage.waypoints),
    );
    return (totalLen / 460.0) / _zoom.clamp(0.25, 4.0);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final totalLen = Map3DEditorService.computeTotalLength(
      _currentStage.waypoints,
    );
    final maxSlope = Map3DEditorService.computeMaxSlopeDeg(
      _currentStage.waypoints,
    );

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: (size.width - 40).clamp(960.0, 1520.0),
        height: (size.height - 40).clamp(640.0, 960.0),
        decoration: BoxDecoration(
          color: _bgDark,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x99000000),
              blurRadius: 36,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          children: [
            _buildTopHeaderBar(),
            Expanded(
              child: Row(
                children: [
                  _buildLeftHierarchyPanel(),
                  const VerticalDivider(width: 1, color: _border),
                  Expanded(
                    child: Column(
                      children: [
                        _buildViewportToolbar(totalLen, maxSlope),
                        Expanded(child: _build3DViewport()),
                        const Divider(height: 1, color: _border),
                        _buildElevationProfileBar(),
                      ],
                    ),
                  ),
                  const VerticalDivider(width: 1, color: _border),
                  _buildRightInspectorPanel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeaderBar() {
    final fileName = _doc.sourceFilePath != null
        ? _doc.sourceFilePath!.split(Platform.pathSeparator).last
        : 'Unsaved Map (Sample)';

    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        color: _panelBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _emerald.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.terrain_rounded, color: _emerald, size: 18),
          ),
          const SizedBox(width: 10),
          const Text(
            '3D Map Editor',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: _border),
            ),
            child: Text(
              _hasUnsavedChanges ? '$fileName *' : fileName,
              style: TextStyle(
                color: _hasUnsavedChanges
                    ? const Color(0xFFFBBF24)
                    : const Color(0xFF94A3B8),
                fontSize: 11,
              ),
            ),
          ),
          const Spacer(),
          _headerBtn(
            icon: Icons.folder_open_rounded,
            label: 'chapters.json 열기',
            onPressed: _openChaptersJsonFile,
          ),
          const SizedBox(width: 6),
          _headerBtn(
            icon: Icons.save_rounded,
            label: '저장',
            accent: _emerald,
            onPressed: () => _saveCurrentFile(saveAs: false),
          ),
          const SizedBox(width: 6),
          _headerBtn(
            icon: Icons.save_as_rounded,
            label: '다른 이름으로 저장',
            onPressed: () => _saveCurrentFile(saveAs: true),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: '실행 취소 (Undo)',
            onPressed: _undoStack.isEmpty ? null : _undo,
            icon: const Icon(Icons.undo_rounded, size: 18),
            color: Colors.white70,
          ),
          IconButton(
            tooltip: '다시 실행 (Redo)',
            onPressed: _redoStack.isEmpty ? null : _redo,
            icon: const Icon(Icons.redo_rounded, size: 18),
            color: Colors.white70,
          ),
          if (widget.onInsertToCanvas != null) ...[
            const SizedBox(width: 6),
            _headerBtn(
              icon: Icons.add_photo_alternate_rounded,
              label: '슬라이드에 삽입',
              accent: _accent,
              onPressed: _insertSnapshotToCanvas,
            ),
          ],
          const SizedBox(width: 8),
          IconButton(
            tooltip: '닫기',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 19),
          ),
        ],
      ),
    );
  }

  Widget _headerBtn({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color? accent,
  }) {
    final bg = accent ?? _cardBg;
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: accent != null ? bg.withValues(alpha: 0.22) : bg,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: accent ?? _border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: accent ?? Colors.white70),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: accent ?? Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeftHierarchyPanel() {
    return Container(
      width: 248,
      color: _panelBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Chapter selector
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CHAPTERS',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  initialValue: _chapterIdx.clamp(0, _doc.chapters.length - 1),
                  dropdownColor: _cardBg,
                  isExpanded: true,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: _cardBg,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(7),
                      borderSide: const BorderSide(color: _border),
                    ),
                  ),
                  items: List.generate(_doc.chapters.length, (i) {
                    final ch = _doc.chapters[i];
                    return DropdownMenuItem(
                      value: i,
                      child: Text(
                        ch.titleKo,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _chapterIdx = v;
                      _stageIdx = 0;
                      _selectedNodeIdx = 0;
                      _resetCamera();
                      _syncControllersFromStage();
                    });
                  },
                ),
              ],
            ),
          ),

          // Stages list
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
            child: Row(
              children: [
                const Text(
                  'STAGES',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: '현재 스테이지 복제',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  onPressed: _duplicateCurrentStage,
                  icon: const Icon(Icons.copy_rounded, size: 14, color: Colors.white70),
                ),
                IconButton(
                  tooltip: '스테이지 삭제',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  onPressed: _deleteCurrentStage,
                  icon: const Icon(Icons.delete_outline_rounded, size: 15, color: Colors.white60),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 175,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: _currentChapter.stages.length,
              itemBuilder: (ctx, i) {
                final st = _currentChapter.stages[i];
                final sel = i == _stageIdx;
                return InkWell(
                  onTap: () {
                    setState(() {
                      _stageIdx = i;
                      _selectedNodeIdx = 0;
                      _resetCamera();
                      _syncControllersFromStage();
                    });
                  },
                  borderRadius: BorderRadius.circular(7),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: sel
                          ? _accent.withValues(alpha: 0.22)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: sel ? _accent : Colors.transparent,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          st.nameKo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: sel ? Colors.white : Colors.white70,
                            fontSize: 11.5,
                            fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${st.waypoints.length} pts · ${st.roadWidthMeters.toStringAsFixed(1)}m · Lv.${st.difficulty}',
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1, color: _border),

          // Waypoints list
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
            child: Row(
              children: [
                Text(
                  'WAYPOINTS (${_currentStage.waypoints.length})',
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: '선택 노드 뒤에 삽입',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  onPressed: () => _insertNodeAfter(_selectedNodeIdx),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 15, color: _emerald),
                ),
                IconButton(
                  tooltip: '선택 노드 삭제',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  onPressed: _deleteSelectedNode,
                  icon: const Icon(Icons.remove_circle_outline_rounded, size: 15, color: Color(0xFFF87171)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              itemCount: _currentStage.waypoints.length,
              itemBuilder: (ctx, i) {
                final w = _currentStage.waypoints[i];
                final sel = i == _selectedNodeIdx;
                final isFirst = i == 0;
                final isLast = i == _currentStage.waypoints.length - 1;
                final tag = isFirst
                    ? 'START'
                    : (isLast ? 'FINISH' : '#$i');
                final dotColor = isFirst
                    ? _emerald
                    : (isLast ? const Color(0xFFF43F5E) : const Color(0xFF38BDF8));

                return InkWell(
                  onTap: () => setState(() => _selectedNodeIdx = i),
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 3),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: sel
                          ? const Color(0xFFF59E0B).withValues(alpha: 0.2)
                          : _cardBg.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: sel
                            ? const Color(0xFFF59E0B)
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: sel ? const Color(0xFFFBBF24) : dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        SizedBox(
                          width: 44,
                          child: Text(
                            tag,
                            style: TextStyle(
                              color: sel ? Colors.white : Colors.white70,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            '(${w.x.toStringAsFixed(0)}, ${w.y.toStringAsFixed(0)}, ${w.z.toStringAsFixed(0)})',
                            style: const TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 10.5,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewportToolbar(double totalLen, double maxSlope) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      color: const Color(0xFF232323),
      child: Row(
        children: [
          _presetChip('3D', _Map3DViewPreset.perspective),
          const SizedBox(width: 4),
          _presetChip('Top (XZ)', _Map3DViewPreset.topXZ),
          const SizedBox(width: 4),
          _presetChip('Side (YZ)', _Map3DViewPreset.sideYZ),
          const SizedBox(width: 10),
          Container(width: 1, height: 18, color: _border),
          const SizedBox(width: 10),
          // Drag axis mode toggle
          InkWell(
            onTap: () {
              setState(() {
                _dragAxisMode = _dragAxisMode == _DragAxisMode.horizontalXZ
                    ? _DragAxisMode.verticalY
                    : _DragAxisMode.horizontalXZ;
              });
            },
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _dragAxisMode == _DragAxisMode.verticalY
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.22)
                    : _accent.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: _dragAxisMode == _DragAxisMode.verticalY
                      ? const Color(0xFFF59E0B)
                      : _accent,
                ),
              ),
              child: Text(
                _dragAxisMode == _DragAxisMode.verticalY
                    ? '드래그 축: 높이 (Y)'
                    : '드래그 축: 평면 (XZ) · Shift=Y',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const Spacer(),
          _miniToggle('그리드', _showGrid, (v) => setState(() => _showGrid = v)),
          const SizedBox(width: 4),
          _miniToggle(
            '도로 폭',
            _showRoadRibbon,
            (v) => setState(() => _showRoadRibbon = v),
          ),
          const SizedBox(width: 4),
          _miniToggle(
            '경사색',
            _showSlopeColors,
            (v) => setState(() => _showSlopeColors = v),
          ),
          const SizedBox(width: 10),
          Text(
            '총 ${totalLen.toStringAsFixed(0)}m · 최대 ${maxSlope.toStringAsFixed(1)}°',
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _presetChip(String label, _Map3DViewPreset preset) {
    final active = _viewPreset == preset;
    return InkWell(
      onTap: () => _applyViewPreset(preset),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? _accent : _cardBg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _miniToggle(String label, bool value, ValueChanged<bool> onChanged) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: value ? Colors.white.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: value ? Colors.white30 : _border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: value ? Colors.white : Colors.white54,
            fontSize: 10.5,
          ),
        ),
      ),
    );
  }

  Widget _build3DViewport() {
    return RepaintBoundary(
      key: _viewportCaptureKey,
      child: Listener(
        onPointerSignal: (signal) {
          if (signal is PointerScrollEvent) {
            setState(() {
              final factor = signal.scrollDelta.dy > 0 ? 0.9 : 1.11;
              _zoom = (_zoom * factor).clamp(0.3, 4.0);
            });
          }
        },
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        child: Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                ),
              ),
              child: CustomPaint(
                size: Size.infinite,
                painter: _CliffMap3DPainter(
                  stage: _currentStage,
                  selectedNodeIdx: _selectedNodeIdx,
                  selectedPropIdx: _selectedPropIdx,
                  yaw: _yaw,
                  pitch: _pitch,
                  zoom: _zoom,
                  panOffset: _panOffset,
                  showGrid: _showGrid,
                  showRoadRibbon: _showRoadRibbon,
                  showDropLines: _showDropLines,
                  showSlopeColors: _showSlopeColors,
                  onProjected: (nodes, mids, props) {
                    _projectedNodes = nodes;
                    _projectedMidpoints = mids;
                    _projectedProps = props;
                  },
                ),
              ),
            ),
            // Viewport hint overlay
            Positioned(
              left: 12,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.52),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: Colors.white12),
                ),
                child: const Text(
                  '빈 공간 드래그: 3D 회전 · 우클릭 드래그: 팬 · 휠: 줌 · 노드 드래그: 3D 이동 (+Shift: 높이 Y) · 초록 +: 노드 삽입',
                  style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 10.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildElevationProfileBar() {
    return Container(
      height: 82,
      color: const Color(0xFF1A202C),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'ELEVATION PROFILE (고도 프로파일)',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              Text(
                '선택 노드 #$_selectedNodeIdx 고도: ${_selectedNode.y.toStringAsFixed(1)}m',
                style: const TextStyle(
                  color: Color(0xFFFBBF24),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: _ElevationProfilePainter(
                waypoints: _currentStage.waypoints,
                selectedIdx: _selectedNodeIdx,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRightInspectorPanel() {
    final node = _selectedNode;
    final hasNext = _selectedNodeIdx < _currentStage.waypoints.length - 1;
    final segLen = hasNext
        ? node.distanceTo(_currentStage.waypoints[_selectedNodeIdx + 1])
        : 0.0;
    final segSlope = hasNext
        ? Map3DEditorService.computeSegmentSlopeDeg(
            node,
            _currentStage.waypoints[_selectedNodeIdx + 1],
          )
        : 0.0;

    return Container(
      width: 288,
      color: _panelBg,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // Selected Waypoint Card
          _sectionCard(
            title: '선택 웨이포인트 (#$_selectedNodeIdx)',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _axisSlider(
                  label: 'X (좌/우)',
                  value: node.x,
                  min: -120,
                  max: 120,
                  color: const Color(0xFFF87171),
                  onChanged: (v) {
                    setState(() {
                      node.x = (v * 10).round() / 10.0;
                      Map3DEditorService.syncStageMetrics(_currentStage);
                      _hasUnsavedChanges = true;
                    });
                  },
                ),
                _axisSlider(
                  label: 'Y (고도)',
                  value: node.y,
                  min: -40,
                  max: 180,
                  color: const Color(0xFF4ADE80),
                  onChanged: (v) {
                    setState(() {
                      node.y = (v * 10).round() / 10.0;
                      Map3DEditorService.syncStageMetrics(_currentStage);
                      _hasUnsavedChanges = true;
                    });
                  },
                ),
                _axisSlider(
                  label: 'Z (전진)',
                  value: node.z,
                  min: -60,
                  max: 800,
                  color: const Color(0xFF60A5FA),
                  onChanged: (v) {
                    setState(() {
                      node.z = (v * 10).round() / 10.0;
                      Map3DEditorService.syncStageMetrics(_currentStage);
                      _hasUnsavedChanges = true;
                    });
                  },
                ),
                if (hasNext)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    child: Text(
                      '다음 구간 길이: ${segLen.toStringAsFixed(1)}m · 경사: ${segSlope >= 0 ? '+' : ''}${segSlope.toStringAsFixed(1)}°',
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 11,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: _actionSmallBtn(
                        '뒤에 노드 삽입',
                        Icons.add_rounded,
                        () => _insertNodeAfter(_selectedNodeIdx),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _actionSmallBtn(
                        '고도 스무딩',
                        Icons.auto_fix_high_rounded,
                        () {
                          _recordUndo();
                          setState(() {
                            Map3DEditorService.smoothHeights(
                              _currentStage.waypoints,
                            );
                            Map3DEditorService.syncStageMetrics(_currentStage);
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Stage Properties Card
          _sectionCard(
            title: '스테이지 속성 (${_currentStage.id})',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _textField('이름 (한글)', _nameKoCtrl, (v) {
                  _currentStage.nameKo = v;
                  _hasUnsavedChanges = true;
                  setState(() {});
                }),
                const SizedBox(height: 6),
                _textField('Name (EN)', _nameEnCtrl, (v) {
                  _currentStage.nameEn = v;
                  _hasUnsavedChanges = true;
                }),
                const SizedBox(height: 8),
                _axisSlider(
                  label: '도로 폭 (m)',
                  value: _currentStage.roadWidthMeters,
                  min: 1.8,
                  max: 7.0,
                  color: const Color(0xFF38BDF8),
                  onChanged: (v) {
                    setState(() {
                      _currentStage.roadWidthMeters = (v * 20).round() / 20.0;
                      _hasUnsavedChanges = true;
                    });
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: _intStepper(
                        '난이도',
                        _currentStage.difficulty,
                        1,
                        10,
                        (v) => setState(() {
                          _currentStage.difficulty = v;
                          _hasUnsavedChanges = true;
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _intStepper(
                        '체크포인트',
                        _currentStage.checkpoints,
                        0,
                        10,
                        (v) => setState(() {
                          _currentStage.checkpoints = v;
                          _hasUnsavedChanges = true;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _intStepper(
                  '클리어 보상 코인',
                  _currentStage.rewardCoins,
                  50,
                  5000,
                  (v) => setState(() {
                    _currentStage.rewardCoins = v;
                    _hasUnsavedChanges = true;
                  }),
                  step: 50,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Environment & Terrain Props Density Card
          _sectionCard(
            title: '지형지물 밀도 (나무 · 바위 · 구름 · 산)',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _axisSlider(
                  label: '나무 밀도 (${(_currentStage.environment.treeDensity * 100).round()}%)',
                  value: _currentStage.environment.treeDensity,
                  min: 0.0,
                  max: 2.0,
                  color: const Color(0xFF22C55E),
                  onChanged: (v) {
                    setState(() {
                      _currentStage.environment.treeDensity =
                          (v * 20).round() / 20.0;
                      _hasUnsavedChanges = true;
                    });
                  },
                ),
                _axisSlider(
                  label: '바위/절벽 밀도 (${(_currentStage.environment.rockDensity * 100).round()}%)',
                  value: _currentStage.environment.rockDensity,
                  min: 0.0,
                  max: 2.0,
                  color: const Color(0xFF94A3B8),
                  onChanged: (v) {
                    setState(() {
                      _currentStage.environment.rockDensity =
                          (v * 20).round() / 20.0;
                      _hasUnsavedChanges = true;
                    });
                  },
                ),
                _axisSlider(
                  label: '구름 밀도 (${(_currentStage.environment.cloudDensity * 100).round()}%)',
                  value: _currentStage.environment.cloudDensity,
                  min: 0.0,
                  max: 2.0,
                  color: const Color(0xFFE2E8F0),
                  onChanged: (v) {
                    setState(() {
                      _currentStage.environment.cloudDensity =
                          (v * 20).round() / 20.0;
                      _hasUnsavedChanges = true;
                    });
                  },
                ),
                _axisSlider(
                  label: '안개 강도 (${(_currentStage.environment.fogDensity * 100).round()}%)',
                  value: _currentStage.environment.fogDensity,
                  min: 0.0,
                  max: 2.0,
                  color: const Color(0xFF38BDF8),
                  onChanged: (v) {
                    setState(() {
                      _currentStage.environment.fogDensity =
                          (v * 20).round() / 20.0;
                      _hasUnsavedChanges = true;
                    });
                  },
                ),
                _axisSlider(
                  label: '산 높이 배율 (${(_currentStage.environment.mountainHeightScale * 100).round()}%)',
                  value: _currentStage.environment.mountainHeightScale,
                  min: 0.3,
                  max: 2.0,
                  color: const Color(0xFFA78BFA),
                  onChanged: (v) {
                    setState(() {
                      _currentStage.environment.mountainHeightScale =
                          (v * 20).round() / 20.0;
                      _hasUnsavedChanges = true;
                    });
                  },
                ),
                SwitchListTile.adaptive(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    '도로 경고 표지판 표시',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                  value: _currentStage.environment.showWarningPosts,
                  activeThumbColor: _emerald,
                  onChanged: (v) {
                    setState(() {
                      _currentStage.environment.showWarningPosts = v;
                      _hasUnsavedChanges = true;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Individual 3D Props Placement Card
          _sectionCard(
            title: '개별 지형지물 배치 (${_currentStage.props.length}개)',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: Map3DEditorService.knownPropKinds.map((k) {
                    final active = _propBrushKind == k;
                    return InkWell(
                      onTap: () => setState(() => _propBrushKind = k),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? _emerald.withValues(alpha: 0.25)
                              : _bgDark,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: active ? _emerald : _border,
                          ),
                        ),
                        child: Text(
                          Map3DEditorService.propLabelKo(k),
                          style: TextStyle(
                            color: active ? Colors.white : Colors.white60,
                            fontSize: 10,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w400,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
                _actionSmallBtn(
                  '선택 노드 옆에 [${Map3DEditorService.propLabelKo(_propBrushKind)}] 배치',
                  Icons.add_location_alt_rounded,
                  () => _addPropNearSelectedNode(_propBrushKind),
                ),
                if (_selectedPropIdx != null &&
                    _selectedPropIdx! < _currentStage.props.length) ...[
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: _border),
                  const SizedBox(height: 6),
                  Text(
                    '선택 오브젝트: ${Map3DEditorService.propLabelKo(_currentStage.props[_selectedPropIdx!].kind)}',
                    style: const TextStyle(
                      color: Color(0xFFFBBF24),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  _axisSlider(
                    label: '크기 (Scale)',
                    value: _currentStage.props[_selectedPropIdx!].scale,
                    min: 0.3,
                    max: 3.5,
                    color: const Color(0xFF34D399),
                    onChanged: (v) {
                      setState(() {
                        _currentStage.props[_selectedPropIdx!].scale =
                            (v * 20).round() / 20.0;
                        _hasUnsavedChanges = true;
                      });
                    },
                  ),
                  _axisSlider(
                    label: '회전 (Yaw °)',
                    value: _currentStage.props[_selectedPropIdx!].yawDeg,
                    min: -180,
                    max: 180,
                    color: const Color(0xFF60A5FA),
                    onChanged: (v) {
                      setState(() {
                        _currentStage.props[_selectedPropIdx!].yawDeg =
                            v.roundToDouble();
                        _hasUnsavedChanges = true;
                      });
                    },
                  ),
                  _actionSmallBtn(
                    '선택 오브젝트 삭제',
                    Icons.delete_outline_rounded,
                    _deleteSelectedProp,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Hazards Card
          _sectionCard(
            title: '위험 요소 / 기믹 (Hazards)',
            child: Wrap(
              spacing: 5,
              runSpacing: 5,
              children: Map3DEditorService.knownHazards.map((hz) {
                final active = _currentStage.hazards.contains(hz);
                return InkWell(
                  onTap: () {
                    _recordUndo();
                    setState(() {
                      if (active) {
                        _currentStage.hazards.remove(hz);
                      } else {
                        _currentStage.hazards.add(hz);
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? const Color(0xFFF43F5E).withValues(alpha: 0.22)
                          : _bgDark,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: active ? const Color(0xFFF43F5E) : _border,
                      ),
                    ),
                    child: Text(
                      Map3DEditorService.hazardLabelKo(hz),
                      style: TextStyle(
                        color: active ? Colors.white : Colors.white60,
                        fontSize: 10.5,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // Export utilities
          _sectionCard(
            title: 'Unity / 코드 내보내기',
            child: _actionSmallBtn(
              'Unity C# Waypoints 복사',
              Icons.code_rounded,
              _copyUnityCSharpSnippet,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _axisSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required Color color,
    required ValueChanged<double> onChanged,
  }) {
    final clamped = value.clamp(min, max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              value.toStringAsFixed(1),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 11),
            activeTrackColor: color,
            thumbColor: color,
            inactiveTrackColor: Colors.white12,
          ),
          child: Slider(
            value: clamped,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _textField(
    String label,
    TextEditingController ctrl,
    ValueChanged<String> onChanged,
  ) {
    return TextField(
      controller: ctrl,
      onChanged: onChanged,
      style: const TextStyle(color: Colors.white, fontSize: 11.5),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5),
        isDense: true,
        filled: true,
        fillColor: _bgDark,
        contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: _border),
        ),
      ),
    );
  }

  Widget _intStepper(
    String label,
    int value,
    int min,
    int max,
    ValueChanged<int> onChanged, {
    int step = 1,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: _bgDark,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9.5),
                ),
                Text(
                  '$value',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: value - step >= min ? () => onChanged(value - step) : null,
            child: const Icon(Icons.remove, size: 16, color: Colors.white70),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: value + step <= max ? () => onChanged(value + step) : null,
            child: const Icon(Icons.add, size: 16, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _actionSmallBtn(String label, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: _bgDark,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: _border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: Colors.white70),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3D Perspective / Ortho software renderer for cliff road tracks.
class _CliffMap3DPainter extends CustomPainter {
  final Map3DStage stage;
  final int selectedNodeIdx;
  final int? selectedPropIdx;
  final double yaw;
  final double pitch;
  final double zoom;
  final Offset panOffset;
  final bool showGrid;
  final bool showRoadRibbon;
  final bool showDropLines;
  final bool showSlopeColors;
  final void Function(
    List<Offset> nodes,
    List<Offset> midpoints,
    List<Offset> props,
  ) onProjected;

  _CliffMap3DPainter({
    required this.stage,
    required this.selectedNodeIdx,
    required this.selectedPropIdx,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.panOffset,
    required this.showGrid,
    required this.showRoadRibbon,
    required this.showDropLines,
    required this.showSlopeColors,
    required this.onProjected,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final wps = stage.waypoints;
    if (wps.isEmpty) return;

    // Compute track bounding center & scale so any track fits nicely in viewport
    double minX = wps.first.x, maxX = wps.first.x;
    double minY = wps.first.y, maxY = wps.first.y;
    double minZ = wps.first.z, maxZ = wps.first.z;
    for (final w in wps) {
      if (w.x < minX) minX = w.x;
      if (w.x > maxX) maxX = w.x;
      if (w.y < minY) minY = w.y;
      if (w.y > maxY) maxY = w.y;
      if (w.z < minZ) minZ = w.z;
      if (w.z > maxZ) maxZ = w.z;
    }
    final cx = (minX + maxX) * 0.5;
    final cy = (minY + maxY) * 0.5;
    final cz = (minZ + maxZ) * 0.5;
    final span = math.max(
      100.0,
      math.max(maxX - minX, math.max(maxZ - minZ, (maxY - minY) * 2.0)),
    );
    final baseScale = (math.min(size.width, size.height) * 0.72 / span) * zoom;
    final cosY = math.cos(yaw);
    final sinY = math.sin(yaw);
    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);

    Offset project(double wx, double wy, double wz) {
      final dx = wx - cx;
      final dy = wy - cy;
      final dz = wz - cz;
      // Rotate around Y (yaw)
      final rx = dx * cosY - dz * sinY;
      final rz = dx * sinY + dz * cosY;
      // Rotate around X (pitch)
      final ry = dy * cosP - rz * sinP;
      final rz2 = dy * sinP + rz * cosP;
      // Gentle perspective foreshortening
      final persp = 1.0 / (1.0 + (rz2 / (span * 3.2)).clamp(-0.45, 0.85));
      final sx = size.width * 0.5 + panOffset.dx + rx * baseScale * persp;
      final sy = size.height * 0.52 + panOffset.dy - ry * baseScale * persp;
      return Offset(sx, sy);
    }

    // 1. 3D Ground Grid at Y = minY
    if (showGrid) {
      final gridPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.07)
        ..strokeWidth = 1.0;
      const int halfLines = 6;
      final step = (span / 6.0).clamp(20.0, 100.0);
      final gx0 = (cx / step).round() * step;
      final gz0 = (cz / step).round() * step;
      for (int i = -halfLines; i <= halfLines; i++) {
        final x = gx0 + i * step;
        canvas.drawLine(
          project(x, minY, gz0 - halfLines * step),
          project(x, minY, gz0 + halfLines * step),
          gridPaint,
        );
        final z = gz0 + i * step;
        canvas.drawLine(
          project(gx0 - halfLines * step, minY, z),
          project(gx0 + halfLines * step, minY, z),
          gridPaint,
        );
      }
    }

    // 2. Vertical elevation drop lines from each waypoint to ground plane
    if (showDropLines) {
      final dropPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..strokeWidth = 1.1;
      for (final w in wps) {
        final top = project(w.x, w.y, w.z);
        final bot = project(w.x, minY, w.z);
        canvas.drawLine(top, bot, dropPaint);
        canvas.drawCircle(
          bot,
          2.2,
          Paint()..color = Colors.white.withValues(alpha: 0.25),
        );
      }
    }

    // 3. Catmull-Rom 3D road ribbon + centerline
    final halfW = math.max(1.2, stage.roadWidthMeters * 0.85);
    final midpoints = <Offset>[];
    for (int i = 0; i < wps.length - 1; i++) {
      final slopeAbs =
          Map3DEditorService.computeSegmentSlopeDeg(wps[i], wps[i + 1]).abs();
      final Color segColor = !showSlopeColors
          ? const Color(0xFF38BDF8)
          : (slopeAbs > 20.0
              ? const Color(0xFFF43F5E)
              : (slopeAbs > 12.0
                  ? const Color(0xFFF59E0B)
                  : const Color(0xFF10B981)));

      const int steps = 14;
      final leftPts = <Offset>[];
      final rightPts = <Offset>[];
      final centerPts = <Offset>[];

      for (int s = 0; s <= steps; s++) {
        final t = s / steps;
        final c = Map3DEditorService.evalCatmullRom(wps, i, t);
        final cNext = Map3DEditorService.evalCatmullRom(
          wps,
          i,
          math.min(1.0, t + 0.04),
        );
        final cPrev = Map3DEditorService.evalCatmullRom(
          wps,
          i,
          math.max(0.0, t - 0.04),
        );
        var tx = cNext.x - cPrev.x;
        var tz = cNext.z - cPrev.z;
        final tLen = math.sqrt(tx * tx + tz * tz);
        if (tLen > 1e-4) {
          tx /= tLen;
          tz /= tLen;
        } else {
          tx = 0;
          tz = 1;
        }
        // Perpendicular right vector on XZ plane
        final rx = tz;
        final rz = -tx;
        centerPts.add(project(c.x, c.y, c.z));
        leftPts.add(project(c.x - rx * halfW, c.y, c.z - rz * halfW));
        rightPts.add(project(c.x + rx * halfW, c.y, c.z + rz * halfW));
      }

      if (showRoadRibbon && leftPts.length >= 2) {
        final ribbonPath = Path()..moveTo(leftPts.first.dx, leftPts.first.dy);
        for (int s = 1; s < leftPts.length; s++) {
          ribbonPath.lineTo(leftPts[s].dx, leftPts[s].dy);
        }
        for (int s = rightPts.length - 1; s >= 0; s--) {
          ribbonPath.lineTo(rightPts[s].dx, rightPts[s].dy);
        }
        ribbonPath.close();

        canvas.drawPath(
          ribbonPath,
          Paint()
            ..color = segColor.withValues(alpha: i == selectedNodeIdx ? 0.42 : 0.25)
            ..style = PaintingStyle.fill,
        );
        final edgePaint = Paint()
          ..color = segColor.withValues(alpha: 0.85)
          ..strokeWidth = i == selectedNodeIdx ? 2.2 : 1.4
          ..style = PaintingStyle.stroke;
        for (int s = 0; s < leftPts.length - 1; s++) {
          canvas.drawLine(leftPts[s], leftPts[s + 1], edgePaint);
          canvas.drawLine(rightPts[s], rightPts[s + 1], edgePaint);
        }
      }

      // Centerline
      final centerPaint = Paint()
        ..color = i == selectedNodeIdx ? const Color(0xFFFDE047) : segColor
        ..strokeWidth = i == selectedNodeIdx ? 3.0 : 2.0
        ..strokeCap = StrokeCap.round;
      for (int s = 0; s < centerPts.length - 1; s++) {
        canvas.drawLine(centerPts[s], centerPts[s + 1], centerPaint);
      }

      // Midpoint '+' insert handle
      final midPos = centerPts[steps ~/ 2];
      midpoints.add(midPos);
      canvas.drawCircle(
        midPos,
        8.5,
        Paint()..color = const Color(0xFF065F46).withValues(alpha: 0.9),
      );
      canvas.drawCircle(
        midPos,
        8.5,
        Paint()
          ..color = const Color(0xFF34D399)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
      canvas.drawLine(
        midPos + const Offset(-4, 0),
        midPos + const Offset(4, 0),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1.6,
      );
      canvas.drawLine(
        midPos + const Offset(0, -4),
        midPos + const Offset(0, 4),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1.6,
      );
    }

    // 3.5 Procedural roadside preview trees & rocks reflecting treeDensity / rockDensity
    final treeCountPerSeg = (stage.environment.treeDensity * 4).round();
    final rockCountPerSeg = (stage.environment.rockDensity * 2).round();
    if (treeCountPerSeg > 0 || rockCountPerSeg > 0) {
      for (int i = 0; i < wps.length - 1; i++) {
        for (int tIdx = 0; tIdx < treeCountPerSeg; tIdx++) {
          final t = (tIdx + 0.5) / math.max(1, treeCountPerSeg);
          final c = Map3DEditorService.evalCatmullRom(wps, i, t);
          final side = (i + tIdx).isEven ? 1.0 : -1.0;
          final offset = halfW + 4.5 + ((i * 7 + tIdx * 13) % 9);
          final basePt = project(c.x + side * offset, c.y - 0.5, c.z);
          final topPt = project(c.x + side * offset, c.y + 7.0, c.z);
          final treePath = Path()
            ..moveTo(topPt.dx, topPt.dy)
            ..lineTo(basePt.dx - 4.5, basePt.dy)
            ..lineTo(basePt.dx + 4.5, basePt.dy)
            ..close();
          canvas.drawPath(
            treePath,
            Paint()..color = const Color(0xFF15803D).withValues(alpha: 0.72),
          );
        }
        for (int rIdx = 0; rIdx < rockCountPerSeg; rIdx++) {
          final t = (rIdx + 0.35) / math.max(1, rockCountPerSeg);
          final c = Map3DEditorService.evalCatmullRom(wps, i, t);
          final side = (i + rIdx).isOdd ? 1.0 : -1.0;
          final offset = halfW + 3.2 + ((i * 5 + rIdx * 11) % 6);
          final rPt = project(c.x + side * offset, c.y, c.z);
          canvas.drawCircle(
            rPt,
            3.6,
            Paint()..color = const Color(0xFF64748B).withValues(alpha: 0.75),
          );
        }
      }
    }

    // 3.6 Individually placed 3D props
    final projectedProps = <Offset>[];
    for (int i = 0; i < stage.props.length; i++) {
      final pr = stage.props[i];
      final p = project(pr.x, pr.y, pr.z);
      projectedProps.add(p);
      final isSel = selectedPropIdx == i;
      final r = (6.5 * pr.scale).clamp(4.5, 16.0);
      final Color pColor = switch (pr.kind) {
        'pine_tree' => const Color(0xFF22C55E),
        'boulder' => const Color(0xFF94A3B8),
        'warning_post' => const Color(0xFFFACC15),
        'rock_arch' => const Color(0xFFA855F7),
        'jump_ramp' => const Color(0xFFF97316),
        'log_bridge' => const Color(0xFFB45309),
        _ => const Color(0xFF38BDF8),
      };
      if (isSel) {
        canvas.drawCircle(
          p,
          r + 5,
          Paint()..color = const Color(0xFFFBBF24).withValues(alpha: 0.28),
        );
      }
      if (pr.kind == 'pine_tree') {
        final tri = Path()
          ..moveTo(p.dx, p.dy - r * 1.6)
          ..lineTo(p.dx - r, p.dy + r * 0.6)
          ..lineTo(p.dx + r, p.dy + r * 0.6)
          ..close();
        canvas.drawPath(tri, Paint()..color = pColor);
        canvas.drawPath(
          tri,
          Paint()
            ..color = isSel ? Colors.white : Colors.black45
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSel ? 1.8 : 1.0,
        );
      } else {
        final rect = Rect.fromCenter(center: p, width: r * 1.6, height: r * 1.6);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(3)),
          Paint()..color = pColor,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(3)),
          Paint()
            ..color = isSel ? Colors.white : Colors.black45
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSel ? 1.8 : 1.0,
        );
      }
    }

    // 4. Waypoint nodes + labels
    final projectedNodes = <Offset>[];
    for (int i = 0; i < wps.length; i++) {
      final p = project(wps[i].x, wps[i].y, wps[i].z);
      projectedNodes.add(p);
      final isSel = i == selectedNodeIdx;
      final isFirst = i == 0;
      final isLast = i == wps.length - 1;
      final Color fill = isSel
          ? const Color(0xFFFBBF24)
          : (isFirst
              ? const Color(0xFF10B981)
              : (isLast ? const Color(0xFFF43F5E) : const Color(0xFF38BDF8)));

      if (isSel) {
        canvas.drawCircle(
          p,
          14.5,
          Paint()..color = const Color(0xFFFBBF24).withValues(alpha: 0.25),
        );
      }
      canvas.drawCircle(p, isSel ? 9.5 : 7.0, Paint()..color = fill);
      canvas.drawCircle(
        p,
        isSel ? 9.5 : 7.0,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSel ? 2.2 : 1.4,
      );

      final labelText = isFirst
          ? 'START'
          : (isLast ? 'FINISH' : '#$i (${wps[i].y.toStringAsFixed(0)}m)');
      final tp = TextPainter(
        text: TextSpan(
          text: labelText,
          style: TextStyle(
            color: isSel ? const Color(0xFFFDE047) : Colors.white,
            fontSize: isSel ? 11 : 10,
            fontWeight: FontWeight.w700,
            shadows: const [
              Shadow(color: Colors.black, blurRadius: 4, offset: Offset(0, 1)),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p + Offset(-tp.width * 0.5, -23));
    }

    onProjected(projectedNodes, midpoints, projectedProps);
  }

  @override
  bool shouldRepaint(covariant _CliffMap3DPainter oldDelegate) => true;
}

class _ElevationProfilePainter extends CustomPainter {
  final List<Map3DWaypoint> waypoints;
  final int selectedIdx;

  _ElevationProfilePainter({
    required this.waypoints,
    required this.selectedIdx,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (waypoints.length < 2) return;

    final dists = <double>[0.0];
    double minY = waypoints.first.y;
    double maxY = waypoints.first.y;
    for (int i = 1; i < waypoints.length; i++) {
      dists.add(dists.last + waypoints[i - 1].distanceTo(waypoints[i]));
      if (waypoints[i].y < minY) minY = waypoints[i].y;
      if (waypoints[i].y > maxY) maxY = waypoints[i].y;
    }
    final totalDist = math.max(1.0, dists.last);
    final ySpan = math.max(10.0, maxY - minY);

    Offset toPt(int idx) {
      final x = (dists[idx] / totalDist) * (size.width - 16) + 8;
      final normY = (waypoints[idx].y - minY) / ySpan;
      final y = size.height - 6 - normY * (size.height - 14);
      return Offset(x, y);
    }

    final fillPath = Path()..moveTo(8, size.height - 4);
    final linePath = Path();
    for (int i = 0; i < waypoints.length; i++) {
      final pt = toPt(i);
      if (i == 0) {
        linePath.moveTo(pt.dx, pt.dy);
      } else {
        linePath.lineTo(pt.dx, pt.dy);
      }
      fillPath.lineTo(pt.dx, pt.dy);
    }
    fillPath.lineTo(size.width - 8, size.height - 4);
    fillPath.close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x5510B981), Color(0x0510B981)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawPath(
      linePath,
      Paint()
        ..color = const Color(0xFF34D399)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke,
    );

    for (int i = 0; i < waypoints.length; i++) {
      final pt = toPt(i);
      final sel = i == selectedIdx;
      canvas.drawCircle(
        pt,
        sel ? 4.5 : 3.0,
        Paint()..color = sel ? const Color(0xFFFBBF24) : Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ElevationProfilePainter oldDelegate) => true;
}
