import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../models/deck_model.dart';
import '../utils/flutter_architecture_analyzer.dart';

/// FigJam-style Interactive Board for UX/UI Flowcharts, Information Architecture (IA),
/// and Charts/Graphs — supports both auto-generation from loaded Flutter project routes
/// and full manual drawing (add/edit/connect/delete).
class FigJamStudioModal extends StatefulWidget {
  final String? projectRoot;
  final String initialMode; // 'flowchart', 'ia', 'chart'
  final ValueChanged<DeckElement>? onInsertToCanvas;

  const FigJamStudioModal({
    super.key,
    this.projectRoot,
    this.initialMode = 'flowchart',
    this.onInsertToCanvas,
  });

  @override
  State<FigJamStudioModal> createState() => _FigJamStudioModalState();
}

class _FigJamStudioModalState extends State<FigJamStudioModal> {
  final GlobalKey _boardCaptureKey = GlobalKey();
  late String _activeMode;
  late Map<String, FigJamBoardData> _boards;

  String? _selectedNodeId;
  bool _connectMode = false;
  String? _connectSourceId;
  bool _isExporting = false;

  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _subtitleCtrl = TextEditingController();
  final TextEditingController _chartLabelCtrl = TextEditingController();
  final TextEditingController _chartValueCtrl = TextEditingController();

  static const List<int> _palette = [
    0xFF0C8CE9, // Figma Blue
    0xFF9747FF, // Figma Purple
    0xFF10B981, // Emerald
    0xFFF59E0B, // Amber
    0xFFF43F5E, // Rose
    0xFF38BDF8, // Sky
    0xFFFACC15, // Sticky Yellow
    0xFF64748B, // Slate
  ];

  FigJamBoardData get _currentBoard => _boards[_activeMode]!;

