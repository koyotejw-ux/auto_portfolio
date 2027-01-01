import 'dart:io';
import 'package:flutter/material.dart';
import '../models/deck_model.dart';
import '../utils/ai_agent_service.dart';
import '../utils/flutter_hot_reload_service.dart';
import '../utils/flutter_project_parser.dart';
import '../utils/version_history_service.dart';

class AiAgentPanel extends StatefulWidget {
  final PortfolioProject currentProject;
  final DeckSlide activeSlide;
  final DeckElement? selectedElement;
  final String? projectRoot;
  final Future<void> Function() onRefreshLiveScreen;

  const AiAgentPanel({
    super.key,
    required this.currentProject,
    required this.activeSlide,
    required this.selectedElement,
    this.projectRoot,
    required this.onRefreshLiveScreen,
  });

  @override
  State<AiAgentPanel> createState() => _AiAgentPanelState();
}

class _AiAgentPanelState extends State<AiAgentPanel> {
  late AiAgentConfig _config;
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final List<AiChatMessage> _messages = [];
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _config = AiAgentService.loadConfig();
    _messages.add(
      AiChatMessage(
        role: 'assistant',
        content:
            '안녕하세요! DeckStudio 내장 AI 에이전트입니다.\n현재 열린 화면의 원본 Flutter 코드를 읽고 UI 수정·디자인 개선·버튼 기능 연결까지 바로 적용할 수 있습니다.\n(수정 전 자동으로 로컬 히스토리에 백업되니 안심하고 지시해 주세요!)',
      ),
    );
  }

  String? _findActiveSourceFilePath() {
    if (widget.selectedElement != null) {
      final fp = widget.selectedElement!.props['sourceFilePath'] as String?;
      if (fp != null && File(fp).existsSync()) return fp;
    }
    for (final el in widget.activeSlide.elements) {
      final fp = el.props['sourceFilePath'] as String?;
      if (fp != null && File(fp).existsSync()) return fp;
    }
    return null;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage([String? presetPrompt]) async {
    final text = (presetPrompt ?? _inputCtrl.text).trim();
    if (text.isEmpty || _isSending) return;
    if (presetPrompt == null) _inputCtrl.clear();

    setState(() {
      _messages.add(AiChatMessage(role: 'user', content: text));
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final sourcePath = _findActiveSourceFilePath();
      final sourceCode = (sourcePath != null && File(sourcePath).existsSync())
          ? File(sourcePath).readAsStringSync()
          : null;

      String? selectedSummary;
      if (widget.selectedElement != null) {
        final e = widget.selectedElement!;
        selectedSummary =
            '${e.name} (type: ${e.type.name}, title: "${e.props['title'] ?? ''}", x:${e.x.round()}, y:${e.y.round()}, w:${e.width.round()}, h:${e.height.round()}, anchor:${e.horizontalAnchor.name}/${e.verticalAnchor.name})';
      }

      final rootForAi = widget.projectRoot ??
          (sourcePath != null ? FlutterProjectParser.findProjectRoot(File(sourcePath)) : null);
      final visualDiff = AiAgentService.buildVisualDiffManifest(widget.activeSlide);
      final projectFiles = (rootForAi != null && Directory(rootForAi).existsSync())
          ? AiAgentService.listProjectSourceFiles(rootForAi)
          : const <String>[];

      final systemPrompt = AiAgentService.buildSystemPrompt(
        sourceFilePath: sourcePath,
        sourceCode: sourceCode,
        selectedElementSummary: selectedSummary,
        visualDiffManifest: visualDiff,
        projectFiles: projectFiles,
      );

      final reply = await AiAgentService.sendPrompt(
        config: _config,
        systemPrompt: systemPrompt,
        history: _messages.sublist(0, _messages.length - 1),
        userMessage: text,
        workingDirectory: rootForAi,
      );

      final patches = AiAgentService.extractFilePatches(reply);
      final dartCode = AiAgentService.extractDartCodeBlock(reply);
      final assistantMsg = AiChatMessage(
        role: 'assistant',
        content: reply,
        extractedDartCode: dartCode,
        extractedPatches: patches,
      );

      if (!mounted) return;
      setState(() {
        _messages.add(assistantMsg);
        _isSending = false;
      });
      _scrollToBottom();

      // If auto-apply is enabled, apply multi-file patches or full Dart code + verify automatically!
      if (_config.autoApplyCode && patches.isNotEmpty && rootForAi != null) {
        await _applyPatchesAndVerify(assistantMsg, rootForAi, autoSelfHeal: true);
      } else if (_config.autoApplyCode && dartCode != null && sourcePath != null) {
        await _applyCodeToSource(assistantMsg, sourcePath, autoSelfHeal: true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          AiChatMessage(
            role: 'assistant',
            content: '⚠️ AI 요청 오류:\n$e',
          ),
        );
        _isSending = false;
      });
      _scrollToBottom();
    }
  }

  Future<void> _applyPatchesAndVerify(
    AiChatMessage msg,
    String projectRoot, {
    bool autoSelfHeal = false,
  }) async {
    if (msg.extractedPatches.isEmpty) return;

    // 1. Backup every target file before applying multi-file patches
    final normRoot = projectRoot.replaceAll(r'\', '/').replaceAll(RegExp(r'/+$'), '');
    final toBackup = msg.extractedPatches
        .map((p) => '$normRoot/${p.relativePath.replaceAll(r'\', '/').replaceFirst(RegExp(r'^/+'), '')}')
        .where((p) => File(p).existsSync())
        .toSet()
        .toList();

    if (toBackup.isNotEmpty) {
      VersionHistoryService.createSnapshot(
        project: widget.currentProject,
        projectRoot: projectRoot,
        label: 'AI 멀티파일 패치 전 자동 백업',
        summary: '${toBackup.length}개 파일 멀티패치 전 자동 보존',
        filesToBackup: toBackup,
      );
    }

    // 2. Apply patches
    final res = AiAgentService.applyFilePatches(projectRoot: projectRoot, patches: msg.extractedPatches);
    if (!mounted) return;
    setState(() => msg.isApplied = res.hasChanges);

    // 3. Verify with flutter analyze / tsc
    final verify = await AiAgentService.runProjectVerification(projectRoot);
    if (!mounted) return;
    setState(() => msg.verificationResult = verify);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.failedReasons.isEmpty
              ? '✨ ${res.appliedFiles.length}개 파일 패치 적용 완료! ${verify.summary}'
              : '⚠️ ${res.appliedFiles.length}개 적용 / ${res.failedReasons.length}개 실패 (${res.failedReasons.first})',
        ),
        backgroundColor: verify.passed ? const Color(0xFF10B981) : Colors.orange,
        duration: const Duration(seconds: 4),
      ),
    );

    if (res.hasChanges) {
      FlutterHotReloadService.instance.hotReload();
      await widget.onRefreshLiveScreen();
    }

    if (!verify.passed && autoSelfHeal && mounted) {
      await _sendMessage(
        '방금 적용한 코드에서 `${verify.toolName}` 오류가 발생했습니다. 아래 오류 로그를 보고 멀티파일 패치로 즉시 수정해줘:\n\n${verify.rawOutput}',
      );
    }
  }

  Future<void> _applyCodeToSource(
    AiChatMessage msg,
    String sourceFilePath, {
    bool autoSelfHeal = false,
  }) async {
    final code = msg.extractedDartCode;
    if (code == null || !File(sourceFilePath).existsSync()) return;

    final root = widget.projectRoot ?? FlutterProjectParser.findProjectRoot(File(sourceFilePath));

    // 1. Auto-backup current file into local Version History before AI edits it!
    VersionHistoryService.createSnapshot(
      project: widget.currentProject,
      projectRoot: root,
      label: 'AI (${_config.provider.name}) 적용 전 자동 백업',
      summary: 'AI 에이전트가 ${File(sourceFilePath).uri.pathSegments.last} 수정 전 자동 보존',
      filesToBackup: [sourceFilePath],
    );

    // 2. Write AI-generated Flutter code directly to original Dart file
    File(sourceFilePath).writeAsStringSync(code);

    setState(() => msg.isApplied = true);

    // 3. Auto-verify via flutter analyze / tsc
    final verify = await AiAgentService.runProjectVerification(root);
    if (!mounted) return;
    setState(() => msg.verificationResult = verify);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '✨ ${File(sourceFilePath).uri.pathSegments.last} 적용 완료! ${verify.summary}',
        ),
        backgroundColor: verify.passed ? const Color(0xFF10B981) : Colors.orange,
        duration: const Duration(seconds: 3),
      ),
    );

    // 4. Trigger live Hot Reload (if running) + screen re-capture so user immediately sees the real updated UI!
    FlutterHotReloadService.instance.hotReload();
    await widget.onRefreshLiveScreen();

    if (!verify.passed && autoSelfHeal && mounted) {
      await _sendMessage(
        '방금 적용한 코드에서 `${verify.toolName}` 오류가 발생했습니다. 아래 오류를 수정한 패치를 작성해줘:\n\n${verify.rawOutput}',
      );
    }
  }

  void _openSettingsDialog() {
    final geminiKeyCtrl = TextEditingController(text: _config.geminiApiKey);
    final claudeKeyCtrl = TextEditingController(text: _config.claudeApiKey);
    final openaiKeyCtrl = TextEditingController(text: _config.openaiApiKey);
    String selectedGeminiModel = _config.geminiModel;
    bool autoApply = _config.autoApplyCode;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF18181B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF2E333D)),
          ),
          title: const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: Color(0xFF38BDF8), size: 20),
              SizedBox(width: 8),
              Text('AI 에이전트 연동 설정 (Gemini / Claude / ChatGPT)', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // One-Click Browser Login Section
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0C8CE9).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF0C8CE9).withValues(alpha: 0.45)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '원클릭 브라우저 로그인 (API 키 없이 바로 연동)',
                          style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11.5, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ElevatedButton.icon(
                              icon: const Icon(Icons.login_rounded, size: 14),
                              label: const Text('Google (Gemini) 로그인', style: TextStyle(fontSize: 11)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0C8CE9),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              ),
                              onPressed: () async {
                                setState(() => _config.provider = AiProvider.geminiCli);
                                AiAgentService.saveConfig(_config);
                                final msg = await AiAgentService.launchOneClickLogin(AiProvider.geminiCli);
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: const Color(0xFF0C8CE9)));
                              },
                            ),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.login_rounded, size: 14),
                              label: const Text('Claude 로그인', style: TextStyle(fontSize: 11)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF9747FF),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              ),
                              onPressed: () async {
                                setState(() => _config.provider = AiProvider.claudeCli);
                                AiAgentService.saveConfig(_config);
                                final msg = await AiAgentService.launchOneClickLogin(AiProvider.claudeCli);
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: const Color(0xFF9747FF)));
                              },
                            ),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.vpn_key_outlined, size: 14, color: Color(0xFF34D399)),
                              label: const Text('Gemini 무료 키 발급', style: TextStyle(fontSize: 11, color: Colors.white)),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF334155)),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              ),
                              onPressed: () async {
                                final msg = await AiAgentService.launchOneClickLogin(AiProvider.geminiApi);
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Text('Gemini 모델 선택', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: ['gemini-2.5-flash', 'gemini-2.5-pro', 'gemini-2.0-flash'].contains(selectedGeminiModel)
                        ? selectedGeminiModel
                        : 'gemini-2.5-flash',
                    dropdownColor: const Color(0xFF1F2229),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xFF1F2229),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'gemini-2.5-flash', child: Text('gemini-2.5-flash (빠름 · UI/코드 추천)')),
                      DropdownMenuItem(value: 'gemini-2.5-pro', child: Text('gemini-2.5-pro (고성능 복잡한 아키텍처)')),
                      DropdownMenuItem(value: 'gemini-2.0-flash', child: Text('gemini-2.0-flash (경량 고속)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => selectedGeminiModel = v);
                    },
                  ),
                  const SizedBox(height: 14),
                  _buildKeyField('Gemini API Key (Google AI Studio)', geminiKeyCtrl, 'AIzaSy...'),
                  const SizedBox(height: 10),
                  _buildKeyField('Claude API Key (선택 · Anthropic)', claudeKeyCtrl, 'sk-ant-...'),
                  const SizedBox(height: 10),
                  _buildKeyField('OpenAI API Key (선택 · ChatGPT)', openaiKeyCtrl, 'sk-...'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Checkbox(
                        value: autoApply,
                        activeColor: const Color(0xFF10B981),
                        onChanged: (v) => setDialogState(() => autoApply = v ?? false),
                      ),
                      const Expanded(
                        child: Text(
                          'AI가 코드를 생성하면 자동 백업 후 원본 파일에 즉시 반영 & 화면 갱신',
                          style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '🔒 모든 API 키는 Git에 올라가지 않는 로컬 개인 설정 파일에만 안전하게 보관됩니다.\n💡 CLI 모드(Gemini CLI / Claude CLI)를 선택하면 API 키 없이 PC 로그인 계정으로 바로 연동됩니다.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 10.5, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('취소', style: TextStyle(color: Color(0xFF94A3B8))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0052FF), foregroundColor: Colors.white),
              onPressed: () {
                setState(() {
                  _config.geminiApiKey = geminiKeyCtrl.text.trim();
                  _config.geminiModel = selectedGeminiModel;
                  _config.claudeApiKey = claudeKeyCtrl.text.trim();
                  _config.openaiApiKey = openaiKeyCtrl.text.trim();
                  _config.autoApplyCode = autoApply;
                });
                AiAgentService.saveConfig(_config);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('✅ AI 에이전트 설정이 안전하게 저장되었습니다.'), backgroundColor: Color(0xFF10B981)),
                );
              },
              child: const Text('설정 저장'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyField(String label, TextEditingController ctrl, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        TextField(
          controller: ctrl,
          obscureText: true,
          style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'monospace'),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF475569), fontSize: 11),
            isDense: true,
            filled: true,
            fillColor: const Color(0xFF1F2229),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeSource = _findActiveSourceFilePath();
    final activeFileName = activeSource != null ? File(activeSource).uri.pathSegments.last : null;
    final authStatus = AiAgentService.checkAuthStatus(_config);

    return Container(
      color: const Color(0xFF2C2C2C),
      child: Column(
        children: [
          // Top Provider Selector + Settings
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFF262626),
              border: Border(bottom: BorderSide(color: Color(0xFF3C3C3C))),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: Color(0xFF38BDF8), size: 15),
                const SizedBox(width: 6),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF383838),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: DropdownButton<AiProvider>(
                        value: _config.provider,
                        isDense: true,
                        isExpanded: true,
                        dropdownColor: const Color(0xFF2C2C2C),
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                        items: AiProvider.values
                            .map((p) => DropdownMenuItem(value: p, child: Text(p.displayName, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() => _config.provider = val);
                          AiAgentService.saveConfig(_config);
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'AI 로그인 및 API 키 설정',
                  icon: const Icon(Icons.settings_rounded, color: Color(0xFFB3B3B3), size: 17),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  onPressed: _openSettingsDialog,
                ),
              ],
            ),
          ),

          // Live Auth Status & One-Click Login Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: const BoxDecoration(
              color: Color(0xFF232326),
              border: Border(bottom: BorderSide(color: Color(0xFF383838))),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: authStatus.isConnected ? const Color(0xFF10B981) : const Color(0xFFF43F5E),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    authStatus.label,
                    style: TextStyle(
                      color: authStatus.isConnected ? const Color(0xFF34D399) : const Color(0xFFFCA5A5),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(5),
                  onTap: () async {
                    if (_config.provider.isCli) {
                      final msg = await AiAgentService.launchOneClickLogin(_config.provider);
                      if (!mounted) return;
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(msg), backgroundColor: const Color(0xFF0C8CE9)),
                      );
                    } else {
                      _openSettingsDialog();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: authStatus.isConnected ? const Color(0xFF383838) : const Color(0xFF0C8CE9),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      authStatus.isConnected ? '상태 갱신' : '로그인',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Active Context Pill
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: const Color(0xFF18181D),
            child: Row(
              children: [
                Icon(
                  activeFileName != null ? Icons.link_rounded : Icons.link_off_rounded,
                  size: 13,
                  color: activeFileName != null ? const Color(0xFF10B981) : const Color(0xFF64748B),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    activeFileName != null
                        ? '연결 소스: $activeFileName${widget.selectedElement != null ? " · 선택: ${widget.selectedElement!.name}" : ""}'
                        : 'Flutter 프로젝트를 불러오면 현재 화면 코드가 AI에 자동 연결됩니다.',
                    style: TextStyle(
                      color: activeFileName != null ? const Color(0xFF34D399) : const Color(0xFF64748B),
                      fontSize: 10.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Quick Prompt Chips
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            color: const Color(0xFF18181D),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildQuickChip('🚀 편집 내역 AI 개발 마무리', '방금 내가 캔버스에서 직접 편집·추가한 Visual Diff 내역을 원본 프로젝트 코드(필요시 멀티파일 패치)에 반영하고 동작하는 로직까지 마무리해줘.'),
                  const SizedBox(width: 6),
                  _buildQuickChip('✨ 다크 UI 고급화', '현재 화면의 카드와 버튼 디자인을 더 세련된 다크 글래스모피즘 스타일로 다듬어 전체 Dart 코드를 작성해줘.'),
                  const SizedBox(width: 6),
                  _buildQuickChip('🔗 버튼 로직 연결', '현재 선택된 버튼이나 주요 액션 버튼에 실제 동작하는 다이얼로그/스낵바 인터랙션 코드를 연결해줘.'),
                  const SizedBox(width: 6),
                  _buildQuickChip('📐 여백·정렬 정돈', '현재 화면의 패딩, 간격, 폰트 위계를 모바일 UX 표준에 맞게 깔끔하게 정돈해줘.'),
                ],
              ),
            ),
          ),

          // Chat Timeline
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length + (_isSending ? 1 : 0),
              itemBuilder: (context, idx) {
                if (_isSending && idx == _messages.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF38BDF8))),
                        SizedBox(width: 8),
                        Text('AI가 현재 Flutter 코드를 분석하고 답변 생성 중...', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                      ],
                    ),
                  );
                }

                final msg = _messages[idx];
                final isUser = msg.role == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    constraints: const BoxConstraints(maxWidth: 336),
                    decoration: BoxDecoration(
                      color: isUser ? const Color(0xFF0052FF) : const Color(0xFF252830),
                      borderRadius: BorderRadius.circular(12),
                      border: isUser ? null : Border.all(color: const Color(0xFF334155)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(
                          msg.content,
                          style: const TextStyle(color: Colors.white, fontSize: 11.5, height: 1.45),
                        ),
                        if (msg.extractedPatches.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF111827),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.4)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '📦 멀티파일 패치 미리보기 (${msg.extractedPatches.length}건)',
                                  style: const TextStyle(color: Color(0xFF7DD3FC), fontSize: 10.5, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                ...msg.extractedPatches.map(
                                  (p) => Padding(
                                    padding: const EdgeInsets.only(bottom: 2),
                                    child: Text(
                                      '• ${p.relativePath}  (+${p.addedLines} / -${p.removedLines})',
                                      style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 10, fontFamily: 'monospace'),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: (msg.isApplied || (widget.projectRoot == null && activeSource == null))
                                        ? null
                                        : () {
                                            final root = widget.projectRoot ??
                                                FlutterProjectParser.findProjectRoot(File(activeSource!));
                                            _applyPatchesAndVerify(msg, root);
                                          },
                                    icon: Icon(msg.isApplied ? Icons.check_circle_rounded : Icons.bolt_rounded, size: 15),
                                    label: Text(
                                      msg.isApplied ? '멀티파일 패치 적용 완료' : '멀티파일 패치 적용 & 자동 검증',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0052FF),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else if (msg.extractedDartCode != null && activeSource != null) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: msg.isApplied ? null : () => _applyCodeToSource(msg, activeSource),
                              icon: Icon(msg.isApplied ? Icons.check_circle_rounded : Icons.auto_fix_high_rounded, size: 15),
                              label: Text(
                                msg.isApplied ? '적용 & 화면 갱신 완료' : '원본 앱에 코드 적용 & 자동 검증',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: const Color(0xFF064E3B),
                                disabledForegroundColor: const Color(0xFF6EE7B7),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                              ),
                            ),
                          ),
                        ],
                        if (msg.verificationResult != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: msg.verificationResult!.passed
                                  ? const Color(0xFF064E3B).withValues(alpha: 0.5)
                                  : const Color(0xFF7F1D1D).withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg.verificationResult!.summary,
                                  style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold),
                                ),
                                if (!msg.verificationResult!.passed) ...[
                                  const SizedBox(height: 4),
                                  OutlinedButton.icon(
                                    onPressed: _isSending
                                        ? null
                                        : () => _sendMessage(
                                              '아래 `${msg.verificationResult!.toolName}` 오류를 멀티파일 패치로 즉시 수정해줘:\n\n${msg.verificationResult!.rawOutput}',
                                            ),
                                    icon: const Icon(Icons.healing_rounded, size: 13),
                                    label: const Text('AI 자가수정 (Self-Heal)', style: TextStyle(fontSize: 10.5)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFFFCA5A5),
                                      side: const BorderSide(color: Color(0xFFF87171)),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Chat Input Bar
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Color(0xFF141418),
              border: Border(top: BorderSide(color: Color(0xFF2C2C32))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    minLines: 1,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                    decoration: InputDecoration(
                      hintText: 'Gemini에게 UI 수정·기능 연결 지시...',
                      hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 11.5),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      filled: true,
                      fillColor: const Color(0xFF1F2229),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF334155)),
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: _isSending ? null : () => _sendMessage(),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF0052FF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.send_rounded, size: 17),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickChip(String label, String prompt) {
    return GestureDetector(
      onTap: _isSending ? null : () => _sendMessage(prompt),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF252830),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF334155)),
        ),
        child: Text(label, style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 10.5, fontWeight: FontWeight.w600)),
      ),
    );
  }
}
