import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../models/deck_model.dart';
import '../utils/design_system_sync_service.dart';
import '../utils/version_history_service.dart';

class DesignSystemLibraryModal extends StatefulWidget {
  final PortfolioProject? currentProject;
  final String? projectRoot;
  final ValueChanged<PortfolioProject>? onProjectUpdated;

  const DesignSystemLibraryModal({
    super.key,
    this.currentProject,
    this.projectRoot,
    this.onProjectUpdated,
  });

  @override
  State<DesignSystemLibraryModal> createState() => _DesignSystemLibraryModalState();
}

class _DesignSystemLibraryModalState extends State<DesignSystemLibraryModal> {
  int _tabIndex = 0; // 0: 디자인 토큰, 1: 자동 컴포넌트, 2: 디자인 시스템 전용 히스토리
  DesignTokenSet _tokens = DesignSystemSyncService.activeTokens;
  DesignTokenSet? _baselineTokens;
  final TextEditingController _customPrefixCtrl = TextEditingController();
  final TextEditingController _layerPrefixCtrl = TextEditingController();
  LayerNamingRule _layerRule = DesignSystemSyncService.activeLayerRule;
  Map<String, int> _componentCounts = {};
  Map<String, DeckElement> _masterByPattern = {};
  List<VersionSnapshot> _dsSnapshots = [];
  bool _syncToFlutterCode = true;
  String _statusBanner = '상단 [자동 분석 & 등록] 버튼을 누르면 모든 화면의 동일 컴포넌트를 디자인 시스템에 자동 등록합니다.';

  final List<String> _fontFamilies = [
    'Pretendard',
    'Inter',
    'Roboto',
    'Montserrat',
    'Noto Sans KR',
    'SF Pro Display',
  ];

  @override
  void initState() {
    super.initState();
    _customPrefixCtrl.text = _tokens.namingRule.customPrefix;
    _layerPrefixCtrl.text = _layerRule.customPrefix;
    _loadExistingComponents();
    _refreshSnapshots();
  }

  @override
  void dispose() {
    _customPrefixCtrl.dispose();
    _layerPrefixCtrl.dispose();
    super.dispose();
  }

  void _loadExistingComponents() {
    if (widget.currentProject == null) return;
    final counts = <String, int>{};
    final masters = <String, DeckElement>{};
    for (final slide in widget.currentProject!.slides) {
      for (final el in slide.elements) {
        final pattern = el.props['dsPattern'] as String?;
        if (pattern != null) {
          counts[pattern] = (counts[pattern] ?? 0) + 1;
          if (el.isComponent || !masters.containsKey(pattern)) {
            masters[pattern] = el;
          }
        }
      }
    }
    _componentCounts = counts;
    _masterByPattern = masters;
  }

  void _refreshSnapshots() {
    setState(() {
      _dsSnapshots = DesignSystemSyncService.listDesignSystemSnapshots(
        projectRoot: widget.projectRoot,
      );
    });
  }

  void _runAutoExtract() {
    if (widget.currentProject == null) return;
    final res = DesignSystemSyncService.autoExtractAndRegister(
      widget.currentProject!,
      projectRoot: widget.projectRoot,
    );
    setState(() {
      res.tokens.namingRule = _tokens.namingRule;
      _tokens = res.tokens;
      DesignSystemSyncService.activeTokens = _tokens;
      _baselineTokens = DesignTokenSet.fromJson(res.tokens.toJson());
      _loadExistingComponents();
      _componentCounts = res.categoryCounts;
      _statusBanner =
          '⚡ 자동 등록 완료! 마스터 컴포넌트 ${res.masterComponentsCount}종 등록 · 인스턴스 ${res.linkedInstancesCount}개 자동 연결됨 (원본 렌더링 100% 유지)';
    });
    widget.onProjectUpdated?.call(widget.currentProject!);
  }

  void _applyTokensGlobally() {
    if (widget.currentProject == null) return;
    DesignSystemSyncService.activeTokens = _tokens;
    final res = DesignSystemSyncService.applyTokensToProject(
      project: widget.currentProject!,
      tokens: _tokens,
      baselineTokens: _baselineTokens,
      projectRoot: widget.projectRoot,
      syncToFlutterCode: _syncToFlutterCode,
    );
    _baselineTokens = DesignTokenSet.fromJson(_tokens.toJson());
    _refreshSnapshots();
    widget.onProjectUpdated?.call(widget.currentProject!);

    setState(() {
      _statusBanner =
          '✅ 일괄 적용 완료! ${res.updatedElementsCount}개 요소 업데이트 (개별 오버라이드 ${res.skippedOverridesCount}개 보호 · 원본 코드 ${res.syncedSourceFilesCount}개 동기화 · 전용 히스토리 백업됨)';
    });
  }

