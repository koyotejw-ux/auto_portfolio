import 'dart:convert';
import 'dart:io';
import '../models/deck_model.dart';
import 'design_system_sync_service.dart';

enum AiProvider {
  geminiApi('Gemini API (공식 추천)', 'gemini-2.5-flash'),
  geminiCli('Gemini CLI (PC 로그인)', 'gemini'),
  claudeApi('Claude API (Anthropic)', 'claude-sonnet-4-20250514'),
  claudeCli('Claude CLI (Claude Code)', 'claude'),
  openaiApi('ChatGPT API (OpenAI)', 'gpt-4o');

  final String displayName;
  final String defaultModel;
  const AiProvider(this.displayName, this.defaultModel);

  bool get isCli => this == AiProvider.geminiCli || this == AiProvider.claudeCli;
}

class AiAgentConfig {
  AiProvider provider;
  String geminiApiKey;
  String geminiModel;
  String claudeApiKey;
  String openaiApiKey;
  bool autoApplyCode;

  AiAgentConfig({
    this.provider = AiProvider.geminiApi,
    this.geminiApiKey = '',
    this.geminiModel = 'gemini-2.5-flash',
    this.claudeApiKey = '',
    this.openaiApiKey = '',
    this.autoApplyCode = false,
  });

  Map<String, dynamic> toJson() => {
        'provider': provider.name,
        'geminiApiKey': geminiApiKey,
        'geminiModel': geminiModel,
        'claudeApiKey': claudeApiKey,
        'openaiApiKey': openaiApiKey,
        'autoApplyCode': autoApplyCode,
      };

  factory AiAgentConfig.fromJson(Map<String, dynamic> json) {
    return AiAgentConfig(
      provider: AiProvider.values.firstWhere(
        (p) => p.name == json['provider'],
        orElse: () => AiProvider.geminiApi,
      ),
      geminiApiKey: json['geminiApiKey'] as String? ?? '',
      geminiModel: json['geminiModel'] as String? ?? 'gemini-2.5-flash',
      claudeApiKey: json['claudeApiKey'] as String? ?? '',
      openaiApiKey: json['openaiApiKey'] as String? ?? '',
      autoApplyCode: json['autoApplyCode'] as bool? ?? false,
    );
  }
}

class AiFilePatch {
  final String relativePath;
  final String? searchBlock;
  final String replaceBlock;

  const AiFilePatch({
    required this.relativePath,
    this.searchBlock,
    required this.replaceBlock,
  });

  bool get isFullReplace => searchBlock == null || searchBlock!.isEmpty;

  int get removedLines => searchBlock == null || searchBlock!.isEmpty
      ? 0
      : const LineSplitter().convert(searchBlock!).length;

  int get addedLines => replaceBlock.isEmpty
      ? 0
      : const LineSplitter().convert(replaceBlock).length;
}

class AiPatchApplyResult {
  final List<String> appliedFiles;
  final List<String> failedReasons;

  const AiPatchApplyResult({
    required this.appliedFiles,
    required this.failedReasons,
  });

  bool get hasChanges => appliedFiles.isNotEmpty;
}

class AiVerificationResult {
  final bool passed;
  final String toolName;
  final String summary;
  final String rawOutput;

  const AiVerificationResult({
    required this.passed,
    required this.toolName,
    required this.summary,
    required this.rawOutput,
  });
}

class AiChatMessage {
  final String role; // 'user' | 'assistant' | 'system'
  final String content;
  final String? extractedDartCode;
  final List<AiFilePatch> extractedPatches;
  final DateTime timestamp;
  bool isApplied;
  AiVerificationResult? verificationResult;

