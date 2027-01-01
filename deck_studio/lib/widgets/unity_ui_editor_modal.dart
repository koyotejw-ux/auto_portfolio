import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../models/deck_model.dart';
import '../utils/unity_ui_editor_service.dart';

/// Visual HUD & UI Editor for Unity games inside DeckStudio.
/// Scans `unity/*/Assets/Scripts/UI/*.cs`, edits positions/sizes/colors/text/visibility,
/// and saves `unity_ui_layout.json` that Unity applies at runtime.
class UnityUiEditorModal extends StatefulWidget {
  final String? workspaceRoot;
  final ValueChanged<DeckElement>? onInsertToCanvas;
  final UnityUiDocument? initialDocument;
  final DeckSlide? activeFigmaSlide;

  const UnityUiEditorModal({
    super.key,
    this.workspaceRoot,
    this.onInsertToCanvas,
    this.initialDocument,
    this.activeFigmaSlide,
  });

  @override
  State<UnityUiEditorModal> createState() => _UnityUiEditorModalState();
}

class _UnityUiEditorModalState extends State<UnityUiEditorModal> {
  static const Color _bgDark = Color(0xFF1E1E1E);
  static const Color _panelBg = Color(0xFF262626);
  static const Color _cardBg = Color(0xFF2F2F2F);
  static const Color _border = Color(0xFF3E3E3E);
  static const Color _accent = Color(0xFF0C8CE9);
  static const Color _purple = Color(0xFF9747FF);

  static const List<String> _swatches = [
    '#1E293B',
    '#0F172A',
    '#111827',
    '#0C8CE9',
    '#10B981',
    '#F59E0B',
    '#DC2626',
    '#7C3AED',
    '#FFFFFF',
    '#000000',
  ];

  final GlobalKey _canvasCaptureKey = GlobalKey();
  late UnityUiDocument _doc;
  int _selectedIdx = 0;
  bool _hasUnsavedChanges = false;
  bool _showSafeGuides = true;

  final List<String> _undoStack = [];
  final List<String> _redoStack = [];

  final TextEditingController _idCtrl = TextEditingController();
  final TextEditingController _labelCtrl = TextEditingController();
  final TextEditingController _onClickCtrl = TextEditingController();

  UnityUiElement? get _selected =>
      (_doc.elements.isNotEmpty &&
          _selectedIdx >= 0 &&
          _selectedIdx < _doc.elements.length)
      ? _doc.elements[_selectedIdx]
      : null;

  @override
  void initState() {
    super.initState();
    _loadInitialDocument();
  }

  void _loadInitialDocument() {
    if (widget.initialDocument != null) {
      _doc = widget.initialDocument!;
      _hasUnsavedChanges = true;
      _syncTextControllers();
      return;
    }
    final existingJson = UnityUiEditorService.detectLayoutJsonPath(
      widget.workspaceRoot,
    );
    if (existingJson != null) {
      try {
        _doc = UnityUiEditorService.loadFromFile(existingJson);
        _syncTextControllers();
        return;
      } catch (_) {}
    }
    final scanned = UnityUiEditorService.scanFromUnityProject(
      widget.workspaceRoot,
    );
    if (scanned != null && scanned.elements.isNotEmpty) {
      _doc = scanned;
    } else {
      _doc = UnityUiEditorService.createDefaultHudDocument(
        workspaceRoot: widget.workspaceRoot,
      );
    }
    _syncTextControllers();
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _labelCtrl.dispose();
    _onClickCtrl.dispose();
    super.dispose();
  }