  FigJamNode? get _selectedNode {
    if (_selectedNodeId == null) return null;
    for (final n in _currentBoard.nodes) {
      if (n.id == _selectedNodeId) return n;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _activeMode = widget.initialMode;
    _boards = {
      'flowchart': FlutterArchitectureAnalyzer.generateFlowchartBoard(widget.projectRoot),
      'ia': FlutterArchitectureAnalyzer.generateIaTreeBoard(widget.projectRoot),
      'chart': FlutterArchitectureAnalyzer.generateChartBoard(widget.projectRoot),
    };
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _chartLabelCtrl.dispose();
    _chartValueCtrl.dispose();
    super.dispose();
  }

  void _selectNode(FigJamNode? node) {
    setState(() {
      _selectedNodeId = node?.id;
      if (node != null) {
        _titleCtrl.text = node.title;
        _subtitleCtrl.text = node.subtitle;
      }
    });
  }

  void _handleNodeTap(FigJamNode node) {
    if (_connectMode) {
      if (_connectSourceId == null) {
        setState(() => _connectSourceId = node.id);
      } else if (_connectSourceId == node.id) {
        setState(() => _connectSourceId = null);
      } else {
        final fromId = _connectSourceId!;
        final toId = node.id;
        final exists = _currentBoard.edges.any((e) => e.fromId == fromId && e.toId == toId);
        setState(() {
          if (!exists) {
            _currentBoard.edges.add(FigJamEdge(
              id: 'edge_${DateTime.now().microsecondsSinceEpoch}',
              fromId: fromId,
              toId: toId,
              label: _activeMode == 'ia' ? '' : 'Action',
            ));
          }
          _connectSourceId = null;
          _connectMode = false;
        });
      }
      return;
    }
    _selectNode(node);
  }

  void _addNode(FigJamNodeType type, {String chartType = 'bar'}) {
    final id = 'node_${DateTime.now().microsecondsSinceEpoch}';
    final offset = (_currentBoard.nodes.length % 5) * 32.0;
    String title = '새 화면';
    String subtitle = 'route / description';
    double w = 210;
    double h = 84;
    int color = 0xFF0C8CE9;
    List<FigJamChartItem> chartItems = [];

    switch (type) {
      case FigJamNodeType.screen:
        title = '새 화면 (Screen)';
        subtitle = 'lib/screens/new_screen.dart';
        color = 0xFF10B981;
        break;
      case FigJamNodeType.decision:
        title = '조건 분기?';
        subtitle = 'Yes / No';
        w = 175;
        h = 110;
        color = 0xFFF59E0B;
        break;
      case FigJamNodeType.action:
        title = '사용자 액션';
        subtitle = 'Button Tap / API Call';
        w = 195;
        h = 68;
        color = 0xFF0C8CE9;
        break;
      case FigJamNodeType.modal:
        title = '모달 / 바텀시트';
        subtitle = 'Overlay Dialog';
        w = 210;
        h = 78;
        color = 0xFF9747FF;
        break;
      case FigJamNodeType.sticky:
        title = '아이디어 메모';
        subtitle = '여기에 UX 기획 메모를 작성하세요.';
        w = 210;
        h = 140;
        color = 0xFFFACC15;
        break;
      case FigJamNodeType.iaRoot:
        title = 'IA 카테고리';
        subtitle = 'Depth 1 Group';
        w = 220;
        h = 76;
        color = 0xFF0C8CE9;
        break;
      case FigJamNodeType.chart:
        title = chartType == 'pie'
            ? '비율 차트 (Donut)'
            : (chartType == 'line' ? '추이 그래프 (Line)' : '막대 차트 (Bar)');
        subtitle = '데이터 시각화 카드';
        w = 360;
        h = 250;
        color = 0xFF0C8CE9;
        chartItems = [
          FigJamChartItem(label: '항목 1', value: 45, colorValue: 0xFF0C8CE9),
          FigJamChartItem(label: '항목 2', value: 78, colorValue: 0xFF10B981),
          FigJamChartItem(label: '항목 3', value: 62, colorValue: 0xFF9747FF),
        ];
        break;
    }

    final newNode = FigJamNode(
      id: id,
      title: title,
      subtitle: subtitle,
      type: type,
      x: 160 + offset,
      y: 140 + offset,
      width: w,
      height: h,
      colorValue: color,
      chartType: chartType,
      chartItems: chartItems,
    );

    setState(() {
      _currentBoard.nodes.add(newNode);
      _selectNode(newNode);
    });
  }

  void _deleteSelectedNode() {
    if (_selectedNodeId == null) return;
    final id = _selectedNodeId!;
    setState(() {
      _currentBoard.nodes.removeWhere((n) => n.id == id);
      _currentBoard.edges.removeWhere((e) => e.fromId == id || e.toId == id);
      _selectedNodeId = null;
    });
  }

  void _autoAnalyzeFromProject() {
    setState(() {
      _selectedNodeId = null;
      _connectMode = false;
      _connectSourceId = null;
      if (_activeMode == 'flowchart') {
        _boards['flowchart'] = FlutterArchitectureAnalyzer.generateFlowchartBoard(widget.projectRoot);
      } else if (_activeMode == 'ia') {
        _boards['ia'] = FlutterArchitectureAnalyzer.generateIaTreeBoard(widget.projectRoot);
      } else {
        _boards['chart'] = FlutterArchitectureAnalyzer.generateChartBoard(widget.projectRoot);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.projectRoot != null
              ? '프로젝트 경로를 분석하여 ${_currentBoard.nodes.length}개 노드, ${_currentBoard.edges.length}개 경로를 자동 생성했습니다!'
              : '불러온 Flutter 프로젝트가 없어 기본 템플릿으로 생성했습니다. (좌측 메뉴에서 프로젝트를 먼저 불러와 주세요)',
        ),
        backgroundColor: const Color(0xFF0C8CE9),
      ),
    );
  }

  void _resetToBlank() {
    setState(() {
      _selectedNodeId = null;
      _connectMode = false;
      _connectSourceId = null;
      _boards[_activeMode] = FlutterArchitectureAnalyzer.generateBlankBoard(_activeMode);
    });
  }

  Future<void> _copyMermaid() async {
    final code = _currentBoard.toMermaid();
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Mermaid 다이어그램 코드를 클립보드에 복사했습니다!'),
        backgroundColor: Color(0xFF10B981),
      ),
    );
  }

  Future<void> _insertBoardToSlide() async {
    if (_isExporting) return;
    setState(() {
      _isExporting = true;
      _selectedNodeId = null;
    });
    await Future.delayed(const Duration(milliseconds: 60));

    try {
      final boundary = _boardCaptureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('캡처 영역을 찾을 수 없습니다.');

      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('PNG 변환 실패');

      final baseDir = widget.projectRoot != null && Directory(widget.projectRoot!).existsSync()
          ? Directory('${widget.projectRoot}/figjam_exports')
          : Directory('${Directory.systemTemp.path}/deckstudio_figjam');
      if (!baseDir.existsSync()) baseDir.createSync(recursive: true);

      final filePath = '${baseDir.path}/figjam_${_activeMode}_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(filePath).writeAsBytes(byteData.buffer.asUint8List());

      if (widget.onInsertToCanvas != null) {
        final elem = DeckElement(
          id: 'figjam_${DateTime.now().millisecondsSinceEpoch}',
          type: ElementType.mockupPlaceholder,
          name: _currentBoard.title,
          x: 160,
          y: 120,
          width: 1280,
          height: 760,
          boxStyle: DeckBoxStyle(
            backgroundColor: const Color(0xFF1E1E1E),
            borderColor: const Color(0xFF3E3E3E),
            borderWidth: 1,
            borderRadius: 14,
          ),
          props: {
            'title': _currentBoard.title,
            'imagePath': filePath,
            'isCapturedScreen': true,
          },
        );
        widget.onInsertToCanvas!(elem);
        if (mounted) Navigator.pop(context);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PNG 저장 완료: $filePath'), backgroundColor: const Color(0xFF10B981)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('내보내기 오류: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sel = _selectedNode;
    return Dialog(
      backgroundColor: const Color(0xFF1E1E1E),
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFF3E3E3E)),
      ),
      child: SizedBox(
        width: 1320,
        height: 820,
        child: Column(
          children: [
            // Top FigJam Header
            _buildHeader(),

            // Main Area: Dot-Grid Board + Right Inspector
            Expanded(
              child: Row(
                children: [
                  // Interactive Dot-Grid Board
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Container(
                            color: const Color(0xFF1A1A1A),
                            child: InteractiveViewer(
                              constrained: false,
                              boundaryMargin: const EdgeInsets.all(400),
                              minScale: 0.35,
                              maxScale: 2.0,
                              child: RepaintBoundary(
                                key: _boardCaptureKey,
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedNodeId = null;
                                      _connectSourceId = null;
                                    });
                                  },
                                  child: Builder(
                                    builder: (context) {
                                      double boardW = 1800;
                                      double boardH = 1100;
                                      for (final n in _currentBoard.nodes) {
                                        if (n.x + n.width + 260 > boardW) boardW = n.x + n.width + 260;
                                        if (n.y + n.height + 240 > boardH) boardH = n.y + n.height + 240;
                                      }
                                      return SizedBox(
                                        width: boardW,
                                        height: boardH,
                                        child: CustomPaint(
                                          painter: _FigJamDotGridAndEdgesPainter(
                                            nodes: _currentBoard.nodes,
                                            edges: _currentBoard.edges,
                                            connectSourceId: _connectSourceId,
                                          ),
                                          child: Stack(
                                            clipBehavior: Clip.none,
                                            children: [
                                              // Board Title Watermark
                                              Positioned(
                                                left: 28,
                                                top: 20,
                                                child: Text(
                                                  _currentBoard.title,
                                                  style: const TextStyle(
                                                    color: Color(0xFF8C8C8C),
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              // Draggable Nodes
                                              ..._currentBoard.nodes.map(_buildNodeWidget),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Connect Mode Helper Banner
                        if (_connectMode)
                          Positioned(
                            top: 14,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0C8CE9),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 12)],
                                ),
                                child: Text(
                                  _connectSourceId == null
                                      ? '🔗 연결 모드: 출발 노드를 클릭하세요'
                                      : '🔗 이제 연결할 도착 노드를 클릭하세요',
                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ),

                        // Bottom Floating FigJam Pill Toolbar
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 16,
                          child: Center(child: _buildBottomFigJamDock()),
                        ),
                      ],
                    ),
                  ),

                  // Right FigJam Node / Edge Inspector
                  Container(
                    width: 280,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2C2C2C),
                      border: Border(left: BorderSide(color: Color(0xFF3E3E3E))),
                    ),
                    child: sel == null ? _buildBoardSummarySidebar() : _buildNodeInspector(sel),
                  ),
                ],
              ),
            ),
          ],
        ),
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
                      color: const Color(0xFF9747FF).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.account_tree_rounded, size: 15, color: Color(0xFFC084FC)),
                        SizedBox(width: 6),
                        Text('FigJam Studio', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Mode Switcher: Flowchart | IA Tree | Charts
                  _buildModePill('flowchart', 'UX Flowchart', Icons.alt_route_rounded),
                  const SizedBox(width: 4),
                  _buildModePill('ia', 'IA Tree', Icons.account_tree_outlined),
                  const SizedBox(width: 4),
                  _buildModePill('chart', 'Charts & Graphs', Icons.bar_chart_rounded),
                  const SizedBox(width: 14),

                  // Auto-analyze from Flutter project
                  OutlinedButton.icon(
                    icon: const Icon(Icons.auto_fix_high_rounded, size: 14, color: Color(0xFF38BDF8)),
                    label: const Text('경로 자동 생성', style: TextStyle(fontSize: 11)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF424242)),
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    ),
                    onPressed: _autoAnalyzeFromProject,
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.note_add_outlined, size: 14, color: Color(0xFFB3B3B3)),
                    label: const Text('빈 보드', style: TextStyle(fontSize: 11)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF424242)),
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    ),
                    onPressed: _resetToBlank,
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.code_rounded, size: 14, color: Color(0xFF10B981)),
                    label: const Text('Mermaid', style: TextStyle(fontSize: 11)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF424242)),
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    ),
                    onPressed: _copyMermaid,
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    icon: Icon(_isExporting ? Icons.hourglass_top : Icons.add_to_photos_rounded, size: 14),
                    label: const Text('슬라이드 삽입', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0C8CE9),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    ),
                    onPressed: _isExporting ? null : _insertBoardToSlide,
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

  Widget _buildModePill(String mode, String label, IconData icon) {
    final active = _activeMode == mode;
    return InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: () {
        setState(() {
          _activeMode = mode;
          _selectedNodeId = null;
          _connectMode = false;
          _connectSourceId = null;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF3E3E3E) : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: active ? const Color(0xFF0C8CE9) : const Color(0xFF999999)),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : const Color(0xFFA3A3A3),
                fontSize: 11.5,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomFigJamDock() {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C2C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF424242)),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 20, offset: Offset(0, 8))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dockBtn(Icons.web_asset_rounded, '화면', () => _addNode(FigJamNodeType.screen)),
          _dockBtn(Icons.change_history_rounded, '분기 ◇', () => _addNode(FigJamNodeType.decision)),
          _dockBtn(Icons.bolt_rounded, '액션', () => _addNode(FigJamNodeType.action)),
          _dockBtn(Icons.layers_outlined, '모달', () => _addNode(FigJamNodeType.modal)),
          _dockBtn(Icons.sticky_note_2_outlined, '포스트잇', () => _addNode(FigJamNodeType.sticky)),
          Container(width: 1, height: 22, margin: const EdgeInsets.symmetric(horizontal: 6), color: const Color(0xFF444444)),
          _dockBtn(Icons.bar_chart_rounded, '막대차트', () => _addNode(FigJamNodeType.chart, chartType: 'bar')),
          _dockBtn(Icons.pie_chart_outline_rounded, '도넛차트', () => _addNode(FigJamNodeType.chart, chartType: 'pie')),
          _dockBtn(Icons.show_chart_rounded, '라인차트', () => _addNode(FigJamNodeType.chart, chartType: 'line')),
          Container(width: 1, height: 22, margin: const EdgeInsets.symmetric(horizontal: 6), color: const Color(0xFF444444)),
          _dockBtn(
            Icons.timeline_rounded,
            _connectMode ? '연결 중' : '선 연결',
            () {
              setState(() {
                _connectMode = !_connectMode;
                _connectSourceId = null;
              });
            },
            isActive: _connectMode,
          ),
          if (_selectedNodeId != null) ...[
            const SizedBox(width: 4),
            _dockBtn(Icons.delete_outline_rounded, '삭제', _deleteSelectedNode, isDanger: true),
          ],
        ],
      ),
    );
  }

  Widget _dockBtn(IconData icon, String label, VoidCallback onTap, {bool isActive = false, bool isDanger = false}) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF0C8CE9) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isDanger ? const Color(0xFFF87171) : (isActive ? Colors.white : const Color(0xFFE0E0E0)),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: isDanger ? const Color(0xFFF87171) : (isActive ? Colors.white : const Color(0xFFE0E0E0)),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNodeWidget(FigJamNode node) {
    final isSelected = _selectedNodeId == node.id;
    final isConnectSource = _connectSourceId == node.id;
    final accent = Color(node.colorValue);

    return Positioned(
      left: node.x,
      top: node.y,
      width: node.width,
      height: node.height,
      child: GestureDetector(
        onTap: () => _handleNodeTap(node),
        onPanUpdate: (details) {
          setState(() {
            node.x = (node.x + details.delta.dx).clamp(0.0, 1500.0);
            node.y = (node.y + details.delta.dy).clamp(0.0, 920.0);
          });
        },
        child: _buildNodeSurface(node, accent, isSelected, isConnectSource),
      ),
    );
  }

  Widget _buildNodeSurface(FigJamNode node, Color accent, bool isSelected, bool isConnectSource) {
    final borderColor = isConnectSource
        ? const Color(0xFF38BDF8)
        : (isSelected ? const Color(0xFF0C8CE9) : accent.withValues(alpha: 0.65));
    final borderWidth = isSelected || isConnectSource ? 2.2 : 1.2;

    if (node.type == FigJamNodeType.sticky) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: accent,
          borderRadius: BorderRadius.circular(4),
          border: isSelected ? Border.all(color: const Color(0xFF0C8CE9), width: 2.5) : null,
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 14, offset: Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              node.title,
              style: const TextStyle(color: Color(0xFF1E1E1E), fontSize: 13, fontWeight: FontWeight.w800),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                node.subtitle,
                style: const TextStyle(color: Color(0xFF333333), fontSize: 11.5, height: 1.4),
                overflow: TextOverflow.fade,
              ),
            ),
          ],
        ),
      );
    }

    if (node.type == FigJamNodeType.decision) {
      return CustomPaint(
        painter: _DiamondNodePainter(
          fillColor: const Color(0xFF28282C),
          borderColor: borderColor,
          borderWidth: borderWidth,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  node.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (node.subtitle.isNotEmpty)
                  Text(
                    node.subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFA3A3A3), fontSize: 10),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ),
      );
    }

    if (node.type == FigJamNodeType.chart) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF252529),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: borderWidth),
          boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  node.chartType == 'pie'
                      ? Icons.pie_chart_rounded
                      : (node.chartType == 'line' ? Icons.show_chart_rounded : Icons.bar_chart_rounded),
                  size: 15,
                  color: accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    node.title,
                    style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (node.subtitle.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  node.subtitle,
                  style: const TextStyle(color: Color(0xFF999999), fontSize: 10.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            const SizedBox(height: 10),
            Expanded(
              child: CustomPaint(
                painter: _FigJamChartPainter(
                  chartType: node.chartType,
                  items: node.chartItems,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      );
    }

    // Standard Screen / Action / Modal / IA Root card
    final radius = node.type == FigJamNodeType.action ? 34.0 : 10.0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: node.type == FigJamNodeType.iaRoot
            ? accent.withValues(alpha: 0.22)
            : const Color(0xFF26262A),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: double.infinity,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  node.title,
                  style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (node.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    node.subtitle,
                    style: const TextStyle(color: Color(0xFF9E9E9E), fontSize: 10.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBoardSummarySidebar() {
    final vr = _currentBoard.verificationReport;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text('Board Overview', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(
          '노드 ${_currentBoard.nodes.length}개 · 연결선 ${_currentBoard.edges.length}개',
          style: const TextStyle(color: Color(0xFF999999), fontSize: 11),
        ),
        if (vr != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.verified_rounded, size: 14, color: Color(0xFF34D399)),
                    SizedBox(width: 5),
                    Text(
                      '실제 코드 경로 교차검증 완료',
                      style: TextStyle(color: Color(0xFF34D399), fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '진입점: ${vr.entryClass ?? "-"}\n'
                  '화면 ${vr.totalScreens} · 모달/패널 ${vr.totalModals} · 분기 ${vr.totalDecisions}\n'
                  '검출 경로 ${vr.totalRealEdges}개${vr.unlinkedClasses.isNotEmpty ? " · 미연결 ${vr.unlinkedClasses.length}개" : ""}',
                  style: const TextStyle(color: Color(0xFFD1FAE5), fontSize: 10.5, height: 1.45),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        const Text(
          '• 노드를 클릭하면 제목, 경로, 색상, 타입, 차트 수치를 편집할 수 있습니다.\n'
          '• 하단 [선 연결]을 눌러 두 노드를 차례로 클릭하면 화살표가 연결됩니다.\n'
          '• 상단 [프로젝트 경로 자동 생성]으로 현재 Flutter 프로젝트의 화면과 모달 흐름을 자동 분석할 수 있습니다.',
          style: TextStyle(color: Color(0xFFA3A3A3), fontSize: 11, height: 1.55),
        ),
        if (_currentBoard.edges.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: Color(0xFF3E3E3E)),
          ),
          const Text('연결 경로 (Connectors)', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ..._currentBoard.edges.map((e) {
            final from = _currentBoard.nodes.where((n) => n.id == e.fromId).firstOrNull?.title ?? e.fromId;
            final to = _currentBoard.nodes.where((n) => n.id == e.toId).firstOrNull?.title ?? e.toId;
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(6)),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$from → $to${e.label.isNotEmpty ? " (${e.label})" : ""}',
                      style: const TextStyle(color: Color(0xFFE5E5E5), fontSize: 10.5),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => _currentBoard.edges.removeWhere((x) => x.id == e.id)),
                    child: const Icon(Icons.close, size: 13, color: Color(0xFF999999)),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildNodeInspector(FigJamNode node) {
    final outgoing = _currentBoard.edges.where((e) => e.fromId == node.id).toList();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Node Properties', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 16, color: Color(0xFFF87171)),
              onPressed: _deleteSelectedNode,
              tooltip: '노드 삭제',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Text('제목', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
        const SizedBox(height: 4),
        TextField(
          controller: _titleCtrl,
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: _inputDeco(),
          onChanged: (v) => setState(() => node.title = v),
        ),
        const SizedBox(height: 10),
        const Text('설명 / 경로', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
        const SizedBox(height: 4),
        TextField(
          controller: _subtitleCtrl,
          style: const TextStyle(color: Colors.white, fontSize: 12),
          maxLines: node.type == FigJamNodeType.sticky ? 3 : 1,
          decoration: _inputDeco(),
          onChanged: (v) => setState(() => node.subtitle = v),
        ),
        const SizedBox(height: 12),
        const Text('색상', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _palette.map((c) {
            final active = node.colorValue == c;
            return GestureDetector(
              onTap: () => setState(() => node.colorValue = c),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Color(c),
                  shape: BoxShape.circle,
                  border: active ? Border.all(color: Colors.white, width: 2.2) : null,
                ),
              ),
            );
          }).toList(),
        ),

        // Chart-specific editor
        if (node.type == FigJamNodeType.chart) ...[
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: Color(0xFF3E3E3E))),
          const Text('차트 유형', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
          const SizedBox(height: 6),
          Row(
            children: ['bar', 'pie', 'line'].map((ct) {
              final act = node.chartType == ct;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => setState(() => node.chartType = ct),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: act ? const Color(0xFF0C8CE9) : const Color(0xFF383838),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(ct.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          const Text('데이터 항목', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
          const SizedBox(height: 6),
          ...node.chartItems.asMap().entries.map((entry) {
            final idx = entry.key;
            final item = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(5)),
              child: Row(
                children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: Color(item.colorValue), shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(item.label, style: const TextStyle(color: Colors.white, fontSize: 11))),
                  Text('${item.value.round()}', style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => setState(() => node.chartItems.removeAt(idx)),
                    child: const Icon(Icons.close, size: 13, color: Color(0xFF999999)),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _chartLabelCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  decoration: _inputDeco(hint: '항목명'),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  controller: _chartValueCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  keyboardType: TextInputType.number,
                  decoration: _inputDeco(hint: '값'),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () {
                  final lbl = _chartLabelCtrl.text.trim();
                  final val = double.tryParse(_chartValueCtrl.text.trim());
                  if (lbl.isNotEmpty && val != null) {
                    setState(() {
                      node.chartItems.add(FigJamChartItem(
                        label: lbl,
                        value: val,
                        colorValue: _palette[node.chartItems.length % _palette.length],
                      ));
                      _chartLabelCtrl.clear();
                      _chartValueCtrl.clear();
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(color: const Color(0xFF0C8CE9), borderRadius: BorderRadius.circular(6)),
                  child: const Icon(Icons.add, size: 15, color: Colors.white),
                ),
              ),
            ],
          ),
        ],

        // Outgoing Edges
        if (outgoing.isNotEmpty) ...[
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: Color(0xFF3E3E3E))),
          const Text('연결된 화살표', style: TextStyle(color: Color(0xFFB3B3B3), fontSize: 11)),
          const SizedBox(height: 6),
          ...outgoing.map((e) {
            final toTitle = _currentBoard.nodes.where((n) => n.id == e.toId).firstOrNull?.title ?? e.toId;
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(6)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('→ $toTitle', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                      InkWell(
                        onTap: () => setState(() => _currentBoard.edges.removeWhere((x) => x.id == e.id)),
                        child: const Icon(Icons.delete_outline, size: 14, color: Color(0xFFF87171)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  TextFormField(
                    initialValue: e.label,
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                    decoration: _inputDeco(hint: '화살표 라벨 (예: 클릭, Yes)'),
                    onChanged: (v) => setState(() => e.label = v),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  InputDecoration _inputDeco({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF7A7A7A), fontSize: 11),
      isDense: true,
      filled: true,
      fillColor: const Color(0xFF383838),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5), borderSide: BorderSide.none),
    );
  }
}

class _FigJamDotGridAndEdgesPainter extends CustomPainter {
  final List<FigJamNode> nodes;
  final List<FigJamEdge> edges;
  final String? connectSourceId;

  _FigJamDotGridAndEdgesPainter({
    required this.nodes,
    required this.edges,
    this.connectSourceId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. FigJam subtle dot grid
    final dotPaint = Paint()..color = const Color(0xFF333333);
    for (double x = 24; x < size.width; x += 24) {
      for (double y = 24; y < size.height; y += 24) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }

    // 2. Smooth Bezier arrow connectors
    final nodeMap = {for (final n in nodes) n.id: n};
    for (final edge in edges) {
      final from = nodeMap[edge.fromId];
      final to = nodeMap[edge.toId];
      if (from == null || to == null) continue;

      final fromCenter = Offset(from.x + from.width / 2, from.y + from.height / 2);
      final toCenter = Offset(to.x + to.width / 2, to.y + to.height / 2);

      final dx = toCenter.dx - fromCenter.dx;
      final dy = toCenter.dy - fromCenter.dy;

      Offset start;
      Offset end;
      Offset c1;
      Offset c2;

      if (dx.abs() >= dy.abs()) {
        // Horizontal flow
        start = Offset(dx >= 0 ? from.x + from.width : from.x, fromCenter.dy);
        end = Offset(dx >= 0 ? to.x : to.x + to.width, toCenter.dy);
        final ctrlDx = (end.dx - start.dx).abs() * 0.45;
        c1 = Offset(start.dx + (dx >= 0 ? ctrlDx : -ctrlDx), start.dy);
        c2 = Offset(end.dx - (dx >= 0 ? ctrlDx : -ctrlDx), end.dy);
      } else {
        // Vertical IA tree flow
        start = Offset(fromCenter.dx, dy >= 0 ? from.y + from.height : from.y);
        end = Offset(toCenter.dx, dy >= 0 ? to.y : to.y + to.height);
        final ctrlDy = (end.dy - start.dy).abs() * 0.45;
        c1 = Offset(start.dx, start.dy + (dy >= 0 ? ctrlDy : -ctrlDy));
        c2 = Offset(end.dx, end.dy - (dy >= 0 ? ctrlDy : -ctrlDy));
      }

      final linePaint = Paint()
        ..color = edge.isDashed ? const Color(0xFF9747FF) : const Color(0xFF7A869A)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;

      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
      canvas.drawPath(path, linePaint);

      // Arrowhead at end
      final angle = math.atan2(end.dy - c2.dy, end.dx - c2.dx);
      const arrowLen = 9.0;
      final p1 = Offset(end.dx - arrowLen * math.cos(angle - 0.45), end.dy - arrowLen * math.sin(angle - 0.45));
      final p2 = Offset(end.dx - arrowLen * math.cos(angle + 0.45), end.dy - arrowLen * math.sin(angle + 0.45));
      final arrowPath = Path()
        ..moveTo(end.dx, end.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..close();
      canvas.drawPath(arrowPath, Paint()..color = linePaint.color);

      // Edge label pill
      if (edge.label.trim().isNotEmpty) {
        final mid = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
        final tp = TextPainter(
          text: TextSpan(
            text: edge.label,
            style: const TextStyle(color: Color(0xFFE5E5E5), fontSize: 10, fontWeight: FontWeight.w600),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final bgRect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: mid, width: tp.width + 12, height: tp.height + 6),
          const Radius.circular(4),
        );
        canvas.drawRRect(bgRect, Paint()..color = const Color(0xFF2C2C2C));
        canvas.drawRRect(
          bgRect,
          Paint()
            ..color = const Color(0xFF454545)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
        tp.paint(canvas, Offset(mid.dx - tp.width / 2, mid.dy - tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FigJamDotGridAndEdgesPainter oldDelegate) => true;
}

class _DiamondNodePainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;
  final double borderWidth;

  _DiamondNodePainter({
    required this.fillColor,
    required this.borderColor,
    required this.borderWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(0, size.height / 2)
      ..close();
    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  bool shouldRepaint(covariant _DiamondNodePainter oldDelegate) => true;
}

class _FigJamChartPainter extends CustomPainter {
  final String chartType;
  final List<FigJamChartItem> items;

  _FigJamChartPainter({required this.chartType, required this.items});

  @override
  void paint(Canvas canvas, Size size) {
    if (items.isEmpty) return;
    final maxVal = items.map((e) => e.value).reduce((a, b) => a > b ? a : b).clamp(1.0, double.infinity);

    if (chartType == 'pie') {
      final total = items.fold<double>(0, (s, e) => s + e.value).clamp(1.0, double.infinity);
      final radius = math.min(size.width * 0.34, size.height * 0.44);
      final center = Offset(size.width * 0.34, size.height * 0.5);
      double startAngle = -math.pi / 2;

      for (final item in items) {
        final sweep = (item.value / total) * math.pi * 2;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          startAngle,
          sweep,
          false,
          Paint()
            ..color = Color(item.colorValue)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 22,
        );
        startAngle += sweep;
      }

      // Legend on right
      double ly = 14;
      for (final item in items) {
        final pct = ((item.value / total) * 100).round();
        canvas.drawCircle(Offset(size.width * 0.68, ly + 6), 4.5, Paint()..color = Color(item.colorValue));
        final tp = TextPainter(
          text: TextSpan(
            text: '${item.label} ($pct%)',
            style: const TextStyle(color: Color(0xFFD4D4D4), fontSize: 10.5),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: size.width * 0.3);
        tp.paint(canvas, Offset(size.width * 0.68 + 10, ly));
        ly += 22;
      }
      return;
    }

    if (chartType == 'line') {
      final chartH = size.height - 28;
      final stepX = items.length > 1 ? (size.width - 32) / (items.length - 1) : 0.0;
      final points = <Offset>[];
      for (int i = 0; i < items.length; i++) {
        final x = 16 + i * stepX;
        final y = chartH - (items[i].value / maxVal) * (chartH - 16);
        points.add(Offset(x, y));
      }

      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = Color(items.first.colorValue)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );

      for (int i = 0; i < points.length; i++) {
        canvas.drawCircle(points[i], 4, Paint()..color = Colors.white);
        canvas.drawCircle(
          points[i],
          4,
          Paint()
            ..color = Color(items[i].colorValue)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        final tp = TextPainter(
          text: TextSpan(text: items[i].label, style: const TextStyle(color: Color(0xFF999999), fontSize: 10)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(points[i].dx - tp.width / 2, size.height - 16));
      }
      return;
    }

    // Default: Bar chart
    final chartH = size.height - 28;
    final slotW = size.width / items.length;
    final barW = math.min(36.0, slotW * 0.55);
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final h = (item.value / maxVal) * (chartH - 18);
      final left = i * slotW + (slotW - barW) / 2;
      final top = chartH - h;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(left, top, barW, h), const Radius.circular(5)),
        Paint()..color = Color(item.colorValue),
      );
      final valTp = TextPainter(
        text: TextSpan(text: '${item.value.round()}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      )..layout();
      valTp.paint(canvas, Offset(left + (barW - valTp.width) / 2, top - 15));

      final lblTp = TextPainter(
        text: TextSpan(text: item.label, style: const TextStyle(color: Color(0xFFA3A3A3), fontSize: 10)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: slotW);
      lblTp.paint(canvas, Offset(left + (barW - lblTp.width) / 2, size.height - 16));
    }
  }

  @override
  bool shouldRepaint(covariant _FigJamChartPainter oldDelegate) => true;
}