  void _restoreDsSnapshot(VersionSnapshot snap) {
    final restored = DesignSystemSyncService.restoreDesignSystemSnapshot(snap);
    final proj = restored['project'] as PortfolioProject?;
    final tok = restored['tokens'] as DesignTokenSet?;
    if (tok != null) {
      setState(() => _tokens = tok);
    }
    if (proj != null) {
      widget.onProjectUpdated?.call(proj);
    }
    setState(() {
      _statusBanner = '⏪ [${snap.label}] 디자인 시스템 버전으로 원복되었습니다!';
    });
  }

  void _openFigmaImportDialog() {
    final jsonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF18181B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF334155)),
        ),
        title: const Row(
          children: [
            Icon(Icons.download_rounded, color: Color(0xFF10B981), size: 20),
            SizedBox(width: 8),
            Text('Figma 디자인 시스템 가져오기 (JSON)', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Figma Variables (W3C DTCG JSON) 또는 Tokens Studio JSON 파일을 불러오거나 아래에 직접 붙여넣으세요.',
                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await FilePicker.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['json'],
                    dialogTitle: 'Figma 디자인 토큰 JSON 파일 선택',
                  );
                  if (picked.isNotEmpty && picked.first.path != null) {
                    jsonCtrl.text = File(picked.first.path!).readAsStringSync();
                  }
                },
                icon: const Icon(Icons.folder_open_rounded, size: 15, color: Color(0xFF38BDF8)),
                label: const Text('PC에서 .json 파일 선택하여 불러오기', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 12)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF38BDF8))),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: jsonCtrl,
                maxLines: 9,
                style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 11.5, fontFamily: 'monospace'),
                decoration: InputDecoration(
                  hintText: '{\n  "color/brand/primary": { "\$value": "#FF3B30", "\$type": "color" },\n  "radius/card": { "\$value": "20px", "\$type": "dimension" }\n}',
                  hintStyle: const TextStyle(color: Color(0xFF475569), fontSize: 11),
                  filled: true,
                  fillColor: const Color(0xFF0F172A),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소', style: TextStyle(color: Color(0xFF94A3B8)))),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white),
            icon: const Icon(Icons.check_rounded, size: 16),
            label: const Text('가져와서 적용'),
            onPressed: () {
              try {
                final count = DesignSystemSyncService.importFromFigmaJson(jsonCtrl.text, _tokens);
                setState(() {
                  _baselineTokens = null; // allow full application of newly imported Figma system
                  _statusBanner = '📥 Figma 디자인 시스템에서 총 $count개 토큰을 성공적으로 가져왔습니다! ([전체 화면에 토큰 일괄 적용]을 누르면 즉시 반영됩니다)';
                });
                Navigator.pop(ctx);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('JSON 파싱 오류: $e'), backgroundColor: const Color(0xFFEF4444)),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  void _openCustomTokenEditorDialog({CustomDesignToken? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? 'color/status/warning');
    final valCtrl = TextEditingController(text: existing?.value ?? '#F59E0B');
    String selectedType = existing?.type ?? 'color';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF18181B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF334155)),
          ),
          title: Text(
            existing == null ? '+ 새 디자인 토큰 추가' : '✏ 디자인 토큰 수정',
            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'monospace'),
                  decoration: InputDecoration(
                    labelText: '토큰 이름 (예: color/status/error, spacing/xl)',
                    labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                    filled: true,
                    fillColor: const Color(0xFF1F2229),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: ['color', 'dimension', 'fontFamily', 'string'].contains(selectedType) ? selectedType : 'string',
                  dropdownColor: const Color(0xFF1F2229),
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: InputDecoration(
                    labelText: '토큰 타입',
                    labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                    filled: true,
                    fillColor: const Color(0xFF1F2229),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'color', child: Text('color (색상 HEX)')),
                    DropdownMenuItem(value: 'dimension', child: Text('dimension (크기/라운딩/간격 px)')),
                    DropdownMenuItem(value: 'fontFamily', child: Text('fontFamily (폰트 패밀리)')),
                    DropdownMenuItem(value: 'string', child: Text('string (기타 텍스트)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: valCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'monospace'),
                  decoration: InputDecoration(
                    labelText: '토큰 값 (예: #FF3B30, 24px, Pretendard)',
                    labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                    filled: true,
                    fillColor: const Color(0xFF1F2229),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소', style: TextStyle(color: Color(0xFF94A3B8)))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0052FF), foregroundColor: Colors.white),
              onPressed: () {
                final n = nameCtrl.text.trim();
                final v = valCtrl.text.trim();
                if (n.isEmpty || v.isEmpty) return;
                setState(() {
                  if (existing != null) {
                    existing.name = n;
                    existing.type = selectedType;
                    existing.value = v;
                  } else {
                    _tokens.customTokens.add(
                      CustomDesignToken(
                        id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
                        name: n,
                        type: selectedType,
                        value: v,
                      ),
                    );
                  }
                  DesignSystemSyncService.activeTokens = _tokens;
                });
                Navigator.pop(ctx);
              },
              child: Text(existing == null ? '추가' : '저장'),
            ),
          ],
        ),
      ),
    );
  }

  void _pickColor(String title, Color current, ValueChanged<Color> onPicked) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF18181B),
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: current,
            onColorChanged: onPicked,
            enableAlpha: false,
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('완료'),
          ),
        ],
      ),
    );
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
        width: 820,
        height: 640,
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
                      color: const Color(0xFF7C3AED).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.tune_rounded, color: Color(0xFFA78BFA), size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '디자인 시스템 · 토큰 & 자동 컴포넌트 허브 (Variables)',
                          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '동일 구조 컴포넌트를 원클릭 등록하고 색상·폰트·크기·라운딩·패딩을 일관되게 일괄 변경 및 전용 히스토리로 원복합니다.',
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: widget.currentProject == null ? null : _runAutoExtract,
                    icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                    label: const Text('자동 분석 & 컴포넌트 일괄 등록', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8), size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Status Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              color: const Color(0xFF141821),
              child: Text(
                _statusBanner,
                style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11.5, fontWeight: FontWeight.w600),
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
                  _buildTab(0, '🎨 디자인 토큰 (Colors / Type / Spacing)'),
                  const SizedBox(width: 8),
                  _buildTab(1, '🧩 등록된 컴포넌트 (${_componentCounts.length}종)'),
                  const SizedBox(width: 8),
                  _buildTab(2, '🕒 디자인 시스템 히스토리 (${_dsSnapshots.length})'),
                ],
              ),
            ),

            // Tab Body
            Expanded(
              child: _tabIndex == 0
                  ? _buildTokensTab()
                  : (_tabIndex == 1 ? _buildComponentsTab() : _buildHistoryTab()),
            ),

            // Footer
            if (_tabIndex == 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFF111114),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(17)),
                  border: Border(top: BorderSide(color: Color(0xFF27272A))),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Checkbox(
                          value: _syncToFlutterCode,
                          activeColor: const Color(0xFF10B981),
                          onChanged: (v) => setState(() => _syncToFlutterCode = v ?? true),
                        ),
                        const Text(
                          '원본 Flutter 코드(app_colors.dart / .dart)에도 토큰 변경 사항 동시 반영',
                          style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 11.5),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: widget.currentProject == null ? null : _applyTokensGlobally,
                      icon: const Icon(Icons.bolt_rounded, size: 16),
                      label: const Text('전체 화면에 토큰 일괄 적용 (자동 백업)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      ),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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

  Widget _buildTokensTab() {
    final r = _tokens.namingRule;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // 0. Company / Global Figma Token Naming Convention Selector
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF141821),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.business_rounded, color: Color(0xFF38BDF8), size: 16),
                      SizedBox(width: 6),
                      Text(
                        '회사별 Figma 토큰 네이밍 규칙 프리셋 (AI 에이전트 자동 연동)',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: _openFigmaImportDialog,
                        icon: const Icon(Icons.download_rounded, size: 13),
                        label: const Text('Figma JSON 가져오기', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton.icon(
                        onPressed: () {
                          final jsonStr = DesignSystemSyncService.exportW3cTokensJson(_tokens);
                          Clipboard.setData(ClipboardData(text: jsonStr));
                          setState(() => _statusBanner = '📋 W3C / Figma Variables JSON 복사 완료! (Tokens Studio에 바로 붙여넣기 가능)');
                        },
                        icon: const Icon(Icons.data_object_rounded, size: 13, color: Color(0xFF38BDF8)),
                        label: const Text('Figma JSON 복사', style: TextStyle(fontSize: 10.5, color: Color(0xFF38BDF8))),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF38BDF8)),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton.icon(
                        onPressed: () {
                          final dartStr = DesignSystemSyncService.exportFlutterTokensDart(_tokens);
                          Clipboard.setData(ClipboardData(text: dartStr));
                          setState(() => _statusBanner = '📋 Flutter AppDesignTokens Dart 코드 복사 완료!');
                        },
                        icon: const Icon(Icons.code_rounded, size: 13, color: Color(0xFFA78BFA)),
                        label: const Text('Flutter 코드 복사', style: TextStyle(fontSize: 10.5, color: Color(0xFFA78BFA))),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFA78BFA)),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<TokenNamingPreset>(
                      value: r.preset,
                      dropdownColor: const Color(0xFF1F2229),
                      style: const TextStyle(color: Colors.white, fontSize: 11.5),
                      decoration: InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: const Color(0xFF1F2229),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      items: TokenNamingPreset.values
                          .map((p) => DropdownMenuItem(value: p, child: Text(p.displayName)))
                          .toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() {
                          r.preset = val;
                          DesignSystemSyncService.activeTokens = _tokens;
                          _statusBanner = '🏢 [${val.displayName}] 규칙으로 전체 토큰 네이밍 & AI 컨텍스트가 전환되었습니다!';
                        });
                      },
                    ),
                  ),
                  if (r.preset == TokenNamingPreset.custom) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _customPrefixCtrl,
                        style: const TextStyle(color: Colors.white, fontSize: 11.5, fontFamily: 'monospace'),
                        decoration: InputDecoration(
                          labelText: '회사 접두사 (Prefix)',
                          labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
                          isDense: true,
                          filled: true,
                          fillColor: const Color(0xFF1F2229),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onChanged: (v) {
                          setState(() {
                            r.customPrefix = v;
                            DesignSystemSyncService.activeTokens = _tokens;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    DropdownButton<String>(
                      value: ['/', '.', '-'].contains(r.separator) ? r.separator : '/',
                      dropdownColor: const Color(0xFF1F2229),
                      style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 12, fontWeight: FontWeight.bold),
                      items: const [
                        DropdownMenuItem(value: '/', child: Text(' / ')),
                        DropdownMenuItem(value: '.', child: Text(' . ')),
                        DropdownMenuItem(value: '-', child: Text(' - ')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            r.separator = v;
                            DesignSystemSyncService.activeTokens = _tokens;
                          });
                        }
                      },
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        const Text('1. 브랜드 & 서피스 컬러 토큰 (Color Tokens)', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _buildColorTokenChip(r.formatToken('color', 'brand', 'primary'), _tokens.primaryColor, (c) => setState(() => _tokens.primaryColor = c)),
            _buildColorTokenChip(r.formatToken('color', 'brand', 'accent'), _tokens.accentColor, (c) => setState(() => _tokens.accentColor = c)),
            _buildColorTokenChip(r.formatToken('color', 'surface', 'card'), _tokens.surfaceColor, (c) => setState(() => _tokens.surfaceColor = c)),
            _buildColorTokenChip(r.formatToken('color', 'bg', 'background'), _tokens.backgroundColor, (c) => setState(() => _tokens.backgroundColor = c)),
            _buildColorTokenChip(r.formatToken('color', 'text', 'primary'), _tokens.textPrimaryColor, (c) => setState(() => _tokens.textPrimaryColor = c)),
          ],
        ),
        const SizedBox(height: 20),

        const Text('2. 타이포그래피 토큰 (Typography Tokens)', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _fontFamilies.contains(_tokens.fontFamily) ? _tokens.fontFamily : _fontFamilies.first,
                dropdownColor: const Color(0xFF1F2229),
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: InputDecoration(
                  labelText: r.formatToken('typography', 'font', 'family'),
                  labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5),
                  filled: true,
                  fillColor: const Color(0xFF1F2229),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                items: _fontFamilies.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _tokens.fontFamily = v);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSliderToken(r.formatToken('typography', 'size', 'headline'), _tokens.headingFontSize, 14, 36, (v) => setState(() => _tokens.headingFontSize = v)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSliderToken(r.formatToken('typography', 'size', 'body'), _tokens.bodyFontSize, 10, 22, (v) => setState(() => _tokens.bodyFontSize = v)),
            ),
          ],
        ),
        const SizedBox(height: 20),

        const Text('3. 모서리 라운딩 & 여백 토큰 (Radius & Spacing Tokens)', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildSliderToken(r.formatToken('radius', 'shape', 'card'), _tokens.cardBorderRadius, 0, 32, (v) => setState(() => _tokens.cardBorderRadius = v)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSliderToken(r.formatToken('radius', 'shape', 'button'), _tokens.buttonBorderRadius, 0, 32, (v) => setState(() => _tokens.buttonBorderRadius = v)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildSliderToken(r.formatToken('spacing', 'padding', 'md'), _tokens.basePadding, 4, 32, (v) => setState(() => _tokens.basePadding = v)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSliderToken(r.formatToken('spacing', 'gap', 'md'), _tokens.autoLayoutSpacing, 4, 32, (v) => setState(() => _tokens.autoLayoutSpacing = v)),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // 4. Custom & Imported Figma Tokens CRUD (Add / Edit / Delete)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '4. Figma 가져오기 & 커스텀 토큰 (${_tokens.customTokens.length}개)',
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800),
            ),
            ElevatedButton.icon(
              onPressed: () => _openCustomTokenEditorDialog(),
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text('새 토큰 추가', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0052FF),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_tokens.customTokens.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1F2229),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF2E333D)),
            ),
            child: const Text(
              '상단 [Figma JSON 가져오기]로 피그마 디자인 시스템을 불러오거나, [+ 새 토큰 추가]로 커스텀 토큰을 자유롭게 추가·수정·삭제할 수 있습니다.',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
            ),
          )
        else
          ..._tokens.customTokens.map((ct) {
            Color? swatch;
            final hexClean = ct.value.replaceFirst('#', '');
            if (RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hexClean)) {
              swatch = Color(int.parse('FF$hexClean', radix: 16));
            }
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF1F2229),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF2E333D)),
              ),
              child: Row(
                children: [
                  if (swatch != null)
                    Container(
                      width: 22,
                      height: 22,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: swatch,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: Colors.white24),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(ct.type, style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 9.5, fontFamily: 'monospace')),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ct.name, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
                        Text(ct.value, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5, fontFamily: 'monospace')),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '토큰 수정',
                    icon: const Icon(Icons.edit_rounded, size: 16, color: Color(0xFF60A5FA)),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openCustomTokenEditorDialog(existing: ct),
                  ),
                  IconButton(
                    tooltip: '토큰 삭제',
                    icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFF87171)),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      setState(() {
                        _tokens.customTokens.removeWhere((t) => t.id == ct.id);
                        DesignSystemSyncService.activeTokens = _tokens;
                      });
                    },
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildColorTokenChip(String label, Color color, ValueChanged<Color> onPicked) {
    final hex = '#${color.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
    return GestureDetector(
      onTap: () => _pickColor(label, color, onPicked),
      child: Container(
        width: 146,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF1F2229),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF2E333D)),
        ),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white24),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                  Text(hex, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontFamily: 'monospace')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliderToken(String label, double value, double min, double max, ValueChanged<double> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2229),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF2E333D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11, fontWeight: FontWeight.w600)),
              Text('${value.toStringAsFixed(0)} px', style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.w800, fontFamily: 'monospace')),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: const Color(0xFF0052FF),
            inactiveColor: const Color(0xFF334155),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildComponentsTab() {
    final entries = _componentCounts.entries.toList();

    return Column(
      children: [
        // Layer & Component Naming Convention Bar
        Container(
          margin: const EdgeInsets.fromLTRB(20, 14, 20, 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF141821),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.drive_file_rename_outline_rounded, color: Color(0xFFA78BFA), size: 16),
                      SizedBox(width: 6),
                      Text(
                        '레이어 & 컴포넌트 네이밍 규칙 (기본 / 커스텀)',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: widget.currentProject == null
                        ? null
                        : () {
                            final count = DesignSystemSyncService.applyLayerNamingRuleToProject(
                              widget.currentProject!,
                              _layerRule,
                            );
                            widget.onProjectUpdated?.call(widget.currentProject!);
                            setState(() {
                              _statusBanner = '🏷️ 전체 레이어 $count개 이름이 [${_layerRule.preset.displayName}] 규칙으로 일괄 정리되었습니다!';
                            });
                          },
                    icon: const Icon(Icons.auto_fix_high_rounded, size: 14),
                    label: const Text('전체 레이어 이름 일괄 정리', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<LayerNamingPreset>(
                      value: _layerRule.preset,
                      dropdownColor: const Color(0xFF1F2229),
                      style: const TextStyle(color: Colors.white, fontSize: 11.5),
                      decoration: InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: const Color(0xFF1F2229),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      items: LayerNamingPreset.values
                          .map((p) => DropdownMenuItem(value: p, child: Text(p.displayName)))
                          .toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _layerRule.preset = v;
                          DesignSystemSyncService.activeLayerRule = _layerRule;
                        });
                      },
                    ),
                  ),
                  if (_layerRule.preset == LayerNamingPreset.custom) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _layerPrefixCtrl,
                        style: const TextStyle(color: Colors.white, fontSize: 11.5, fontFamily: 'monospace'),
                        decoration: InputDecoration(
                          labelText: '레이어 접두사',
                          labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
                          isDense: true,
                          filled: true,
                          fillColor: const Color(0xFF1F2229),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onChanged: (v) {
                          setState(() {
                            _layerRule.customPrefix = v;
                            DesignSystemSyncService.activeLayerRule = _layerRule;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    DropdownButton<String>(
                      value: ['/', '.', '-', '__'].contains(_layerRule.separator) ? _layerRule.separator : '/',
                      dropdownColor: const Color(0xFF1F2229),
                      style: const TextStyle(color: Color(0xFFA78BFA), fontSize: 12, fontWeight: FontWeight.bold),
                      items: const [
                        DropdownMenuItem(value: '/', child: Text(' / ')),
                        DropdownMenuItem(value: '.', child: Text(' . ')),
                        DropdownMenuItem(value: '-', child: Text(' - ')),
                        DropdownMenuItem(value: '__', child: Text(' __ ')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _layerRule.separator = v;
                            DesignSystemSyncService.activeLayerRule = _layerRule;
                          });
                        }
                      },
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),

        Expanded(
          child: entries.isEmpty
              ? const Center(
                  child: Text(
                    '상단 [자동 분석 & 컴포넌트 일괄 등록] 버튼을 누르면\n동일 구조의 버튼·카드·타이틀·앱바가 자동으로 컴포넌트화되어\n개별적으로 Figma에 복사/붙여넣기(Ctrl+V)할 수 있습니다.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5, height: 1.5),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: entries.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final e = entries[idx];
                    final master = _masterByPattern[e.key];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F2229),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.45)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded, color: Color(0xFFA78BFA), size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.key, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
                                Text(
                                  '마스터 1개 + 인스턴스 ${(e.value - 1).clamp(0, 999)}개 · Figma 붙여넣기(Ctrl+V) 즉시 컴포넌트화',
                                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          if (master != null) ...[
                            ElevatedButton.icon(
                              onPressed: () {
                                final svg = DesignSystemSyncService.exportComponentToFigmaSvg(master, rule: _layerRule);
                                Clipboard.setData(ClipboardData(text: svg));
                                setState(() => _statusBanner = '🎨 [${e.key}] Figma SVG 복사 완료! Figma 캔버스에서 Ctrl+V 후 Ctrl+Alt+K를 누르면 즉시 컴포넌트가 생성됩니다.');
                              },
                              icon: const Icon(Icons.content_copy_rounded, size: 13),
                              label: const Text('Figma 복사 (Ctrl+V)', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0052FF),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                            const SizedBox(width: 6),
                            OutlinedButton.icon(
                              onPressed: () {
                                final js = DesignSystemSyncService.exportComponentToFigmaPluginScript(master, rule: _layerRule);
                                Clipboard.setData(ClipboardData(text: js));
                                setState(() => _statusBanner = '⚡ [${e.key}] Figma createComponent() 플러그인 스크립트 복사 완료!');
                              },
                              icon: const Icon(Icons.bolt_rounded, size: 13, color: Color(0xFF38BDF8)),
                              label: const Text('스크립트', style: TextStyle(fontSize: 10.5, color: Color(0xFF38BDF8))),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF38BDF8)),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab() {
    if (_dsSnapshots.isEmpty) {
      return const Center(
        child: Text(
          '아직 디자인 시스템 전용 히스토리가 없습니다.\n토큰을 일괄 적용할 때마다 일반 화면 히스토리와 별도로 자동 백업됩니다.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5, height: 1.5),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: _dsSnapshots.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final snap = _dsSnapshots[idx];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF1F2229),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF2E333D)),
          ),
          child: Row(
            children: [
              const Icon(Icons.history_rounded, color: Color(0xFF60A5FA), size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(snap.label, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(snap.summary, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _restoreDsSnapshot(snap),
                icon: const Icon(Icons.restore_rounded, size: 15),
                label: const Text('이 토큰 버전으로 원복', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF60A5FA),
                  side: const BorderSide(color: Color(0xFF3B82F6)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
