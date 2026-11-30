import 'dart:convert';
import 'dart:io';
import '../models/deck_model.dart';
import 'design_system_sync_service.dart';
import 'flutter_architecture_analyzer.dart';
import 'release_notes_service.dart';

/// One-click All-in-One Release & Portfolio Package Exporter.
/// Bundles Architecture (Flowchart/IA Mermaid), W3C Design Tokens, Multi-language Store Release Notes,
/// Project Summary Spec (Markdown), and DeckStudio Project Snapshot JSON into a single folder.
class AllInOneExporter {
  static Future<({String packageDir, List<String> files})> exportAllInOnePackage({
    required PortfolioProject project,
    String? projectRoot,
    String? outputRoot,
  }) async {
    final safeName = project.title.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_\-가-힣]'), '_');
    final base = outputRoot ??
        (projectRoot != null && Directory(projectRoot).existsSync()
            ? '$projectRoot/release_portfolio_packages'
            : '${Directory.systemTemp.path}/deckstudio_packages');
    final pkgDir = Directory('$base/${safeName}_${DateTime.now().millisecondsSinceEpoch}');
    pkgDir.createSync(recursive: true);

    final created = <String>[];
    Future<void> writeF(String rel, String content) async {
      final f = File('${pkgDir.path}/$rel');
      if (!f.parent.existsSync()) f.parent.createSync(recursive: true);
      await f.writeAsString(content);
      created.add(f.path);
    }

    // 1. UX/UI Flowchart & IA Tree (Mermaid + Overview)
    final flow = FlutterArchitectureAnalyzer.generateFlowchartBoard(projectRoot);
    final ia = FlutterArchitectureAnalyzer.generateIaTreeBoard(projectRoot);
    await writeF('01_Architecture/UX_Flowchart.mmd', flow.toMermaid());
    await writeF('01_Architecture/IA_Tree.mmd', ia.toMermaid());

    // 2. W3C Design System Tokens JSON
    final tokenMap = DesignSystemSyncService.buildNamedTokensMap(DesignTokenSet());
    final tokensJson = const JsonEncoder.withIndent('  ').convert(
      tokenMap.map((k, v) => MapEntry(k, {'\$value': v})),
    );
    await writeF('02_Design_System/design_tokens.w3c.json', tokensJson);

    // 3. Multi-Language Google Play Store Release Notes
    final diff = await ReleaseNotesService.extractBuildDiff(projectRoot);
    final releaseNotes = ReleaseNotesService.generateTaggedReleaseNotesLocal(diff);
    await writeF('03_Store_Release/google_play_release_notes.txt', releaseNotes);

    // 4. Portfolio & Product Spec Markdown Summary
    final totalElements = project.slides.fold<int>(0, (s, sl) => s + sl.elements.length);
    final linkedPrototypes = project.slides
        .expand((s) => s.elements)
        .where((e) => (e.props['prototypeTargetSlideId'] as String?)?.isNotEmpty == true)
        .length;
    final md = StringBuffer()
      ..writeln('# ${project.title} — Release & Portfolio Package')
      ..writeln()
      ..writeln('- **생성 일시**: ${DateTime.now().toIso8601String()}')
      ..writeln('- **앱 버전**: v${diff.version}')
      ..writeln('- **총 화면(슬라이드)**: ${project.slides.length}개')
      ..writeln('- **총 UI 요소**: $totalElements개')
      ..writeln('- **프로토타입 인터랙션 링크**: $linkedPrototypes개')
      ..writeln('- **지원 스토어 언어**: ${diff.supportedPlayTags.join(", ")}')
      ..writeln()
      ..writeln('## 화면 목록')
      ..writeln(project.slides.asMap().entries.map((e) => '${e.key + 1}. ${e.value.title} (${e.value.elements.length}개 요소)').join('\n'))
      ..writeln()
      ..writeln('## UX Flowchart (Mermaid)')
      ..writeln('```mermaid')
      ..writeln(flow.toMermaid().trim())
      ..writeln('```')
      ..writeln()
      ..writeln('## Information Architecture (Mermaid)')
      ..writeln('```mermaid')
      ..writeln(ia.toMermaid().trim())
      ..writeln('```');
    await writeF('04_Portfolio_Spec/PROJECT_SUMMARY.md', md.toString());

    // 5. DeckStudio Project Snapshot JSON
    await writeF('05_Backup/deck_project.json', const JsonEncoder.withIndent('  ').convert(project.toJson()));

    return (packageDir: pkgDir.path, files: created);
  }
}
