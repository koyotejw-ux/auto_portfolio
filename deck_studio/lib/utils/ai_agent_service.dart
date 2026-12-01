import 'dart:convert';
import 'dart:io';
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

class AiChatMessage {
  final String role; // 'user' | 'assistant' | 'system'
  final String content;
  final String? extractedDartCode;
  final DateTime timestamp;
  bool isApplied;

  AiChatMessage({
    required this.role,
    required this.content,
    this.extractedDartCode,
    DateTime? timestamp,
    this.isApplied = false,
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

  /// Build rich Flutter context prompt including current screen source file & selected element
  static String buildSystemPrompt({
    String? sourceFilePath,
    String? sourceCode,
    String? selectedElementSummary,
  }) {
    final buf = StringBuffer();
    buf.writeln('당신은 DeckStudio에 내장된 시니어 Flutter UI/UX & 코드 아키텍트 AI 에이전트입니다.');
    buf.writeln('사용자는 현재 DeckStudio 캔버스에서 Flutter 앱 화면을 수동 편집하면서 동시에 당신에게 UI 수정, 디자인 개선, 버튼 기능/로직 연결을 요청하고 있습니다.');
    buf.writeln('');
    buf.writeln('규칙:');
    buf.writeln('1. 한국어로 간결하고 명확하게 설명하세요.');
    buf.writeln('2. 원본 Dart 파일을 수정해야 하는 요청이라면, 기존 import와 구조를 유지한 **완전한 수정본 전체 코드**를 반드시 ```dart ... ``` 블록 하나로 출력하세요. (생략 주석 `// ... 기존 코드 생략` 절대 금지)');
    buf.writeln('3. 사용자가 버튼이나 새 컴포넌트의 기능 연결을 요청하면 실제 동작하는 Flutter 코드(setState, Navigator, showDialog, Riverpod 등)로 완성하세요.');
    buf.writeln('4. 아래의 현재 회사 Figma 디자인 토큰 네이밍 규칙과 색상·폰트·라운딩·간격 토큰 값을 최우선으로 준수해 일관성 있는 UI 코드를 작성하세요.');
    buf.writeln('\n${DesignSystemSyncService.buildAiTokenContextSummary()}');
    if (sourceFilePath != null) {
      buf.writeln('\n[현재 활성 화면 파일]: $sourceFilePath');
    }
    if (selectedElementSummary != null && selectedElementSummary.isNotEmpty) {
      buf.writeln('[현재 캔버스에서 선택된 요소]: $selectedElementSummary');
    }
    if (sourceCode != null && sourceCode.isNotEmpty) {
      final clipped = sourceCode.length > 18000 ? '${sourceCode.substring(0, 18000)}\n// (truncated)' : sourceCode;
      buf.writeln('\n[현재 원본 Dart 소스 코드]:\n```dart\n$clipped\n```');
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
