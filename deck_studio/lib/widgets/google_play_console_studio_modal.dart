import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../models/deck_model.dart';
import '../utils/ai_agent_service.dart';
import '../utils/flutter_project_parser.dart';
import '../utils/release_notes_service.dart';
import 'store_mockup_screenshot_modal.dart';

class _DrawStroke {
  final List<Offset> points;
  final Color color;
  final double width;
  _DrawStroke(this.points, this.color, this.width);
}

/// Google Play Console All-in-One Asset & Release Notes Studio:
/// 1. App Icon (512x512) with Material Adaptive Keyline Guides + Freehand Draw + AI Design
/// 2. Feature Graphic (1024x500) with Safe Area Guides + Freehand Draw + AI Design
/// 3. Device Mockup Screenshots (Android / iPhone / 7" / 10" Tablets)
/// 4. Multi-Language Tagged Release Notes (`<ko-KR>...</ko-KR>`) from Git Diff + AI
class GooglePlayConsoleStudioModal extends StatefulWidget {
  final DeckSlide activeSlide;
  final String? projectRoot;

  const GooglePlayConsoleStudioModal({
    super.key,
    required this.activeSlide,
    this.projectRoot,
  });

  @override
  State<GooglePlayConsoleStudioModal> createState() => _GooglePlayConsoleStudioModalState();
}

class _GooglePlayConsoleStudioModalState extends State<GooglePlayConsoleStudioModal> {
  int _tabIndex = 0; // 0: 앱아이콘(512), 1: 그래픽(1024x500), 2: 출시노트(다국어)

  // Drawing & Design State (shared canvas controls)
  bool _showGuides = true;
  int _bgIdx = 0;
  Color _brushColor = Colors.white;
  double _brushWidth = 6.0;
  IconData _centerSymbol = Icons.trending_up_rounded;
  final List<_DrawStroke> _iconStrokes = [];
  final List<_DrawStroke> _graphicStrokes = [];
  _DrawStroke? _activeStroke;
  final GlobalKey _assetCaptureKey = GlobalKey();

  final TextEditingController _graphicTitleCtrl = TextEditingController(text: '스마트 평단가 관리 비서');
  final TextEditingController _graphicSubCtrl = TextEditingController(text: '실시간 시뮬레이터 & 포트폴리오 분석');
  final TextEditingController _aiPromptCtrl = TextEditingController();
  bool _isAiGenerating = false;

  // Release Notes State
  BuildDiffSummary? _diffSummary;
  final TextEditingController _releaseNotesCtrl = TextEditingController();
  bool _isLoadingNotes = false;

  String _statusMessage = 'Material 가이드 위에서 직접 그리거나 AI에게 디자인을 요청한 뒤 Play Console 규격 PNG로 저장하세요.';
  String? _lastExportDir;

  final List<(String, List<Color>)> _bgPresets = const [
    ('브랜드 블루', [Color(0xFF0051FF), Color(0xFF7928CA)]),
    ('네온 시안', [Color(0xFF00C6FF), Color(0xFF0072FF)]),
    ('에메랄드', [Color(0xFF059669), Color(0xFF10B981)]),
    ('VIP 골드', [Color(0xFFFF9900), Color(0xFFFF5E62)]),
    ('딥 다크', [Color(0xFF0F141C), Color(0xFF1E293B)]),
    ('로즈 퍼플', [Color(0xFFEC4899), Color(0xFF8B5CF6)]),
  ];

  final List<IconData> _symbols = const [
    Icons.trending_up_rounded,
    Icons.calculate_rounded,
    Icons.auto_awesome_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.rocket_launch_rounded,
    Icons.star_rounded,
    Icons.security_rounded,
    Icons.menu_book_rounded,
    Icons.currency_exchange_rounded,
    Icons.bolt_rounded,
  ];

  @override
  void initState() {
    super.initState();
    _loadReleaseNotesLocal();
  }

  @override
  void dispose() {
    _graphicTitleCtrl.dispose();
    _graphicSubCtrl.dispose();
    _aiPromptCtrl.dispose();
    _releaseNotesCtrl.dispose();
    super.dispose();
  }

  String _resolveProjectRoot() {
    if (widget.projectRoot != null && Directory(widget.projectRoot!).existsSync()) {
      return widget.projectRoot!;
    }
    for (final el in widget.activeSlide.elements) {
      final fp = el.props['sourceFilePath'] as String?;
      if (fp != null && File(fp).existsSync()) {
        return FlutterProjectParser.findProjectRoot(File(fp));
      }
    }
    return Directory.current.path;
  }