  AiChatMessage({
    required this.role,
    required this.content,
    this.extractedDartCode,
    this.extractedPatches = const [],
    DateTime? timestamp,
    this.isApplied = false,
    this.verificationResult,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Unified AI Agent Service supporting Gemini (API & CLI), Claude (API & CLI), and ChatGPT (API).
/// Securely stores API keys in user local config (never committed to Git).
class AiAgentService {
  static String get _configFilePath {
    final home = Platform.environment['USERPROFILE'] ?? Directory.current.path;
    return '${home.replaceAll(r'\', '/')}/.deck_studio_ai_config.json';
  }

  /// Load saved config + fallback to environment variables / local .env file
  static AiAgentConfig loadConfig() {
    AiAgentConfig config = AiAgentConfig();
    final f = File(_configFilePath);
    if (f.existsSync()) {
      try {
        config = AiAgentConfig.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>);
      } catch (_) {}
    }

    // Fallback to environment variables if empty
    if (config.geminiApiKey.isEmpty) {
      config.geminiApiKey = Platform.environment['GEMINI_API_KEY'] ??
          Platform.environment['GOOGLE_API_KEY'] ??
          _readEnvKey('GEMINI_API_KEY') ??
          '';
    }
    if (config.claudeApiKey.isEmpty) {
      config.claudeApiKey = Platform.environment['ANTHROPIC_API_KEY'] ??
          _readEnvKey('ANTHROPIC_API_KEY') ??
          '';
    }
    if (config.openaiApiKey.isEmpty) {
      config.openaiApiKey = Platform.environment['OPENAI_API_KEY'] ??
          _readEnvKey('OPENAI_API_KEY') ??
          '';
    }
    return config;
  }

  static String? _readEnvKey(String key) {
    try {
      final envFile = File('${Directory.current.path}/.env');
      if (!envFile.existsSync()) return null;
      for (final line in envFile.readAsLinesSync()) {
        final trimmed = line.trim();
        if (trimmed.startsWith('$key=')) {
          return trimmed.substring(key.length + 1).trim().replaceAll('"', '').replaceAll("'", '');
        }
      }
    } catch (_) {}
    return null;
  }

  static void saveConfig(AiAgentConfig config) {
    File(_configFilePath).writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(config.toJson()),
    );
  }

  /// Check live AI connection / login status for the currently selected provider
  static ({bool isConnected, String label}) checkAuthStatus(AiAgentConfig config) {
    final home = (Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '').replaceAll(r'\', '/');
    switch (config.provider) {
      case AiProvider.geminiApi:
        return config.geminiApiKey.trim().isNotEmpty
            ? (isConnected: true, label: 'Gemini API 연결됨')
            : (isConnected: false, label: 'Gemini 미연결 (로그인/키 필요)');
      case AiProvider.claudeApi:
        return config.claudeApiKey.trim().isNotEmpty
            ? (isConnected: true, label: 'Claude API 연결됨')
            : (isConnected: false, label: 'Claude 미연결 (키 필요)');
      case AiProvider.openaiApi:
        return config.openaiApiKey.trim().isNotEmpty
            ? (isConnected: true, label: 'ChatGPT API 연결됨')
            : (isConnected: false, label: 'ChatGPT 미연결 (키 필요)');
      case AiProvider.geminiCli:
        final hasCreds = home.isNotEmpty &&
            (File('$home/.gemini/oauth_creds.json').existsSync() ||
                File('$home/.gemini/google_accounts.json').existsSync() ||
                File('$home/.gemini/settings.json').existsSync());
        return hasCreds
            ? (isConnected: true, label: 'Google (Gemini CLI) 로그인됨')
            : (isConnected: false, label: 'Gemini CLI 미로그인');
      case AiProvider.claudeCli:
        final hasCreds = home.isNotEmpty &&
            (File('$home/.claude/.credentials.json').existsSync() ||
                File('$home/.claude.json').existsSync());
        return hasCreds
            ? (isConnected: true, label: 'Claude CLI 로그인됨')
            : (isConnected: false, label: 'Claude CLI 미로그인');
    }
  }

  /// One-click launch of browser OAuth login (for Gemini CLI / Claude CLI) or official API key portal
  static Future<String> launchOneClickLogin(AiProvider provider) async {
    try {
      if (provider == AiProvider.geminiCli) {
        if (Platform.isWindows) {
          // Use cmd.exe + gemini.cmd directly to avoid Windows PowerShell ExecutionPolicy (PSSecurityException on .ps1)
          await Process.start(
            'cmd',
            ['/c', 'start', 'Gemini CLI Login', 'cmd', '/k', 'gemini.cmd'],
            runInShell: true,
          );
        } else {
          await Process.start('gemini', [], runInShell: true);
        }
        return '🌐 Google(Gemini) 로그인 터미널(CMD)을 열었습니다. 브라우저에서 로그인을 완료하면 바로 실시간 작업이 가능합니다!';
      } else if (provider == AiProvider.claudeCli) {
        if (Platform.isWindows) {
          // Use cmd.exe + claude.cmd directly to avoid Windows PowerShell ExecutionPolicy (PSSecurityException on .ps1)
          await Process.start(
            'cmd',
            ['/c', 'start', 'Claude CLI Login', 'cmd', '/k', 'claude.cmd login'],
            runInShell: true,
          );
        } else {
          await Process.start('claude', ['login'], runInShell: true);
        }
        return '🌐 Claude 로그인 터미널(CMD)을 열었습니다. 브라우저에서 로그인을 완료하면 바로 실시간 작업이 가능합니다!';
      } else {
        final url = switch (provider) {
          AiProvider.geminiApi => 'https://aistudio.google.com/apikey',
          AiProvider.claudeApi => 'https://console.anthropic.com/settings/keys',
          AiProvider.openaiApi => 'https://platform.openai.com/api-keys',
          _ => 'https://aistudio.google.com/apikey',
        };
        if (Platform.isWindows) {
          await Process.start('cmd', ['/c', 'start', '', url], runInShell: true);
        }
        return '🌐 브라우저에서 키 발급 페이지를 열었습니다. 복사 후 설정에 붙여넣어 주세요!';
      }
    } catch (e) {
      return '로그인 창 실행 실패: $e';
    }
  }

  /// Extract full Dart code block from AI markdown response if present
  static String? extractDartCodeBlock(String markdown) {
    final regex = RegExp(r'```dart\s*\n([\s\S]*?)```');
    final matches = regex.allMatches(markdown).toList();
    if (matches.isEmpty) return null;
    // Prefer the longest Dart code block (typically the full updated screen file)
    matches.sort((a, b) => (b.group(1)?.length ?? 0).compareTo(a.group(1)?.length ?? 0));
    final code = matches.first.group(1)?.trim();
    if (code == null || code.length < 40) return null;
    return code;
  }

  /// Extract multi-file structured patches from AI output:
  /// Format A (Search/Replace):
  /// ```
  /// <<<FILE: lib/screens/home.dart>>>
  /// <<<SEARCH>>>
  /// old code
  /// <<<REPLACE>>>
  /// new code
  /// <<<END>>>
  /// ```
  /// Format B (Full file create/replace):
  /// ```
  /// <<<FILE: lib/services/auth_service.dart>>>
  /// <<<CONTENT>>>
  /// full file content
  /// <<<END>>>
  /// ```
  static List<AiFilePatch> extractFilePatches(String markdown) {
    final patches = <AiFilePatch>[];

    final srRegex = RegExp(
      r'<<<FILE:\s*([^\r\n>]+?)>>>\s*[\r\n]+<<<SEARCH>>>[\r\n]+([\s\S]*?)[\r\n]+<<<REPLACE>>>[\r\n]+([\s\S]*?)[\r\n]+<<<END>>>',
    );
    for (final m in srRegex.allMatches(markdown)) {
      final path = m.group(1)!.trim();
      final search = m.group(2)!;
      final replace = m.group(3)!;
      if (path.isNotEmpty && search.isNotEmpty) {
        patches.add(AiFilePatch(relativePath: path, searchBlock: search, replaceBlock: replace));
      }
    }

    final fullRegex = RegExp(
      r'<<<FILE:\s*([^\r\n>]+?)>>>\s*[\r\n]+<<<CONTENT>>>[\r\n]+([\s\S]*?)[\r\n]+<<<END>>>',
    );
    for (final m in fullRegex.allMatches(markdown)) {
      final path = m.group(1)!.trim();
      final content = m.group(2)!;
      if (path.isNotEmpty && content.trim().isNotEmpty) {
        patches.add(AiFilePatch(relativePath: path, searchBlock: null, replaceBlock: content));
      }
    }

    return patches;
  }

  /// Apply multi-file patches safely inside `projectRoot` (supports search/replace and new file creation).
  static AiPatchApplyResult applyFilePatches({
    required String projectRoot,
    required List<AiFilePatch> patches,
  }) {
    final normRoot = projectRoot.replaceAll(r'\', '/').replaceAll(RegExp(r'/+$'), '');
    final applied = <String>{};
    final failed = <String>[];

    for (final p in patches) {
      final rel = p.relativePath.replaceAll(r'\', '/').replaceFirst(RegExp(r'^/+'), '');
      if (rel.contains('..')) {
        failed.add('$rel: 프로젝트 외부 경로는 수정할 수 없습니다.');
        continue;
      }
      final absPath = '$normRoot/$rel';
      final file = File(absPath);

      if (p.isFullReplace) {
        if (!file.parent.existsSync()) file.parent.createSync(recursive: true);
        file.writeAsStringSync(p.replaceBlock);
        applied.add(absPath);
      } else {
        if (!file.existsSync()) {
          failed.add('$rel: 대상 파일이 존재하지 않습니다.');
          continue;
        }
        final orig = file.readAsStringSync();
        final normOrig = orig.replaceAll('\r\n', '\n');
        final normSearch = p.searchBlock!.replaceAll('\r\n', '\n');
        final normReplace = p.replaceBlock.replaceAll('\r\n', '\n');
        if (!normOrig.contains(normSearch)) {
          failed.add('$rel: SEARCH 블록이 원본 코드와 일치하지 않습니다.');
          continue;
        }
        final updated = normOrig.replaceFirst(normSearch, normReplace);
        file.writeAsStringSync(updated);
        applied.add(absPath);
      }
    }

    return AiPatchApplyResult(
      appliedFiles: applied.toList(),
      failedReasons: failed,
    );
  }

  /// Build a structured Visual Diff Manifest of all manual canvas edits on the active slide
  /// (text/style/color/radius modifications + newly added manual elements) so AI can finish coding them.
  static String buildVisualDiffManifest(DeckSlide slide) {
    final diffs = <String>[];

    for (final el in slide.elements) {
      final src = el.props['sourceFilePath'] as String?;
      final origText = el.props['originalCodeText'] as String?;
      final curText = (el.props['title'] ?? el.props['meta'] ?? el.name).toString().trim();

      if (src == null || src.isEmpty) {
        diffs.add(
          '- [신규 추가 요소] "${el.name}" (type:${el.type.name}, label:"$curText", pos:(${el.x.round()},${el.y.round()}), size:${el.width.round()}x${el.height.round()}, bg:#${el.boxStyle.backgroundColor.toARGB32().toRadixString(16).toUpperCase()}, radius:${el.boxStyle.borderRadius.round()})',
        );
        continue;
      }

      final changes = <String>[];
      if (origText != null && origText.isNotEmpty && curText.isNotEmpty && origText != curText) {
        changes.add('텍스트 "$origText" -> "$curText"');
      }
      final origFs = (el.props['originalFontSize'] as num?)?.toDouble();
      if (origFs != null && (el.textStyle.fontSize - origFs).abs() >= 0.5) {
        changes.add('폰트크기 ${origFs.round()} -> ${el.textStyle.fontSize.round()}');
      }
      final origCol = el.props['originalColorHex'] as String?;
      final curCol = el.textStyle.color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();
      if (origCol != null && origCol != curCol) {
        changes.add('텍스트색 #$origCol -> #$curCol');
      }
      final origBg = el.props['originalBgColorHex'] as String?;
      final curBg = el.boxStyle.backgroundColor.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();
      if (origBg != null && origBg != curBg) {
        changes.add('배경색 #$origBg -> #$curBg');
      }
      final origRad = (el.props['originalBorderRadius'] as num?)?.toDouble();
      if (origRad != null && (el.boxStyle.borderRadius - origRad).abs() >= 0.5) {
        changes.add('라운딩 ${origRad.round()} -> ${el.boxStyle.borderRadius.round()}');
      }

      if (changes.isNotEmpty) {
        diffs.add('- [수정됨] "${el.name}" (${src.replaceAll(r'\', '/').split('/').last}): ${changes.join(', ')}');
      }
    }

    if (diffs.isEmpty) return '';
    return '[사용자가 캔버스에서 직접 편집한 Visual Diff 내역]:\n${diffs.join('\n')}';
  }

  /// List source files inside a Flutter/React/Unity project so AI can make coordinated multi-file edits.
  static List<String> listProjectSourceFiles(String projectRoot, {int maxFiles = 60}) {
    final normRoot = projectRoot.replaceAll(r'\', '/').replaceAll(RegExp(r'/+$'), '');
    final result = <String>[];
    final exts = {'.dart', '.tsx', '.ts', '.jsx', '.cs', '.json'};
    for (final sub in ['lib', 'src', 'Assets/Scripts']) {
      final dir = Directory('$normRoot/$sub');
      if (!dir.existsSync()) continue;
      for (final entity in dir.listSync(recursive: true)) {
        if (entity is! File) continue;
        final p = entity.path.replaceAll(r'\', '/');
        if (p.contains('/.dart_tool/') || p.contains('/node_modules/') || p.contains('/build/')) continue;
        final dot = p.lastIndexOf('.');
        if (dot >= 0 && exts.contains(p.substring(dot).toLowerCase())) {
          final rel = p.startsWith('$normRoot/') ? p.substring(normRoot.length + 1) : p;
          result.add(rel);
          if (result.length >= maxFiles) return result;
        }
      }
    }
    return result;
  }

  /// Run automatic static analysis verification (`flutter analyze` or `tsc --noEmit`) for the Self-Healing loop.
  static Future<AiVerificationResult> runProjectVerification(String projectRoot) async {
    final isFlutter = File('$projectRoot/pubspec.yaml').existsSync();
    final isNode = File('$projectRoot/package.json').existsSync();

    if (isFlutter) {
      try {
        final proc = await Process.run(
          'flutter',
          ['analyze', '--no-pub'],
          workingDirectory: projectRoot,
          runInShell: true,
        ).timeout(const Duration(seconds: 60));
        final out = '${proc.stdout}\n${proc.stderr}'.trim();
        final ok = proc.exitCode == 0;
        return AiVerificationResult(
          passed: ok,
          toolName: 'flutter analyze',
          summary: ok ? '✅ flutter analyze 통과 (0 errors)' : '❌ flutter analyze 오류 발견',
          rawOutput: out.length > 3000 ? out.substring(0, 3000) : out,
        );
      } catch (e) {
        return AiVerificationResult(
          passed: false,
          toolName: 'flutter analyze',
          summary: '⚠️ 검증 실행 실패: $e',
          rawOutput: '$e',
        );
      }
    }

    if (isNode) {
      try {
        final proc = await Process.run(
          'npx',
          ['tsc', '--noEmit'],
          workingDirectory: projectRoot,
          runInShell: true,
        ).timeout(const Duration(seconds: 60));
        final out = '${proc.stdout}\n${proc.stderr}'.trim();
        final ok = proc.exitCode == 0;
        return AiVerificationResult(
          passed: ok,
          toolName: 'tsc --noEmit',
          summary: ok ? '✅ TypeScript 타입 검사 통과' : '❌ TypeScript 컴파일 오류 발견',
          rawOutput: out.length > 3000 ? out.substring(0, 3000) : out,
        );
      } catch (e) {
        return AiVerificationResult(
          passed: false,
          toolName: 'tsc --noEmit',
          summary: '⚠️ 검증 실행 실패: $e',
          rawOutput: '$e',
        );
      }
    }

    return const AiVerificationResult(
      passed: true,
      toolName: 'none',
      summary: 'ℹ️ 자동 검증 대상(pubspec.yaml / package.json) 없음',
      rawOutput: '',
    );
  }

  /// Build rich Flutter/React/Unity context prompt including current screen source file,
  /// visual canvas diff manifest, project file tree, and multi-file patch protocol.
  static String buildSystemPrompt({
    String? sourceFilePath,
    String? sourceCode,
    String? selectedElementSummary,
    String? visualDiffManifest,
    List<String> projectFiles = const [],
  }) {
    final buf = StringBuffer();
    buf.writeln('당신은 DeckStudio에 내장된 시니어 풀스택 UI/UX & 앱 개발 마무리 AI 에이전트입니다.');
    buf.writeln('사용자는 DeckStudio 캔버스에서 Figma/3ds Max급 정밀 편집을 직접 수행한 뒤, 당신에게 다중 파일 코드 수정·기능 연결·개발 마무리를 맡깁니다.');
    buf.writeln('');
    buf.writeln('규칙:');
    buf.writeln('1. 한국어로 간결하고 명확하게 설명하세요.');
    buf.writeln('2. 하나 이상의 파일을 정밀하게 수정할 때는 아래 멀티파일 Search/Replace 패치 형식을 우선 사용하세요:');
    buf.writeln('<<<FILE: lib/screens/example.dart>>>');
    buf.writeln('<<<SEARCH>>>');
    buf.writeln('(원본에서 정확히 일치하는 기존 코드)');
    buf.writeln('<<<REPLACE>>>');
    buf.writeln('(수정된 새 코드)');
    buf.writeln('<<<END>>>');
    buf.writeln('새 파일을 생성할 때는 <<<SEARCH>>> 대신 <<<CONTENT>>> ... <<<END>>>를 사용하세요.');
    buf.writeln('3. 단일 Dart 파일 전체 교체가 더 명확할 경우 ```dart ... ``` 블록 하나로 완전한 코드를 출력해도 됩니다. (생략 주석 절대 금지)');
    buf.writeln('4. 사용자가 캔버스에서 추가·수정한 Visual Diff 내역이 있다면 이를 실제 동작하는 코드(상태관리, 라우팅, 이벤트, 디자인 토큰)로 완벽히 구현하세요.');
    buf.writeln('\n${DesignSystemSyncService.buildAiTokenContextSummary()}');
    if (projectFiles.isNotEmpty) {
      buf.writeln('\n[프로젝트 소스 파일 트리 (${projectFiles.length}개)]:\n${projectFiles.join('\n')}');
    }
    if (visualDiffManifest != null && visualDiffManifest.isNotEmpty) {
      buf.writeln('\n$visualDiffManifest');
    }
    if (sourceFilePath != null) {
      buf.writeln('\n[현재 활성 화면 파일]: $sourceFilePath');
    }
    if (selectedElementSummary != null && selectedElementSummary.isNotEmpty) {
      buf.writeln('[현재 캔버스에서 선택된 요소]: $selectedElementSummary');
    }
    if (sourceCode != null && sourceCode.isNotEmpty) {
      final clipped = sourceCode.length > 18000 ? '${sourceCode.substring(0, 18000)}\n// (truncated)' : sourceCode;
      buf.writeln('\n[현재 원본 소스 코드]:\n```dart\n$clipped\n```');
    }
    return buf.toString();
  }

  /// Send prompt to selected AI provider (Gemini API / Gemini CLI / Claude / OpenAI)
  static Future<String> sendPrompt({
    required AiAgentConfig config,
    required String systemPrompt,
    required List<AiChatMessage> history,
    required String userMessage,
    String? workingDirectory,
  }) async {
    switch (config.provider) {
      case AiProvider.geminiApi:
        return _callGeminiApi(config, systemPrompt, history, userMessage);
      case AiProvider.geminiCli:
        return _callCli('gemini', systemPrompt, userMessage, workingDirectory);
      case AiProvider.claudeApi:
        return _callClaudeApi(config, systemPrompt, history, userMessage);
      case AiProvider.claudeCli:
        return _callCli('claude', systemPrompt, userMessage, workingDirectory);
      case AiProvider.openaiApi:
        return _callOpenAiApi(config, systemPrompt, history, userMessage);
    }
  }

  static Future<String> _callGeminiApi(
    AiAgentConfig config,
    String systemPrompt,
    List<AiChatMessage> history,
    String userMessage,
  ) async {
    if (config.geminiApiKey.trim().isEmpty) {
      throw Exception('Gemini API 키가 설정되지 않았습니다. 우측 상단 ⚙ 설정에서 Gemini API 키를 입력해주세요.');
    }

    final model = config.geminiModel.trim().isEmpty ? 'gemini-2.5-flash' : config.geminiModel.trim();
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${config.geminiApiKey.trim()}',
    );

    final contents = <Map<String, dynamic>>[];
    for (final m in history.where((e) => e.role == 'user' || e.role == 'assistant').take(10)) {
      contents.add({
        'role': m.role == 'user' ? 'user' : 'model',
        'parts': [
          {'text': m.content}
        ],
      });
    }
    contents.add({
      'role': 'user',
      'parts': [
        {'text': userMessage}
      ],
    });

    final payload = {
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt}
        ]
      },
      'contents': contents,
      'generationConfig': {
        'temperature': 0.3,
        'maxOutputTokens': 8192,
      },
    };

    final body = await _postJson(uri, {'Content-Type': 'application/json'}, payload);
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('Gemini 응답이 비어 있습니다: $body');
    }
    final parts = (candidates.first['content']?['parts'] as List?) ?? [];
    return parts.map((p) => p['text']?.toString() ?? '').join('\n').trim();
  }

  static Future<String> _callClaudeApi(
    AiAgentConfig config,
    String systemPrompt,
    List<AiChatMessage> history,
    String userMessage,
  ) async {
    if (config.claudeApiKey.trim().isEmpty) {
      throw Exception('Claude API 키가 설정되지 않았습니다. ⚙ 설정에서 Anthropic API 키를 입력해주세요.');
    }

    final uri = Uri.parse('https://api.anthropic.com/v1/messages');
    final messages = <Map<String, dynamic>>[
      ...history
          .where((e) => e.role == 'user' || e.role == 'assistant')
          .take(8)
          .map((m) => {'role': m.role, 'content': m.content}),
      {'role': 'user', 'content': userMessage},
    ];

    final payload = {
      'model': AiProvider.claudeApi.defaultModel,
      'max_tokens': 8192,
      'system': systemPrompt,
      'messages': messages,
    };

    final body = await _postJson(
      uri,
      {
        'Content-Type': 'application/json',
        'x-api-key': config.claudeApiKey.trim(),
        'anthropic-version': '2023-06-01',
      },
      payload,
    );
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final contentList = decoded['content'] as List? ?? [];
    return contentList.map((c) => c['text']?.toString() ?? '').join('\n').trim();
  }

  static Future<String> _callOpenAiApi(
    AiAgentConfig config,
    String systemPrompt,
    List<AiChatMessage> history,
    String userMessage,
  ) async {
    if (config.openaiApiKey.trim().isEmpty) {
      throw Exception('OpenAI API 키가 설정되지 않았습니다. ⚙ 설정에서 OpenAI API 키를 입력해주세요.');
    }

    final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': systemPrompt},
      ...history
          .where((e) => e.role == 'user' || e.role == 'assistant')
          .take(8)
          .map((m) => {'role': m.role, 'content': m.content}),
      {'role': 'user', 'content': userMessage},
    ];

    final payload = {
      'model': AiProvider.openaiApi.defaultModel,
      'messages': messages,
      'temperature': 0.3,
    };

    final body = await _postJson(
      uri,
      {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${config.openaiApiKey.trim()}',
      },
      payload,
    );
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List? ?? [];
    if (choices.isEmpty) throw Exception('OpenAI 응답이 비어 있습니다.');
    return choices.first['message']?['content']?.toString().trim() ?? '';
  }

