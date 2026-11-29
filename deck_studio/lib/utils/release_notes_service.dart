import 'dart:io';
import 'ai_agent_service.dart';

class BuildDiffSummary {
  final String version;
  final List<String> features;
  final List<String> fixes;
  final List<String> others;
  final List<String> supportedPlayTags;

  BuildDiffSummary({
    required this.version,
    required this.features,
    required this.fixes,
    required this.others,
    required this.supportedPlayTags,
  });
}

/// Automatically compares previous build vs current build (via git log / pubspec.yaml),
/// detects supported app locales (from l10n.dart / *.arb),
/// and generates Google Play Console tagged release notes (`<ko-KR>...</ko-KR>`, `<en-US>...</en-US>`, etc.).
class ReleaseNotesService {
  static const Map<String, String> _langCodeToPlayTag = {
    'ko': 'ko-KR',
    'en': 'en-US',
    'ja': 'ja-JP',
    'zh': 'zh-CN',
    'es': 'es-ES',
    'vi': 'vi',
    'id': 'id',
    'fr': 'fr-FR',
    'de': 'de-DE',
    'pt': 'pt-BR',
  };

  /// Detect all languages supported by the Flutter project from *.arb or l10n.dart
  static List<String> detectSupportedPlayStoreLocales(String? projectRoot) {
    final detected = <String>{};
    if (projectRoot != null && Directory(projectRoot).existsSync()) {
      final libDir = Directory('$projectRoot/lib');
      if (libDir.existsSync()) {
        for (final entity in libDir.listSync(recursive: true, followLinks: false)) {
          if (entity is! File) continue;
          final lp = entity.path.replaceAll(r'\', '/').toLowerCase();
          if (lp.endsWith('.arb')) {
            for (final entry in _langCodeToPlayTag.entries) {
              if (lp.contains('_${entry.key}.arb')) {
                detected.add(entry.value);
              }
            }
          } else if (lp.contains('l10n') || lp.contains('language_provider')) {
            try {
              final text = entity.readAsStringSync();
              for (final entry in _langCodeToPlayTag.entries) {
                if (text.contains('LanguageType.${entry.key}') || text.contains("'${entry.key}':")) {
                  detected.add(entry.value);
                }
              }
            } catch (_) {}
          }
        }
      }
    }
    if (detected.isEmpty) {
      return ['ko-KR', 'en-US'];
    }
    // Keep Korean & English first if present
    final ordered = <String>[];
    if (detected.remove('ko-KR')) ordered.add('ko-KR');
    if (detected.remove('en-US')) ordered.add('en-US');
    ordered.addAll(detected);
    return ordered;
  }

  /// Extract app version and recent changes (previous build vs current build) via pubspec.yaml & git log
  static Future<BuildDiffSummary> extractBuildDiff(String? projectRoot) async {
    String version = '1.0.0';
    final features = <String>[];
    final fixes = <String>[];
    final others = <String>[];
    final locales = detectSupportedPlayStoreLocales(projectRoot);

    if (projectRoot != null && Directory(projectRoot).existsSync()) {
      final pubspec = File('$projectRoot/pubspec.yaml');
      if (pubspec.existsSync()) {
        final m = RegExp(r'^version:\s*([^\s#]+)', multiLine: true).firstMatch(pubspec.readAsStringSync());
        if (m != null) version = m.group(1)!.trim();
      }

      try {
        final gitRes = await Process.run(
          'git',
          ['log', '-n', '12', '--pretty=format:%s'],
          workingDirectory: projectRoot,
          runInShell: true,
        ).timeout(const Duration(seconds: 10));

        if (gitRes.exitCode == 0) {
          final lines = gitRes.stdout.toString().split(RegExp(r'[\r\n]+'));
          for (final raw in lines) {
            final line = raw.trim();
            if (line.isEmpty) continue;
            final low = line.toLowerCase();
            if (low.startsWith('feat')) {
              features.add(line.replaceFirst(RegExp(r'^feat(\([^)]*\))?:\s*', caseSensitive: false), ''));
            } else if (low.startsWith('fix')) {
              fixes.add(line.replaceFirst(RegExp(r'^fix(\([^)]*\))?:\s*', caseSensitive: false), ''));
            } else {
              others.add(line);
            }
          }
        }
      } catch (_) {}
    }

    if (features.isEmpty && fixes.isEmpty && others.isEmpty) {
      features.add('UI/UX 디자인 시스템 개선 및 사용성 최적화');
      fixes.add('전반적인 앱 안정성 및 성능 향상');
    }

    return BuildDiffSummary(
      version: version,
      features: features.take(4).toList(),
      fixes: fixes.take(4).toList(),
      others: others.take(2).toList(),
      supportedPlayTags: locales,
    );
  }

  /// Generate Google Play Console multi-language release notes locally (instant, no API key required)
  static String generateTaggedReleaseNotesLocal(BuildDiffSummary diff) {
    final buf = StringBuffer();
    for (final tag in diff.supportedPlayTags) {
      buf.writeln('<$tag>');
      if (tag == 'ko-KR') {
        buf.writeln('v${diff.version} 업데이트 안내');
        for (final f in diff.features) {
          buf.writeln('• [신규] $f');
        }
        for (final fx in diff.fixes) {
          buf.writeln('• [개선] $fx');
        }
        if (diff.features.isEmpty && diff.fixes.isEmpty) {
          buf.writeln('• 앱 안정성 및 성능이 개선되었습니다.');
        }
      } else if (tag == 'ja-JP') {
        buf.writeln('v${diff.version} アップデート');
        if (diff.features.isNotEmpty) buf.writeln('• 新機能およびUI/UXの改善 (${diff.features.length}件)');
        if (diff.fixes.isNotEmpty) buf.writeln('• 不具合の修正および安定性の向上 (${diff.fixes.length}件)');
      } else if (tag == 'zh-CN') {
        buf.writeln('v${diff.version} 版本更新');
        if (diff.features.isNotEmpty) buf.writeln('• 新增功能与界面体验优化 (${diff.features.length}项)');
        if (diff.fixes.isNotEmpty) buf.writeln('• 修复已知问题并提升应用稳定性 (${diff.fixes.length}项)');
      } else if (tag == 'es-ES') {
        buf.writeln('Actualización v${diff.version}');
        if (diff.features.isNotEmpty) buf.writeln('• Nuevas funciones y mejoras de diseño (${diff.features.length})');
        if (diff.fixes.isNotEmpty) buf.writeln('• Corrección de errores y mayor estabilidad (${diff.fixes.length})');
      } else if (tag == 'vi') {
        buf.writeln('Cập nhật v${diff.version}');
        if (diff.features.isNotEmpty) buf.writeln('• Thêm tính năng mới và tối ưu giao diện (${diff.features.length})');
        if (diff.fixes.isNotEmpty) buf.writeln('• Sửa lỗi và cải thiện hiệu suất (${diff.fixes.length})');
      } else if (tag == 'id') {
        buf.writeln('Pembaruan v${diff.version}');
        if (diff.features.isNotEmpty) buf.writeln('• Fitur baru & peningkatan UI/UX (${diff.features.length})');
        if (diff.fixes.isNotEmpty) buf.writeln('• Perbaikan bug & peningkatan stabilitas (${diff.fixes.length})');
      } else {
        buf.writeln("What's New in v${diff.version}");
        for (final f in diff.features) {
          buf.writeln('• [New] $f');
        }
        for (final fx in diff.fixes) {
          buf.writeln('• [Fix] $fx');
        }
        if (diff.features.isEmpty && diff.fixes.isEmpty) {
          buf.writeln('• Performance improvements and bug fixes.');
        }
      }
      buf.writeln('</$tag>\n');
    }
    return buf.toString().trim();
  }

  /// Generate polished multi-language Google Play Console release notes using Gemini / configured AI
  static Future<String> generateTaggedReleaseNotesWithAi(BuildDiffSummary diff) async {
    final config = AiAgentService.loadConfig();
    final tagsStr = diff.supportedPlayTags.map((t) => '<$t>...</$t>').join(', ');
    final prompt = '''
다음 앱 빌드 변경 내역(버전: ${diff.version})을 바탕으로 Google Play Console에 바로 복사 붙여넣기할 수 있는 다국어 출시 노트를 작성해주세요.

[지원 언어 태그 (반드시 모두 포함)]: $tagsStr
[추가된 기능 (feat)]:
${diff.features.map((e) => '- $e').join('\n')}
[수정/개선 사항 (fix)]:
${diff.fixes.map((e) => '- $e').join('\n')}

규칙:
1. 각 언어마다 반드시 `<태그>`와 `</태그>`로 감싸서 출력하세요. (예: `<ko-KR>\n...\n</ko-KR>`)
2. 각 언어별 분량은 Google Play 제한(500자) 이내로 간결하고 사용자 친화적인 문체로 번역하세요.
3. 불필요한 서론/결론 없이 태그 블록만 깔끔하게 출력하세요.
''';

    return await AiAgentService.sendPrompt(
      config: config,
      systemPrompt: '당신은 Google Play Console 글로벌 출시 전문 매니저입니다.',
      history: const [],
      userMessage: prompt,
    );
  }
}