  List<_DrawStroke> get _currentStrokes => _tabIndex == 0 ? _iconStrokes : _graphicStrokes;

  Future<void> _exportAssetPng() async {
    final isIcon = _tabIndex == 0;
    final targetW = isIcon ? 512 : 1024;
    final targetH = isIcon ? 512 : 500;
    final fileName = isIcon ? 'app_icon_512x512.png' : 'feature_graphic_1024x500.png';

    // Temporarily hide guide lines during PNG capture so output asset is 100% clean!
    final prevGuides = _showGuides;
    setState(() => _showGuides = false);
    await WidgetsBinding.instance.endOfFrame;
    await Future.delayed(const Duration(milliseconds: 100));

    try {
      final boundary = _assetCaptureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final pixelRatio = (targetW / boundary.size.width).clamp(1.0, 4.0);
      final ui.Image img = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final root = _resolveProjectRoot().replaceAll(r'\', '/');
      final outDir = Directory('$root/google_play_assets');
      if (!outDir.existsSync()) outDir.createSync(recursive: true);

      final outPath = '${outDir.path}/$fileName';
      File(outPath).writeAsBytesSync(byteData.buffer.asUint8List());
      _lastExportDir = outDir.path;

      if (mounted) {
        setState(() {
          _showGuides = prevGuides;
          _statusMessage = '✅ Google Play 규격 (${targetW}x$targetH) 저장 완료: $outPath';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _showGuides = prevGuides;
          _statusMessage = '❌ 저장 오류: $e';
        });
      }
    }
  }

  /// Use Gemini AI to generate/refine icon or feature graphic style, colors, copy & vector strokes!
  Future<void> _generateWithAi() async {
    final prompt = _aiPromptCtrl.text.trim();
    if (prompt.isEmpty) {
      setState(() => _statusMessage = '💡 AI에게 원하는 아이콘/그래픽 스타일을 입력해주세요.');
      return;
    }

    setState(() {
      _isAiGenerating = true;
      _statusMessage = '✨ Gemini AI가 Google Play 규격 아이콘/그래픽 디자인을 생성 중...';
    });

    try {
      final config = AiAgentService.loadConfig();
      final reply = await AiAgentService.sendPrompt(
        config: config,
        systemPrompt:
            '당신은 Google Play 앱 아이콘/피처 그래픽 디자이너입니다. 사용자의 요청에 맞는 테마 인덱스(0~5), 추천 헤드라인, 추천 서브카피를 JSON 형식 {"bgIndex": 0, "headline": "...", "subtitle": "..."} 으로만 짧게 답하세요.',
        history: const [],
        userMessage: prompt,
      );

      final idxMatch = RegExp(r'"bgIndex"\s*:\s*(\d)').firstMatch(reply);
      final headMatch = RegExp(r'"headline"\s*:\s*"([^"]+)"').firstMatch(reply);
      final subMatch = RegExp(r'"subtitle"\s*:\s*"([^"]+)"').firstMatch(reply);

      if (!mounted) return;
      setState(() {
        if (idxMatch != null) {
          _bgIdx = int.parse(idxMatch.group(1)!).clamp(0, _bgPresets.length - 1);
        }
        if (headMatch != null) _graphicTitleCtrl.text = headMatch.group(1)!;
        if (subMatch != null) _graphicSubCtrl.text = subMatch.group(1)!;
        _isAiGenerating = false;
        _statusMessage = '✨ AI 디자인 스타일이 적용되었습니다! 추가로 직접 그리거나 바로 PNG로 저장할 수 있습니다.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isAiGenerating = false;
        _statusMessage = '⚠️ AI 생성 실패 (우측 AI 에이전트 설정에서 Gemini API 키를 확인하세요): $e';
      });
    }
  }

  Future<void> _loadReleaseNotesLocal() async {
    setState(() => _isLoadingNotes = true);
    final root = _resolveProjectRoot();
    final diff = await ReleaseNotesService.extractBuildDiff(root);
    final notes = ReleaseNotesService.generateTaggedReleaseNotesLocal(diff);
    if (!mounted) return;
    setState(() {
      _diffSummary = diff;
      _releaseNotesCtrl.text = notes;
      _isLoadingNotes = false;
    });
  }

  Future<void> _generateReleaseNotesAi() async {
    if (_diffSummary == null) return;
    setState(() {
      _isLoadingNotes = true;
      _statusMessage = '✨ Gemini AI가 지원 언어(${_diffSummary!.supportedPlayTags.join(', ')})별 출시 노트를 번역·생성 중...';
    });
    try {
      final aiNotes = await ReleaseNotesService.generateTaggedReleaseNotesWithAi(_diffSummary!);
      if (!mounted) return;
      setState(() {
        _releaseNotesCtrl.text = aiNotes;
        _isLoadingNotes = false;
        _statusMessage = '✅ AI 다국어 출시 노트 생성 완료! [전체 복사] 버튼으로 Google Play Console에 바로 붙여넣으세요.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingNotes = false;
        _statusMessage = '⚠️ AI 번역 실패 (로컬 출시 노트는 그대로 사용 가능): $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF18181B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF27272A), width: 1.5),
      ),
      child: SizedBox(
        width: 980,
        height: 690,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: Color(0xFF111114),
                borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
                border: Border(bottom: BorderSide(color: Color(0xFF27272A))),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.storefront_rounded, color: Color(0xFF34D399), size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Google Play 콘솔 에셋 & 다국어 출시노트 스튜디오',
                          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '앱 아이콘(512×512) · 그래픽(1024×500) 가이드 드로잉/AI 생성 · 기기별 목업 캡처 · 다국어 태그 출시노트 자동 생성',
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      showDialog(
                        context: context,
                        builder: (_) => StoreMockupScreenshotModal(
                          activeSlide: widget.activeSlide,
                          projectRoot: widget.projectRoot,
                        ),
                      );
                    },
                    icon: const Icon(Icons.devices_rounded, size: 14, color: Color(0xFF22D3EE)),
                    label: const Text('기기별 목업 캡처 (Phone/7"/10")', style: TextStyle(fontSize: 11, color: Color(0xFF22D3EE))),
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF06B6D4))),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8), size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Tabs
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFF141418),
                border: Border(bottom: BorderSide(color: Color(0xFF27272A))),
              ),
              child: Row(
                children: [
                  _buildTab(0, '🎨 앱 아이콘 스튜디오 (512×512)'),
                  const SizedBox(width: 8),
                  _buildTab(1, '🖼️ 그래픽 이미지 (1024×500)'),
                  const SizedBox(width: 8),
                  _buildTab(2, '📝 다국어 출시노트 자동 생성 (<ko-KR>)'),
                ],
              ),
            ),

            // Main Body
            Expanded(
              child: _tabIndex == 2 ? _buildReleaseNotesTab() : _buildAssetDrawingTab(),
            ),

            // Footer Status Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              decoration: const BoxDecoration(
                color: Color(0xFF111114),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(17)),
                border: Border(top: BorderSide(color: Color(0xFF27272A))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _statusMessage,
                      style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_lastExportDir != null)
                    OutlinedButton.icon(
                      onPressed: () => Process.run('explorer', [_lastExportDir!.replaceAll('/', r'\')]),
                      icon: const Icon(Icons.folder_open_rounded, size: 14, color: Color(0xFF10B981)),
                      label: const Text('에셋 폴더 열기', style: TextStyle(fontSize: 11, color: Color(0xFF10B981))),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF10B981))),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(int idx, String label) {
    final active = _tabIndex == idx;
    return GestureDetector(
      onTap: () => setState(() => _tabIndex = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF0052FF) : const Color(0xFF1F2229),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? const Color(0xFF38BDF8) : const Color(0xFF2E333D)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : const Color(0xFF94A3B8),
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildAssetDrawingTab() {
    final isIcon = _tabIndex == 0;
    final canvasW = isIcon ? 360.0 : 512.0;
    final canvasH = isIcon ? 360.0 : 250.0;
    final colors = _bgPresets[_bgIdx].$2;

    return Row(
      children: [
        // Left Interactive Drawing Canvas with Keyline Guide
        Expanded(
          child: Container(
            color: const Color(0xFF0D0E12),
            child: Center(
              child: GestureDetector(
                onPanStart: (details) {
                  setState(() {
                    _activeStroke = _DrawStroke([details.localPosition], _brushColor, _brushWidth);
                    _currentStrokes.add(_activeStroke!);
                  });
                },
                onPanUpdate: (details) {
                  if (_activeStroke == null) return;
                  setState(() => _activeStroke!.points.add(details.localPosition));
                },
                onPanEnd: (_) => _activeStroke = null,
                child: RepaintBoundary(
                  key: _assetCaptureKey,
                  child: Container(
                    width: canvasW,
                    height: canvasH,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: colors,
                      ),
                      borderRadius: BorderRadius.circular(isIcon ? 0 : 0),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 24),
                      ],
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Base Symbol / Graphic Layout
                        if (isIcon)
                          Center(
                            child: Icon(_centerSymbol, color: Colors.white, size: 150),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
                            child: Row(
                              children: [
                                Container(
                                  width: 110,
                                  height: 110,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(26),
                                    border: Border.all(color: Colors.white30, width: 1.5),
                                  ),
                                  child: Icon(_centerSymbol, color: Colors.white, size: 58),
                                ),
                                const SizedBox(width: 24),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _graphicTitleCtrl.text,
                                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                                        maxLines: 2,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _graphicSubCtrl.text,
                                        style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                                        maxLines: 2,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // User Freehand Vector Drawing Layer
                        CustomPaint(
                          painter: _FreehandStrokesPainter(_currentStrokes),
                        ),

                        // Material Adaptive Keyline / Safe-Zone Guide Overlay (excluded on PNG save!)
                        if (_showGuides)
                          IgnorePointer(
                            child: CustomPaint(
                              painter: _GooglePlayGuidePainter(isIcon: isIcon),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Right Drawing & AI Tools
        Container(
          width: 340,
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Color(0xFF18181B),
            border: Border(left: BorderSide(color: Color(0xFF27272A))),
          ),
          child: ListView(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('가이드라인 (Adaptive Safe Zone)', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold)),
                  Switch(
                    value: _showGuides,
                    activeColor: const Color(0xFF38BDF8),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (v) => setState(() => _showGuides = v),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // AI Draw / Modify Prompt
              const Text('✨ AI로 디자인 생성 / 수정 (Gemini)', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _aiPromptCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 11.5),
                      decoration: InputDecoration(
                        hintText: '예: 골드 VIP 금융 앱 아이콘 스타일',
                        hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                        isDense: true,
                        filled: true,
                        fillColor: const Color(0xFF1F2229),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton(
                    onPressed: _isAiGenerating ? null : _generateWithAi,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                    child: Text(_isAiGenerating ? '...' : 'AI 적용', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Background Presets
              const Text('배경 그라데이션', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(_bgPresets.length, (i) {
                  return GestureDetector(
                    onTap: () => setState(() => _bgIdx = i),
                    child: Container(
                      width: 46,
                      height: 26,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: _bgPresets[i].$2),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: _bgIdx == i ? Colors.white : Colors.white24, width: _bgIdx == i ? 2 : 1),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),

              // Center Symbol Picker
              const Text('중앙 심볼 아이콘', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _symbols.map((ic) {
                  final active = _centerSymbol == ic;
                  return GestureDetector(
                    onTap: () => setState(() => _centerSymbol = ic),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFF0052FF) : const Color(0xFF1F2229),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: active ? const Color(0xFF38BDF8) : const Color(0xFF334155)),
                      ),
                      child: Icon(ic, color: Colors.white, size: 18),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Direct Brush Drawing Controls
              const Text('직접 그리기 브러시 (캔버스에 마우스 드래그)', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Row(
                children: [
                  ...[Colors.white, const Color(0xFF00E5FF), const Color(0xFFFFEA00), const Color(0xFFFF0055), Colors.black].map((c) {
                    return GestureDetector(
                      onTap: () => setState(() => _brushColor = c),
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(color: _brushColor == c ? const Color(0xFF38BDF8) : Colors.white30, width: _brushColor == c ? 2.5 : 1),
                        ),
                      ),
                    );
                  }),
                  const Spacer(),
                  IconButton(
                    tooltip: '획 되돌리기',
                    icon: const Icon(Icons.undo_rounded, size: 17, color: Color(0xFFCBD5E1)),
                    onPressed: _currentStrokes.isEmpty ? null : () => setState(() => _currentStrokes.removeLast()),
                  ),
                  IconButton(
                    tooltip: '그림 모두 지우기',
                    icon: const Icon(Icons.delete_sweep_rounded, size: 17, color: Color(0xFFF87171)),
                    onPressed: _currentStrokes.isEmpty ? null : () => setState(() => _currentStrokes.clear()),
                  ),
                ],
              ),
              Slider(
                value: _brushWidth,
                min: 2,
                max: 20,
                activeColor: const Color(0xFF38BDF8),
                onChanged: (v) => setState(() => _brushWidth = v),
              ),

              if (!isIcon) ...[
                TextField(
                  controller: _graphicTitleCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: InputDecoration(
                    labelText: '그래픽 메인 타이틀',
                    labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5),
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFF1F2229),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _graphicSubCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: InputDecoration(
                    labelText: '그래픽 서브 문구',
                    labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5),
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFF1F2229),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
              ],

              ElevatedButton.icon(
                onPressed: _exportAssetPng,
                icon: const Icon(Icons.save_alt_rounded, size: 16),
                label: Text(
                  isIcon ? '앱 아이콘 512×512 PNG 저장' : '그래픽 이미지 1024×500 PNG 저장',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReleaseNotesTab() {
    final tags = _diffSummary?.supportedPlayTags ?? ['ko-KR', 'en-US'];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('감지된 프로젝트 지원 언어:', style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  children: tags
                      .map((t) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFF38BDF8)),
                            ),
                            child: Text('<$t>', style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 10.5, fontFamily: 'monospace', fontWeight: FontWeight.bold)),
                          ))
                      .toList(),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _isLoadingNotes ? null : _loadReleaseNotesLocal,
                icon: const Icon(Icons.refresh_rounded, size: 14),
                label: const Text('Git 변경 다시 분석', style: TextStyle(fontSize: 11)),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Color(0xFF334155))),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _isLoadingNotes ? null : _generateReleaseNotesAi,
                icon: const Icon(Icons.auto_awesome_rounded, size: 14),
                label: const Text('Gemini AI 다국어 번역', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7C3AED), foregroundColor: Colors.white),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _releaseNotesCtrl.text));
                  setState(() => _statusMessage = '📋 Google Play Console 태그 포함 출시 노트 전체 복사 완료! 콘솔에 Ctrl+V 하세요.');
                },
                icon: const Icon(Icons.copy_all_rounded, size: 14),
                label: const Text('전체 복사 (Ctrl+V)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: TextField(
              controller: _releaseNotesCtrl,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 12.5, fontFamily: 'monospace', height: 1.5),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF0A0A0D),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF27272A)),
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FreehandStrokesPainter extends CustomPainter {
  final List<_DrawStroke> strokes;
  _FreehandStrokesPainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      if (s.points.isEmpty) continue;
      final paint = Paint()
        ..color = s.color
        ..strokeWidth = s.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (s.points.length == 1) {
        canvas.drawCircle(s.points.first, s.width / 2, paint..style = PaintingStyle.fill);
      } else {
        final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
        for (int i = 1; i < s.points.length; i++) {
          path.lineTo(s.points[i].dx, s.points[i].dy);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FreehandStrokesPainter oldDelegate) => true;
}

class _GooglePlayGuidePainter extends CustomPainter {
  final bool isIcon;
  _GooglePlayGuidePainter({required this.isIcon});

  @override
  void paint(Canvas canvas, Size size) {
    final guidePaint = Paint()
      ..color = Colors.white.withOpacity(0.42)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final safePaint = Paint()
      ..color = const Color(0xFF00E5FF).withOpacity(0.7)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    // Center crosshairs
    canvas.drawLine(Offset(size.width / 2, 0), Offset(size.width / 2, size.height), guidePaint);
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), guidePaint);

    if (isIcon) {
      // Diagonals
      canvas.drawLine(Offset.zero, Offset(size.width, size.height), guidePaint);
      canvas.drawLine(Offset(size.width, 0), Offset(0, size.height), guidePaint);
      // Google Play Adaptive Icon 66% Safe Zone Circle
      canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width * 0.33, safePaint);
      // Material Rounded Square Keyline (76%)
      final sq = size.width * 0.76;
      final pad = (size.width - sq) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(pad, pad, sq, sq), Radius.circular(size.width * 0.16)),
        guidePaint,
      );
    } else {
      // Feature Graphic 1024x500 Safe Margin Box (10% padding)
      canvas.drawRect(
        Rect.fromLTWH(size.width * 0.08, size.height * 0.12, size.width * 0.84, size.height * 0.76),
        safePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GooglePlayGuidePainter oldDelegate) => false;
}