  static Future<String> _callCli(
    String cliCmd,
    String systemPrompt,
    String userMessage,
    String? workingDirectory,
  ) async {
    final fullPrompt = '$systemPrompt\n\n[사용자 요청]:\n$userMessage';
    // Invoke .cmd via cmd.exe on Windows to bypass PowerShell ExecutionPolicy (.ps1 PSSecurityException)
    final proc = Platform.isWindows
        ? await Process.start(
            'cmd',
            ['/c', '$cliCmd.cmd', '-p', ''],
            workingDirectory: workingDirectory,
          )
        : await Process.start(
            cliCmd,
            const ['-p', ''],
            workingDirectory: workingDirectory,
          );
    proc.stdin.writeln(fullPrompt);
    await proc.stdin.close();

    final stdoutFuture = proc.stdout.transform(utf8.decoder).join();
    final stderrFuture = proc.stderr.transform(utf8.decoder).join();
    final exitCode = await proc.exitCode.timeout(const Duration(seconds: 90));
    final stdoutStr = (await stdoutFuture).trim();
    final stderrStr = (await stderrFuture).trim();

    if (exitCode != 0) {
      throw Exception(
        '$cliCmd CLI 실행 실패 (PC에 $cliCmd CLI가 설치 및 로그인되어 있는지 확인하세요).\n$stderrStr',
      );
    }
    return stdoutStr;
  }

  static Future<String> _postJson(
    Uri uri,
    Map<String, String> headers,
    Map<String, dynamic> payload,
  ) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 30);
    try {
      final request = await client.postUrl(uri);
      headers.forEach((k, v) => request.headers.set(k, v));
      final encoded = utf8.encode(jsonEncode(payload));
      request.add(encoded);
      final response = await request.close().timeout(const Duration(seconds: 90));
      final respBody = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('HTTP ${response.statusCode}: $respBody');
      }
      return respBody;
    } finally {
      client.close(force: true);
    }
  }
}