  void _syncTextControllers() {
    final sel = _selected;
    if (sel == null) return;
    _idCtrl.text = sel.id;
    _labelCtrl.text = sel.label;
    _onClickCtrl.text = sel.onClickAction;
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
      _doc = UnityUiDocument.fromJson(prev, sourcePath: path);
      _selectedIdx = _doc.elements.isEmpty
          ? 0
          : _selectedIdx.clamp(0, _doc.elements.length - 1);
      _syncTextControllers();
      _hasUnsavedChanges = true;
    });
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(jsonEncode(_doc.toJson()));
    final next = jsonDecode(_redoStack.removeLast()) as Map<String, dynamic>;
    setState(() {
      final path = _doc.sourceFilePath;
      _doc = UnityUiDocument.fromJson(next, sourcePath: path);
      _selectedIdx = _doc.elements.isEmpty
          ? 0
          : _selectedIdx.clamp(0, _doc.elements.length - 1);
      _syncTextControllers();
      _hasUnsavedChanges = true;
    });
  }

  Future<void> _scanProjectFolder() async {
    final dirUri = await FilePicker.pickDirectory(
      dialogTitle: 'Unity가 포함된 게임 프로젝트 폴더 선택 (예: cliff_edge_drive)',
    );
    if (dirUri == null) return;
    final dirPath = dirUri.scheme == 'file' ? dirUri.toFilePath() : dirUri.toString();
    if (dirPath.isEmpty) return;
    final scanned = UnityUiEditorService.scanFromUnityProject(dirPath);
    if (scanned == null || scanned.elements.isEmpty) {
      _showSnack('해당 폴더에서 Unity UI C# 스크립트를 찾지 못했습니다.', isError: true);
      return;
    }
    _recordUndo();
    setState(() {
      _doc = scanned;
      _selectedIdx = 0;
      _syncTextControllers();
    });
    _showSnack('Unity UI 요소 ${scanned.elements.length}개를 C# 소스에서 스캔했습니다!');
  }

  Future<void> _openLayoutJson() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'unity_ui_layout.json 열기',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (picked.isEmpty || picked.first.path == null) return;
    try {
      final loaded = UnityUiEditorService.loadFromFile(picked.first.path!);
      setState(() {
        _doc = loaded;
        _selectedIdx = 0;
        _undoStack.clear();
        _redoStack.clear();
        _hasUnsavedChanges = false;
        _syncTextControllers();
      });
      _showSnack('불러오기 완료: ${picked.first.path}');
    } catch (e) {
      _showSnack('JSON 로드 실패: $e', isError: true);
    }
  }

  void _createNewUguiCanvas({int w = 1920, int h = 1080}) {
    _recordUndo();
    setState(() {
      _doc = UnityUiEditorService.createNewUguiCanvas(
        canvasName: 'UguiCanvas_${w}x$h',
        referenceWidth: w,
        referenceHeight: h,
        workspaceRoot: widget.workspaceRoot,
      );
      _selectedIdx = 0;
      _syncTextControllers();
    });
    _showSnack('새 Unity uGUI Canvas (${w}x$h)를 생성했습니다!');
  }

  void _convertFromActiveFigmaSlide() {
    final slide = widget.activeFigmaSlide;
    if (slide == null) {
      _showSnack('변환할 Figma 캔버스 슬라이드가 없습니다.', isError: true);
      return;
    }
    _recordUndo();
    final converted = UnityUiEditorService.convertDeckSlideToUnityUgui(
      slide,
      referenceWidth: _doc.referenceWidth,
      referenceHeight: _doc.referenceHeight,
      workspaceRoot: widget.workspaceRoot,
    );
    setState(() {
      _doc = converted;
      _selectedIdx = 0;
      _syncTextControllers();
    });
    _showSnack('🎨 Figma [${slide.title}] → Unity uGUI ${converted.elements.length}개 요소로 변환 완료!');
  }

  void _addUguiWidget(String uguiType) {
    _recordUndo();
    final idx = _doc.elements.length + 1;
    final el = UnityUiEditorService.createUguiWidget(uguiType, idx);
    setState(() {
      _doc.elements.add(el);
      _selectedIdx = _doc.elements.length - 1;
      _syncTextControllers();
    });
  }

  Future<void> _importUnityPrefab() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Unity .prefab 또는 .unity 씬 파일 선택',
      type: FileType.custom,
      allowedExtensions: ['prefab', 'unity'],
    );
    if (picked.isEmpty || picked.first.path == null) return;
    final imported = UnityUiEditorService.importFromUnityPrefabYaml(picked.first.path!);
    if (imported == null) {
      _showSnack('선택한 파일에서 uGUI RectTransform 요소를 찾지 못했습니다.', isError: true);
      return;
    }
    _recordUndo();
    setState(() {
      _doc = imported;
      _selectedIdx = 0;
      _syncTextControllers();
    });
    _showSnack('Unity Prefab에서 uGUI 요소 ${imported.elements.length}개를 불러왔습니다!');
  }

  Future<void> _exportUguiCSharp() async {
    try {
      final cs = UnityUiEditorService.generateUnityUguiCSharpScript(_doc);
      final safeName = _doc.canvasName.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
      final uri = await FilePicker.saveFile(
        dialogTitle: 'Unity C# uGUI Builder 스크립트 저장',
        fileName: '${safeName.isEmpty ? "DeckStudioUguiBuilder" : safeName}.cs',
        bytes: Uint8List.fromList(utf8.encode(cs)),
      );
      if (uri == null) return;
      final outPath = uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
      _showSnack('✅ Unity C# uGUI 스크립트 저장 완료: $outPath');
    } catch (e) {
      _showSnack('C# 내보내기 실패: $e', isError: true);
    }
  }

  Future<void> _installUnityLiveBridge() async {
    final dirUri = await FilePicker.pickDirectory(
      dialogTitle: 'Unity 프로젝트 루트 폴더 선택 (Assets 폴더 포함)',
    );
    if (dirUri == null) return;
    final dirPath = dirUri.scheme == 'file' ? dirUri.toFilePath() : dirUri.toString();
    if (dirPath.isEmpty) return;
    try {
      final outPath = UnityUiEditorService.installUnityAutoReloadBridge(dirPath);
      _showSnack('✅ Unity 에디터 실시간 리로드 브릿지 설치 완료!\n$outPath');
    } catch (e) {
      _showSnack('Unity 라이브 브릿지 설치 실패: $e', isError: true);
    }
  }

  Future<void> _exportUguiPrefab() async {
    try {
      final yaml = UnityUiEditorService.generateUnityUguiPrefabYaml(_doc);
      final safeName = _doc.canvasName.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
      final uri = await FilePicker.saveFile(
        dialogTitle: 'Unity uGUI .prefab 저장',
        fileName: '${safeName.isEmpty ? "MainUguiCanvas" : safeName}.prefab',
        bytes: Uint8List.fromList(utf8.encode(yaml)),
      );
      if (uri == null) return;
      final outPath = uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
      _showSnack('✅ Unity .prefab 저장 완료: $outPath');
    } catch (e) {
      _showSnack('Prefab 내보내기 실패: $e', isError: true);
    }
  }

  Future<void> _saveLayoutJson({bool saveAs = false}) async {
    try {
      final existing = saveAs ? null : _doc.sourceFilePath;
      if (existing != null && existing.isNotEmpty) {
        UnityUiEditorService.saveToFile(_doc, existing);
        setState(() => _hasUnsavedChanges = false);
        _showSnack('저장 완료: $existing');
        return;
      }
      final pretty = UnityUiEditorService.encodePrettyJson(_doc);
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'unity_ui_layout.json 저장',
        fileName: 'unity_ui_layout.json',
        bytes: Uint8List.fromList(utf8.encode(pretty)),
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

  void _addNewElement() {
    _recordUndo();
    final idx = _doc.elements.length + 1;
    setState(() {
      _doc.elements.add(
        UnityUiElement(
          id: 'CustomHudWidget_$idx',
          label: '새 HUD 버튼 $idx',
          category: 'button',
          anchorX: 0.5,
          anchorY: 0.5,
          offsetX: 0,
          offsetY: 0,
          width: 160,
          height: 52,
          backgroundHex: '#0C8CE9',
        ),
      );
      _selectedIdx = _doc.elements.length - 1;
      _syncTextControllers();
    });
  }

  void _deleteSelectedElement() {
    if (_selected == null) return;
    _recordUndo();
    setState(() {
      _doc.elements.removeAt(_selectedIdx);
      _selectedIdx = _doc.elements.isEmpty
          ? 0
          : _selectedIdx.clamp(0, _doc.elements.length - 1);
      _syncTextControllers();
    });
  }

  Future<void> _insertSnapshotToCanvas() async {
    if (widget.onInsertToCanvas == null) return;
    try {
      final boundary =
          _canvasCaptureKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final file = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}unity_hud_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes.buffer.asUint8List());
      widget.onInsertToCanvas!(
        DeckElement(
          id: 'unity_hud_${DateTime.now().millisecondsSinceEpoch}',
          name: 'Unity In-Game HUD',
          type: ElementType.mockupPlaceholder,
          x: 140,
          y: 120,
          width: 860,
          height: 484,
          boxStyle: DeckBoxStyle(
            backgroundColor: const Color(0xFF0F172A),
            borderRadius: 14,
          ),
          props: {
            'title': 'Unity In-Game HUD',
            'imagePath': file.path,
            'isCapturedScreen': true,
          },
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      _showSnack('슬라이드 삽입 실패: $e', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFDC2626) : _purple,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Color _parseHex(String hex, {double opacity = 1.0}) {
    final cleaned = hex.replaceAll('#', '').trim();
    final val = int.tryParse(cleaned, radix: 16);
    if (val == null) return const Color(0xFF1E293B).withValues(alpha: opacity);
    final base = cleaned.length <= 6 ? Color(0xFF000000 | val) : Color(val);
    return base.withValues(alpha: opacity);
  }

  /// Converts Unity RectTransform (anchor + anchoredPosition, origin bottom-left)
  /// to Flutter canvas top-left Rect in reference 1280x720 coordinates.
  Rect _toCanvasRect(UnityUiElement el) {
    final refW = _doc.referenceWidth.toDouble();
    final refH = _doc.referenceHeight.toDouble();
    final pivotX = el.anchorX;
    final pivotY = el.anchorY;
    final anchorScreenX = el.anchorX * refW;
    final anchorScreenY = (1.0 - el.anchorY) * refH;
    final left = anchorScreenX + el.offsetX - pivotX * el.width;
    final top = anchorScreenY - el.offsetY - (1.0 - pivotY) * el.height;
    return Rect.fromLTWH(left, top, el.width, el.height);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: (size.width - 40).clamp(960.0, 1520.0),
        height: (size.height - 40).clamp(640.0, 940.0),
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
            _buildHeader(),
            Expanded(
              child: Row(
                children: [
                  _buildLeftLayersPanel(),
                  const VerticalDivider(width: 1, color: _border),
                  Expanded(child: _buildCenterCanvas()),
                  const VerticalDivider(width: 1, color: _border),
                  _buildRightInspector(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final fileName = _doc.sourceFilePath != null
        ? _doc.sourceFilePath!.split(Platform.pathSeparator).last
        : 'unity_ui_layout.json';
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
              color: _purple.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.gamepad_rounded, color: _purple, size: 18),
          ),
          const SizedBox(width: 10),
          const Text(
            'Unity In-Game UI Editor',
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
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _headerBtn(
                    icon: Icons.add_box_outlined,
                    label: '신규 uGUI',
                    onPressed: () => _createNewUguiCanvas(w: 1920, h: 1080),
                  ),
                  const SizedBox(width: 5),
                  _headerBtn(
                    icon: Icons.radar_rounded,
                    label: 'C# 스캔',
                    onPressed: _scanProjectFolder,
                  ),
                  const SizedBox(width: 5),
                  _headerBtn(
                    icon: Icons.widgets_outlined,
                    label: 'Prefab 열기',
                    onPressed: _importUnityPrefab,
                  ),
                  const SizedBox(width: 5),
                  _headerBtn(
                    icon: Icons.folder_open_rounded,
                    label: 'JSON 열기',
                    onPressed: _openLayoutJson,
                  ),
                  const SizedBox(width: 5),
                  _headerBtn(
                    icon: Icons.code_rounded,
                    label: 'C# 내보내기',
                    accent: const Color(0xFF059669),
                    onPressed: _exportUguiCSharp,
                  ),
                  const SizedBox(width: 5),
                  _headerBtn(
                    icon: Icons.inventory_2_outlined,
                    label: 'Prefab 저장',
                    onPressed: _exportUguiPrefab,
                  ),
                  const SizedBox(width: 5),
                  _headerBtn(
                    icon: Icons.sync_rounded,
                    label: '라이브 브릿지',
                    onPressed: _installUnityLiveBridge,
                  ),
                  const SizedBox(width: 5),
                  _headerBtn(
                    icon: Icons.save_rounded,
                    label: '저장',
                    accent: _purple,
                    onPressed: () => _saveLayoutJson(saveAs: false),
                  ),
                  if (widget.activeFigmaSlide != null) ...[
                    const SizedBox(width: 5),
                    _headerBtn(
                      icon: Icons.transform_rounded,
                      label: 'Figma→uGUI',
                      accent: const Color(0xFFA259FF),
                      onPressed: _convertFromActiveFigmaSlide,
                    ),
                  ],
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Undo',
                    onPressed: _undoStack.isEmpty ? null : _undo,
                    icon: const Icon(Icons.undo_rounded, size: 17),
                    color: Colors.white70,
                  ),
                  IconButton(
                    tooltip: 'Redo',
                    onPressed: _redoStack.isEmpty ? null : _redo,
                    icon: const Icon(Icons.redo_rounded, size: 17),
                    color: Colors.white70,
                  ),
                  if (widget.onInsertToCanvas != null) ...[
                    const SizedBox(width: 4),
                    _headerBtn(
                      icon: Icons.add_photo_alternate_rounded,
                      label: '슬라이드에 삽입',
                      accent: _accent,
                      onPressed: _insertSnapshotToCanvas,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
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
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: accent != null ? accent.withValues(alpha: 0.22) : _cardBg,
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

  Widget _buildLeftLayersPanel() {
    return Container(
      width: 248,
      color: _panelBg,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'UNITY uGUI LAYERS (${_doc.elements.length})',
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: '새 HUD 위젯 추가',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  onPressed: _addNewElement,
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 16, color: _purple),
                ),
                IconButton(
                  tooltip: '선택 위젯 삭제',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  onPressed: _deleteSelectedElement,
                  icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFF87171)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children: const [
                ('panel', '+Panel'),
                ('button', '+Button'),
                ('text', '+TMP'),
                ('image', '+Image'),
                ('slider', '+Slider'),
                ('toggle', '+Toggle'),
                ('inputField', '+Input'),
                ('scrollView', '+Scroll'),
              ].map((entry) {
                return InkWell(
                  borderRadius: BorderRadius.circular(5),
                  onTap: () => _addUguiWidget(entry.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: _cardBg,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: _border),
                    ),
                    child: Text(entry.$2, style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 9.5, fontWeight: FontWeight.w600)),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: _doc.elements.length,
              itemBuilder: (ctx, i) {
                final el = _doc.elements[i];
                final sel = i == _selectedIdx;
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedIdx = i;
                      _syncTextControllers();
                    });
                  },
                  borderRadius: BorderRadius.circular(7),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: sel
                          ? _purple.withValues(alpha: 0.22)
                          : _cardBg.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: sel ? _purple : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          el.category == 'button'
                              ? Icons.smart_button_rounded
                              : Icons.widgets_rounded,
                          size: 14,
                          color: el.visible ? Colors.white70 : Colors.white24,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                el.id,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: el.visible
                                      ? Colors.white
                                      : Colors.white38,
                                  fontSize: 11.5,
                                  fontWeight:
                                      sel ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                              Text(
                                el.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            _recordUndo();
                            setState(() => el.visible = !el.visible);
                          },
                          child: Icon(
                            el.visible
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                            size: 15,
                            color: el.visible ? Colors.white60 : Colors.white24,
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

  Widget _buildCenterCanvas() {
    return Container(
      color: const Color(0xFF14171F),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                '16:9 Unity Game Viewport (1280 × 720 Reference)',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              FilterChip(
                label: const Text('Safe Area 가이드', style: TextStyle(fontSize: 10.5)),
                selected: _showSafeGuides,
                onSelected: (v) => setState(() => _showSafeGuides = v),
                visualDensity: VisualDensity.compact,
                selectedColor: _purple.withValues(alpha: 0.25),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: _doc.referenceWidth / _doc.referenceHeight,
                child: LayoutBuilder(
                  builder: (ctx, constraints) {
                    final scaleX = constraints.maxWidth / _doc.referenceWidth;
                    final scaleY = constraints.maxHeight / _doc.referenceHeight;

                    return RepaintBoundary(
                      key: _canvasCaptureKey,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _border, width: 1.5),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFF0EA5E9),
                              Color(0xFF1E3A5F),
                              Color(0xFF1E293B),
                            ],
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Stack(
                            children: [
                              // Subtle horizon / road preview backdrop
                              if (_showSafeGuides)
                                Positioned.fill(
                                  child: Padding(
                                    padding: EdgeInsets.all(16 * scaleX),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: Colors.white.withValues(alpha: 0.14),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              // Render every Unity UI element
                              ...List.generate(_doc.elements.length, (i) {
                                final el = _doc.elements[i];
                                if (!el.visible) return const SizedBox.shrink();
                                final rect = _toCanvasRect(el);
                                final sel = i == _selectedIdx;

                                return Positioned(
                                  left: rect.left * scaleX,
                                  top: rect.top * scaleY,
                                  width: rect.width * scaleX,
                                  height: rect.height * scaleY,
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _selectedIdx = i;
                                        _syncTextControllers();
                                      });
                                    },
                                    onPanStart: (_) {
                                      _recordUndo();
                                      setState(() {
                                        _selectedIdx = i;
                                        _syncTextControllers();
                                      });
                                    },
                                    onPanUpdate: (details) {
                                      setState(() {
                                        el.offsetX += details.delta.dx / scaleX;
                                        el.offsetY -= details.delta.dy / scaleY;
                                      });
                                    },
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Container(
                                          decoration: BoxDecoration(
                                            color: _parseHex(
                                              el.backgroundHex,
                                              opacity: el.opacity,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8 * scaleX,
                                            ),
                                            border: Border.all(
                                              color: sel
                                                  ? const Color(0xFFFBBF24)
                                                  : Colors.white24,
                                              width: sel ? 2.0 : 1.0,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 6 * scaleX,
                                          ),
                                          child: Text(
                                            el.label,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: _parseHex(el.textHex),
                                              fontSize: (el.fontSize * scaleX)
                                                  .clamp(7.5, 28.0),
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (sel)
                                          Positioned(
                                            right: -5,
                                            bottom: -5,
                                            child: GestureDetector(
                                              onPanStart: (_) => _recordUndo(),
                                              onPanUpdate: (d) {
                                                setState(() {
                                                  el.width =
                                                      (el.width +
                                                              d.delta.dx /
                                                                  scaleX)
                                                          .clamp(36.0, 900.0);
                                                  el.height =
                                                      (el.height +
                                                              d.delta.dy /
                                                                  scaleY)
                                                          .clamp(24.0, 600.0);
                                                });
                                              },
                                              child: Container(
                                                width: 12,
                                                height: 12,
                                                decoration: BoxDecoration(
                                                  color: _accent,
                                                  border: Border.all(
                                                    color: Colors.white,
                                                    width: 1.5,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(3),
                                                ),
                                              ),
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
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRightInspector() {
    final el = _selected;
    return Container(
      width: 288,
      color: _panelBg,
      child: el == null
          ? const Center(
              child: Text(
                '편집할 Unity HUD 요소를 선택하세요',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _card(
                  title: '기본 정보 (${el.sourceFile})',
                  child: Column(
                    children: [
                      _input('Unity Object ID', _idCtrl, (v) {
                        el.id = v;
                        _hasUnsavedChanges = true;
                        setState(() {});
                      }),
                      const SizedBox(height: 6),
                      _input('표시 텍스트 (Label)', _labelCtrl, (v) {
                        el.label = v;
                        _hasUnsavedChanges = true;
                        setState(() {});
                      }),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Text('uGUI 타입', style: TextStyle(color: Colors.white60, fontSize: 10.5)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButton<String>(
                              isExpanded: true,
                              isDense: true,
                              dropdownColor: _cardBg,
                              value: const [
                                'panel',
                                'button',
                                'text',
                                'image',
                                'slider',
                                'toggle',
                                'inputField',
                                'scrollView',
                                'badge',
                              ].contains(el.category)
                                  ? el.category
                                  : 'panel',
                              style: const TextStyle(color: Colors.white, fontSize: 11),
                              items: const [
                                DropdownMenuItem(value: 'panel', child: Text('Panel (Image)')),
                                DropdownMenuItem(value: 'button', child: Text('Button + TMP')),
                                DropdownMenuItem(value: 'text', child: Text('TextMeshProUGUI')),
                                DropdownMenuItem(value: 'image', child: Text('Image (Sprite)')),
                                DropdownMenuItem(value: 'slider', child: Text('Slider / Bar')),
                                DropdownMenuItem(value: 'toggle', child: Text('Toggle')),
                                DropdownMenuItem(value: 'inputField', child: Text('TMP_InputField')),
                                DropdownMenuItem(value: 'scrollView', child: Text('ScrollRect')),
                                DropdownMenuItem(value: 'badge', child: Text('HUD Badge')),
                              ],
                              onChanged: (v) {
                                if (v == null) return;
                                _recordUndo();
                                setState(() => el.category = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      if (el.category == 'button') ...[
                        const SizedBox(height: 6),
                        _input('OnClick C# 메서드명', _onClickCtrl, (v) {
                          el.onClickAction = v;
                          _hasUnsavedChanges = true;
                        }),
                      ],
                      SwitchListTile.adaptive(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          '화면에 표시 (Visible)',
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                        value: el.visible,
                        activeThumbColor: _purple,
                        onChanged: (v) {
                          _recordUndo();
                          setState(() => el.visible = v);
                        },
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: const Text('Raycast', style: TextStyle(color: Colors.white70, fontSize: 10)),
                              value: el.raycastTarget,
                              onChanged: (v) {
                                _recordUndo();
                                setState(() => el.raycastTarget = v ?? true);
                              },
                            ),
                          ),
                          Expanded(
                            child: CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: const Text('Interact', style: TextStyle(color: Colors.white70, fontSize: 10)),
                              value: el.interactable,
                              onChanged: (v) {
                                _recordUndo();
                                setState(() => el.interactable = v ?? true);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _card(
                  title: '위치 · 크기 · 앵커 (RectTransform)',
                  child: Column(
                    children: [
                      // 3x3 Anchor preset grid
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _anchorBtn('좌상', 0.0, 1.0, el),
                          _anchorBtn('중상', 0.5, 1.0, el),
                          _anchorBtn('우상', 1.0, 1.0, el),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _anchorBtn('좌중', 0.0, 0.5, el),
                          _anchorBtn('중앙', 0.5, 0.5, el),
                          _anchorBtn('우중', 1.0, 0.5, el),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _anchorBtn('좌하', 0.0, 0.0, el),
                          _anchorBtn('중하', 0.5, 0.0, el),
                          _anchorBtn('우하', 1.0, 0.0, el),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                _recordUndo();
                                setState(() { el.anchorX = 0.0; el.anchorMaxX = 1.0; });
                              },
                              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 4), side: const BorderSide(color: _border)),
                              child: const Text('가로 Stretch', style: TextStyle(color: Colors.white70, fontSize: 9.5)),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                _recordUndo();
                                setState(() { el.anchorY = 0.0; el.anchorMaxY = 1.0; });
                              },
                              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 4), side: const BorderSide(color: _border)),
                              child: const Text('세로 Stretch', style: TextStyle(color: Colors.white70, fontSize: 9.5)),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                _recordUndo();
                                setState(() { el.anchorX = 0.0; el.anchorMaxX = 1.0; el.anchorY = 0.0; el.anchorMaxY = 1.0; });
                              },
                              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 4), side: const BorderSide(color: _border)),
                              child: const Text('전체 Stretch', style: TextStyle(color: Colors.white70, fontSize: 9.5)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _slider('Offset X', el.offsetX, -600, 600, (v) {
                        setState(() {
                          el.offsetX = v.roundToDouble();
                          _hasUnsavedChanges = true;
                        });
                      }),
                      _slider('Offset Y', el.offsetY, -400, 400, (v) {
                        setState(() {
                          el.offsetY = v.roundToDouble();
                          _hasUnsavedChanges = true;
                        });
                      }),
                      _slider('Width', el.width, 36, 700, (v) {
                        setState(() {
                          el.width = v.roundToDouble();
                          _hasUnsavedChanges = true;
                        });
                      }),
                      _slider('Height', el.height, 24, 400, (v) {
                        setState(() {
                          el.height = v.roundToDouble();
                          _hasUnsavedChanges = true;
                        });
                      }),
                      _slider('Pivot X (${el.pivotX.toStringAsFixed(1)})', el.pivotX, 0.0, 1.0, (v) {
                        setState(() { el.pivotX = (v * 10).round() / 10.0; _hasUnsavedChanges = true; });
                      }),
                      _slider('Pivot Y (${el.pivotY.toStringAsFixed(1)})', el.pivotY, 0.0, 1.0, (v) {
                        setState(() { el.pivotY = (v * 10).round() / 10.0; _hasUnsavedChanges = true; });
                      }),
                      _slider('Rotation Z (${el.rotationZ.round()}°)', el.rotationZ, -180, 180, (v) {
                        setState(() { el.rotationZ = v.roundToDouble(); _hasUnsavedChanges = true; });
                      }),
                      _slider('Scale (${el.scaleX.toStringAsFixed(2)}x)', el.scaleX, 0.2, 3.0, (v) {
                        setState(() { el.scaleX = (v * 20).round() / 20.0; el.scaleY = el.scaleX; _hasUnsavedChanges = true; });
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _card(
                  title: '스타일 (색상 · 투명도 · 폰트)',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '배경색',
                        style: TextStyle(color: Colors.white60, fontSize: 10.5),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _swatches.map((hex) {
                          final active =
                              el.backgroundHex.toUpperCase() == hex;
                          return InkWell(
                            onTap: () {
                              _recordUndo();
                              setState(() => el.backgroundHex = hex);
                            },
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: _parseHex(hex),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: active
                                      ? const Color(0xFFFBBF24)
                                      : Colors.white24,
                                  width: active ? 2 : 1,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                      _slider('투명도 (Opacity)', el.opacity, 0.0, 1.0, (v) {
                        setState(() {
                          el.opacity = (v * 20).round() / 20.0;
                          _hasUnsavedChanges = true;
                        });
                      }),
                      _slider(
                        '글자 크기 (${el.fontSize}px)',
                        el.fontSize.toDouble(),
                        9,
                        36,
                        (v) {
                          setState(() {
                            el.fontSize = v.round();
                            _hasUnsavedChanges = true;
                          });
                        },
                      ),
                      _slider(
                        'Outline 두께 (${el.outlineThickness.toStringAsFixed(1)})',
                        el.outlineThickness,
                        0.0,
                        6.0,
                        (v) {
                          setState(() {
                            el.outlineThickness = (v * 2).round() / 2.0;
                            _hasUnsavedChanges = true;
                          });
                        },
                      ),
                      if (el.category == 'slider')
                        _slider(
                          'Slider 값 (${(el.sliderValue * 100).round()}%)',
                          el.sliderValue,
                          0.0,
                          1.0,
                          (v) {
                            setState(() {
                              el.sliderValue = v;
                              _hasUnsavedChanges = true;
                            });
                          },
                        ),
                      SwitchListTile.adaptive(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('uGUI Shadow 이펙트', style: TextStyle(color: Colors.white70, fontSize: 11)),
                        value: el.hasShadow,
                        activeThumbColor: _purple,
                        onChanged: (v) {
                          _recordUndo();
                          setState(() => el.hasShadow = v);
                        },
                      ),
                      const SizedBox(height: 6),
                      const Text('Layout Group (Auto Layout)', style: TextStyle(color: Colors.white60, fontSize: 10.5)),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: const ['None', 'Horizontal', 'Vertical', 'Grid'].map((lg) {
                          final active = el.layoutGroup == lg;
                          return InkWell(
                            borderRadius: BorderRadius.circular(5),
                            onTap: () {
                              _recordUndo();
                              setState(() => el.layoutGroup = lg);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                              decoration: BoxDecoration(
                                color: active ? _purple : _cardBg,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(lg, style: const TextStyle(color: Colors.white, fontSize: 10)),
                            ),
                          );
                        }).toList(),
                      ),
                      if (el.layoutGroup != 'None') ...[
                        const SizedBox(height: 6),
                        _slider('Spacing (${el.layoutSpacing.round()})', el.layoutSpacing, 0, 40, (v) {
                          setState(() { el.layoutSpacing = v.roundToDouble(); _hasUnsavedChanges = true; });
                        }),
                        _slider('Padding (${el.layoutPadding})', el.layoutPadding.toDouble(), 0, 40, (v) {
                          setState(() { el.layoutPadding = v.round(); _hasUnsavedChanges = true; });
                        }),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _anchorBtn(String label, double ax, double ay, UnityUiElement el) {
    final active =
        (el.anchorX - ax).abs() < 0.05 && (el.anchorY - ay).abs() < 0.05;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: InkWell(
          onTap: () {
            _recordUndo();
            setState(() {
              el.anchorX = ax;
              el.anchorY = ay;
            });
          },
          borderRadius: BorderRadius.circular(5),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? _purple : _bgDark,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: active ? _purple : _border),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : Colors.white60,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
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
          Material(type: MaterialType.transparency, child: child),
        ],
      ),
    );
  }

  Widget _input(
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

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5),
            ),
            const Spacer(),
            Text(
              value.toStringAsFixed(value.abs() < 2 ? 2 : 0),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10.5,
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
            activeTrackColor: _purple,
            thumbColor: _purple,
            inactiveTrackColor: Colors.white12,
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
