import 'dart:collection';
import 'dart:io';
import 'react_project_parser.dart';

enum FigJamNodeType {
  screen,   // Rounded rectangle (UI Screen / Page)
  decision, // Diamond / Decision branch
  action,   // Pill / User Action or Process
  modal,    // Dashed / Elevated Modal / BottomSheet / Panel / Overlay
  sticky,   // FigJam Sticky Note
  iaRoot,   // IA Root / Entry
  chart,    // Interactive Bar / Line / Pie Chart card
}

class FigJamChartItem {
  String label;
  double value;
  int colorValue;

  FigJamChartItem({
    required this.label,
    required this.value,
    required this.colorValue,
  });

  FigJamChartItem clone() => FigJamChartItem(label: label, value: value, colorValue: colorValue);
}

class FigJamNode {
  final String id;
  String title;
  String subtitle;
  FigJamNodeType type;
  double x;
  double y;
  double width;
  double height;
  int colorValue;
  String? sourceFilePath;
  String? className;
  String chartType; // 'bar', 'pie', 'line'
  List<FigJamChartItem> chartItems;

  FigJamNode({
    required this.id,
    required this.title,
    this.subtitle = '',
    required this.type,
    required this.x,
    required this.y,
    this.width = 210,
    this.height = 84,
    this.colorValue = 0xFF0C8CE9,
    this.sourceFilePath,
    this.className,
    this.chartType = 'bar',
    List<FigJamChartItem>? chartItems,
  }) : chartItems = chartItems ?? [];

  FigJamNode clone() => FigJamNode(
        id: id,
        title: title,
        subtitle: subtitle,
        type: type,
        x: x,
        y: y,
        width: width,
        height: height,
        colorValue: colorValue,
        sourceFilePath: sourceFilePath,
        className: className,
        chartType: chartType,
        chartItems: chartItems.map((e) => e.clone()).toList(),
      );
}

class FigJamEdge {
  final String id;
  final String fromId;
  final String toId;
  String label;
  bool isDashed;

  FigJamEdge({
    required this.id,
    required this.fromId,
    required this.toId,
    this.label = '',
    this.isDashed = false,
  });
}

class ArchitectureVerificationReport {
  final String projectName;
  final String? entryClass;
  final int totalScreens;
  final int totalModals;
  final int totalRealEdges;
  final int totalDecisions;
  final List<String> unlinkedClasses;
  final List<String> detectedTransitions;

  const ArchitectureVerificationReport({
    required this.projectName,
    required this.entryClass,
    required this.totalScreens,
    required this.totalModals,
    required this.totalRealEdges,
    required this.totalDecisions,
    required this.unlinkedClasses,
    required this.detectedTransitions,
  });
}

class FigJamBoardData {
  String title;
  String mode; // 'flowchart', 'ia', 'chart'
  List<FigJamNode> nodes;
  List<FigJamEdge> edges;
  ArchitectureVerificationReport? verificationReport;

  FigJamBoardData({
    required this.title,
    required this.mode,
    required this.nodes,
    required this.edges,
    this.verificationReport,
  });

  /// Export board as standard Mermaid flowchart/graph markdown
  String toMermaid() {
    final buf = StringBuffer();
    buf.writeln(mode == 'ia' ? 'flowchart TD' : 'flowchart LR');
    for (final n in nodes) {
      final safeId = n.id.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
      final safeTitle = n.title.replaceAll('"', "'");
      switch (n.type) {
        case FigJamNodeType.decision:
          buf.writeln('  $safeId{"$safeTitle"}');
          break;
        case FigJamNodeType.action:
          buf.writeln('  $safeId(["$safeTitle"])');
          break;
        case FigJamNodeType.modal:
          buf.writeln('  $safeId[["$safeTitle"]]');
          break;
        default:
          buf.writeln('  $safeId["$safeTitle"]');
          break;
      }
    }
    for (final e in edges) {
      final from = e.fromId.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
      final to = e.toId.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
      final arrow = e.isDashed ? '-.->' : '-->';
      if (e.label.trim().isNotEmpty) {
        final safeLabel = e.label.replaceAll('"', "'");
        buf.writeln('  $from $arrow|"$safeLabel"| $to');
      } else {
        buf.writeln('  $from $arrow $to');
      }
    }
    return buf.toString();
  }
}

class _ScannedTransition {
  final String targetClass;
  final String label;
  final bool isDashed;

  _ScannedTransition({
    required this.targetClass,
    required this.label,
    required this.isDashed,
  });
}

class _ScannedDecision {
  final String fromClass;
  final String conditionLabel;
  final String trueTargetClass;
  final String falseTargetClass;

  _ScannedDecision({
    required this.fromClass,
    required this.conditionLabel,
    required this.trueTargetClass,
    required this.falseTargetClass,
  });
}

class _ScannedScreenInfo {
  final String className;
  final String displayName;
  final String filePath;
  final String category; // 'entry', 'screen', 'modal'
  final List<_ScannedTransition> transitions;

  _ScannedScreenInfo({
    required this.className,
    required this.displayName,
    required this.filePath,
    required this.category,
    required this.transitions,
  });
}

class _ProjectScanResult {
  final String projectName;
  final String? entryClass;
  final List<_ScannedScreenInfo> screens;
  final List<_ScannedDecision> decisions;

  _ProjectScanResult({
    required this.projectName,
    required this.entryClass,
    required this.screens,
    required this.decisions,
  });
}

/// High-precision static analyzer that scans a Flutter project's Dart files to
/// extract real screens, panels, modals, conditional branches, and exact
/// navigation transitions (`Navigator.push`, `pushReplacement`, `showModalBottomSheet`,
/// `showDialog`, `MaterialApp.home`), then builds BFS-layered Flowcharts & IA Trees.
class FlutterArchitectureAnalyzer {
  static String _friendlyName(String className) {
    final low = className.toLowerCase();
    // UX/UI standard screen & component naming dictionary
    if (low == 'myapp' || (low.endsWith('app') && !low.contains('bar'))) return '앱 진입 (시작)';
    if (low.contains('splash')) return '스플래시 (로딩)';
    if (low.contains('onboarding')) return '온보딩 (첫 방문 안내)';
    if (low.contains('home') && !low.contains('studio')) return '홈 (메인 대시보드)';
    if (low.contains('deckstudiohome')) return '메인 디자인 캔버스';
    if (low.contains('simulator')) return '시뮬레이터 화면';
    if (low.contains('scenariohistory') || low == 'historyscreen') return '저장된 시나리오 내역';
    if (low.contains('portfolioreport')) return '포트폴리오 리포트';
    if (low.contains('report')) return '분석 리포트';
    if (low.contains('targetprice')) return '목표가 계산 화면';
    if (low.contains('settings')) return '환경 설정';
    if (low.contains('help')) return '도움말 / 가이드';
    if (low.contains('aivoice')) return 'AI 음성 입력 시트';
    if (low.contains('celebration')) return '축하 / 보상 팝업';
    if (low.contains('masterguide') || low.contains('guide')) return '사용 가이드 오버레이';
    if (low.contains('login') || low.contains('signin')) return '로그인 화면';
    if (low.contains('signup') || low.contains('register')) return '회원가입 화면';
    if (low.contains('profile')) return '프로필 / 마이페이지';
    if (low.contains('search')) return '검색 화면';
    if (low.contains('detail')) return '상세 화면';
    if (low.contains('notification')) return '알림 센터';
    if (low.contains('figjam')) return '플로우차트 / IA 보드';
    if (low.contains('playconsole')) return '스토어 에셋 스튜디오';
    if (low.contains('storemockup')) return '기기별 목업 캡처';
    if (low.contains('designsystem')) return '디자인 시스템 / 토큰';
    if (low.contains('versionhistory')) return '버전 히스토리 팝업';
    if (low.contains('flutterprojectloader')) return '프로젝트 불러오기 팝업';
    if (low.contains('flutterbuild')) return '앱 빌드 센터';
    if (low.contains('figmaimport')) return 'Figma 가져오기 팝업';
    if (low.contains('elementlibrary')) return '컴포넌트 라이브러리';
    if (low.contains('aiagent')) return 'AI 디자인 어시스턴트';
    if (low.contains('fullscreenexport')) return '프레젠테이션 미리보기';

    final cleaned = className
        .replaceAll(RegExp(r'(Screen|Page|View|Modal|Dialog|Sheet|Widget)$'), '')
        .trim();
    if (cleaned.isEmpty) return className;
    final spaced = cleaned.replaceAllMapped(RegExp(r'(?<=[a-z])(?=[A-Z])'), (_) => ' ');
    if (low.contains('modal') || low.contains('dialog')) return '$spaced 팝업';
    if (low.contains('sheet') || low.contains('panel')) return '$spaced 시트';
    if (low.contains('overlay')) return '$spaced 오버레이';
    return '$spaced 화면';
  }

  static String _friendlyCondition(String rawCond) {
    final low = rawCond.toLowerCase();
    if (low.contains('onboarding')) return '온보딩 완료 여부?';
    if (low.contains('login') || low.contains('auth') || low.contains('signedin')) return '로그인 여부?';
    if (low.contains('first')) return '최초 실행 여부?';
    if (low.contains('premium') || low.contains('pro') || low.contains('subscribed')) return '구독 / 프리미엄 여부?';
    if (low.contains('empty')) return '데이터 존재 여부?';
    return '$rawCond 조건?';
  }

  static String _uxRoleSubtitle(String category, {int? depth}) {
    final prefix = depth != null ? '$depth단계 · ' : '';
    switch (category) {
      case 'entry':
        return '${prefix}앱 시작점 (진입)';
      case 'modal':
        return '${prefix}팝업 / 바텀시트 (오버레이)';
      default:
        return depth == 1 ? '${prefix}주요 화면' : '${prefix}상세 / 기능 화면';
    }
  }

  static _ProjectScanResult? _scanReactProject(String projectRoot) {
    final files = ReactProjectParser.discoverReactScreenFiles(projectRoot);
    if (files.isEmpty) return null;

    final normRoot = projectRoot.replaceAll(r'\', '/');
    final projectName = ReactProjectParser.readProjectName(projectRoot);
    final fileContents = <String, String>{};
    final compToFile = <String, File>{};

    for (final f in files) {
      try {
        final content = f.readAsStringSync();
        fileContents[f.path] = content;
        final base = f.path.replaceAll(r'\', '/').split('/').last.replaceAll(RegExp(r'\.(tsx|jsx|js)$'), '');
        final compName = base.isNotEmpty ? '${base[0].toUpperCase()}${base.substring(1)}' : base;
        compToFile[compName] = f;
      } catch (_) {}
    }

    if (compToFile.isEmpty) return null;
    final allNames = compToFile.keys.toList();
    String? entryClass = allNames.where((n) => n.toLowerCase() == 'app' || n.toLowerCase() == 'page').firstOrNull ?? allNames.first;

    final screens = <_ScannedScreenInfo>[];
    for (final entry in compToFile.entries) {
      final cls = entry.key;
      final file = entry.value;
      final content = fileContents[file.path] ?? '';
      final relPath = file.path.replaceAll(r'\', '/').replaceFirst(normRoot, '').replaceFirst(RegExp(r'^/'), '');
      final transitions = <_ScannedTransition>[];
      final seen = <String>{};

      for (final target in allNames) {
        if (target == cls) continue;
        if (RegExp('<$target\\b|\\b$target\\b').hasMatch(content)) {
          final isModal = target.toLowerCase().contains('modal') || target.toLowerCase().contains('dialog') || target.toLowerCase().contains('drawer');
          if (seen.add(target)) {
            transitions.add(_ScannedTransition(
              targetClass: target,
              label: isModal ? '팝업 열기' : '화면 이동',
              isDashed: isModal,
            ));
          }
        }
      }

      final low = cls.toLowerCase();
      final category = cls == entryClass
          ? 'entry'
          : ((low.contains('modal') || low.contains('dialog') || low.contains('drawer')) ? 'modal' : 'screen');

      screens.add(_ScannedScreenInfo(
        className: cls,
        displayName: _friendlyName(cls),
        filePath: relPath,
        category: category,
        transitions: transitions,
      ));
    }

    return _ProjectScanResult(
      projectName: '$projectName (React)',
      entryClass: entryClass,
      screens: screens,
      decisions: [],
    );
  }

  static _ProjectScanResult? _scanProject(String? projectRoot) {
    if (projectRoot == null || !Directory(projectRoot).existsSync()) return null;
    if (ReactProjectParser.isReactProject(projectRoot)) {
      return _scanReactProject(projectRoot);
    }
    final libDir = Directory('$projectRoot/lib');
    if (!libDir.existsSync()) return null;

    final dartFiles = <File>[];
    for (final entity in libDir.listSync(recursive: true, followLinks: false)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        dartFiles.add(entity);
      }
    }

    final normRoot = projectRoot.replaceAll(r'\', '/');
    final projectName = normRoot.split('/').where((s) => s.isNotEmpty).last;

    // 1. Collect all Screen / Page / Modal / Dialog / Sheet / Panel / Overlay / App widgets
    //    Also include ANY public Widget declared inside `lib/screens/` or `lib/pages/`!
    final classMap = <String, File>{};
    final fileContents = <String, String>{};
    final namedWidgetRegex = RegExp(
      r'class\s+([A-Z][a-zA-Z0-9_]*(?:Screen|Page|View|Modal|Dialog|Sheet|Panel|Overlay|Home|App))\s+extends\s+(?:StatelessWidget|StatefulWidget|ConsumerWidget|ConsumerStatefulWidget)',
    );
    final anyWidgetRegex = RegExp(
      r'class\s+([A-Z][a-zA-Z0-9_]+)\s+extends\s+(?:StatelessWidget|StatefulWidget|ConsumerWidget|ConsumerStatefulWidget)',
    );

    for (final f in dartFiles) {
      try {
        final content = f.readAsStringSync();
        fileContents[f.path] = content;
        final lp = f.path.replaceAll(r'\', '/').toLowerCase();
        final isInScreensDir = lp.contains('/screens/') || lp.contains('/pages/') || lp.contains('/views/');
        final regex = isInScreensDir ? anyWidgetRegex : namedWidgetRegex;
        for (final m in regex.allMatches(content)) {
          final cls = m.group(1)!;
          if (!cls.startsWith('_')) {
            classMap[cls] = f;
          }
        }
      } catch (_) {}
    }

    if (classMap.isEmpty) return null;

    // 2. Determine Entry class from main.dart (`runApp(... MyApp(` or `home: ...`)
    String? entryClass;
    final mainFile = dartFiles
        .where((f) => f.path.replaceAll(r'\', '/').endsWith('/main.dart'))
        .firstOrNull;
    if (mainFile != null) {
      final mainText = fileContents[mainFile.path] ?? '';
      // Prefer the root App widget in main.dart if present, otherwise `home: Foo()`
      for (final entry in classMap.entries) {
        if (entry.value.path == mainFile.path && entry.key.endsWith('App')) {
          entryClass = entry.key;
          break;
        }
      }
      if (entryClass == null) {
        final homeMatch = RegExp(r'home\s*:\s*(?:const\s+)?([A-Z][a-zA-Z0-9_]+)\s*\(').firstMatch(mainText);
        if (homeMatch != null && classMap.containsKey(homeMatch.group(1))) {
          entryClass = homeMatch.group(1);
        }
      }
    }

    // 3. Parse exact transitions & ternary decisions per widget class
    final allClassNames = classMap.keys.toList();
    final decisions = <_ScannedDecision>[];
    final screens = <_ScannedScreenInfo>[];

    // Regex for ternary route decision: `cond ? const TargetA(...) : const TargetB(...)`
    final ternaryRegex = RegExp(
      r'([a-zA-Z_][a-zA-Z0-9_.]*)\s*\?\s*(?:const\s+)?([A-Z][a-zA-Z0-9_]+)\s*\([^)]*\)\s*:\s*(?:const\s+)?([A-Z][a-zA-Z0-9_]+)\s*\(',
    );

    for (final entry in classMap.entries) {
      final cls = entry.key;
      final file = entry.value;
      final content = fileContents[file.path] ?? '';
      final relPath = file.path
          .replaceAll(r'\', '/')
          .replaceFirst(normRoot, '')
          .replaceFirst(RegExp(r'^/'), '');

      // Detect ternary branch decisions inside this file
      final decisionTargets = <String>{};
      for (final dm in ternaryRegex.allMatches(content)) {
        final cond = dm.group(1)!.trim();
        final trueCls = dm.group(2)!.trim();
        final falseCls = dm.group(3)!.trim();
        if (classMap.containsKey(trueCls) &&
            classMap.containsKey(falseCls) &&
            trueCls != cls &&
            falseCls != cls &&
            trueCls != falseCls) {
          final already = decisions.any((d) =>
              d.fromClass == cls &&
              d.trueTargetClass == trueCls &&
              d.falseTargetClass == falseCls);
          if (!already) {
            decisions.add(_ScannedDecision(
              fromClass: cls,
              conditionLabel: _friendlyCondition(cond),
              trueTargetClass: trueCls,
              falseTargetClass: falseCls,
            ));
            decisionTargets.add(trueCls);
            decisionTargets.add(falseCls);
          }
        }
      }

      // Detect exact navigation / modal transitions for each target class
      final transitions = <_ScannedTransition>[];
      final seenTargets = <String>{};

      for (final target in allClassNames) {
        if (target == cls) continue;
        // Skip direct edge if already modeled cleanly via a ternary Decision node from this same class
        if (decisionTargets.contains(target) && cls == entryClass) {
          // Only skip if no other explicit navigation exists outside the ternary
          final matches = RegExp('\\b$target\\s*\\(').allMatches(content).length;
          if (matches <= 1) continue;
        }

        final callMatches = RegExp('\\b$target\\s*\\(').allMatches(content).toList();
        if (callMatches.isEmpty) continue;

        String label = '화면 이동';
        bool isDashed = false;
        bool foundContext = false;

        for (final m in callMatches) {
          final start = (m.start - 220).clamp(0, content.length);
          final ctx = content.substring(start, m.start);
          if (ctx.contains('showModalBottomSheet')) {
            label = '바텀시트 열기';
            isDashed = true;
            foundContext = true;
            break;
          } else if (ctx.contains('showDialog')) {
            label = '팝업 열기';
            isDashed = true;
            foundContext = true;
            break;
          } else if (ctx.contains('pushReplacement')) {
            label = '화면 전환';
            isDashed = false;
            foundContext = true;
            break;
          } else if (ctx.contains('Navigator.push') || ctx.contains('MaterialPageRoute')) {
            label = '화면 이동';
            isDashed = false;
            foundContext = true;
            break;
          } else if (ctx.contains('initialFlow') || ctx.contains('initialScreen') || ctx.contains('home:')) {
            label = '바로 진입';
            isDashed = false;
            foundContext = true;
            break;
          }
        }

        // If the target widget is instantiated in a helper/child (e.g. inside main.dart or a modal)
        if (!foundContext) {
          final tLow = target.toLowerCase();
          if (tLow.contains('modal') || tLow.contains('dialog') || tLow.contains('sheet') || tLow.contains('panel') || tLow.contains('overlay')) {
            label = '오버레이 표시';
            isDashed = true;
          } else {
            label = '연결 화면';
          }
        }

        if (seenTargets.add(target)) {
          transitions.add(_ScannedTransition(
            targetClass: target,
            label: label,
            isDashed: isDashed,
          ));
        }
      }

      final lower = cls.toLowerCase();
      String category = 'screen';
      if (cls == entryClass) {
        category = 'entry';
      } else if (lower.contains('modal') ||
          lower.contains('dialog') ||
          lower.contains('sheet') ||
          lower.contains('panel') ||
          lower.contains('overlay')) {
        category = 'modal';
      }

      screens.add(_ScannedScreenInfo(
        className: cls,
        displayName: _friendlyName(cls),
        filePath: relPath,
        category: category,
        transitions: transitions,
      ));
    }

    // Ensure an entryClass exists
    entryClass ??= screens
        .where((s) => s.className.toLowerCase().contains('home') || s.className.toLowerCase().contains('splash'))
        .firstOrNull
        ?.className ??
        screens.first.className;

    return _ProjectScanResult(
      projectName: projectName,
      entryClass: entryClass,
      screens: screens,
      decisions: decisions,
    );
  }

  /// Auto-generate a BFS-layered UX/UI Flowchart with real Decision branches & exact transition labels
  static FigJamBoardData generateFlowchartBoard(String? projectRoot) {
    final scan = _scanProject(projectRoot);
    if (scan == null || scan.screens.isEmpty) {
      return generateSampleFlowchartBoard();
    }

    final nodes = <FigJamNode>[];
    final edges = <FigJamEdge>[];
    final screenByClass = {for (final s in scan.screens) s.className: s};
    final nodeIdByClass = <String, String>{};

    // 1. Create nodes for all discovered screens/modals (cap 24 for readability)
    final orderedScreens = List<_ScannedScreenInfo>.from(scan.screens);
    orderedScreens.sort((a, b) {
      if (a.className == scan.entryClass) return -1;
      if (b.className == scan.entryClass) return 1;
      return b.transitions.length.compareTo(a.transitions.length);
    });
    final activeScreens = orderedScreens.take(24).toList();

    for (final s in activeScreens) {
      final id = 'node_${s.className}';
      nodeIdByClass[s.className] = id;
      final isEntry = s.className == scan.entryClass;
      nodes.add(FigJamNode(
        id: id,
        title: s.displayName,
        subtitle: _uxRoleSubtitle(s.category),
        type: isEntry
            ? FigJamNodeType.iaRoot
            : (s.category == 'modal' ? FigJamNodeType.modal : FigJamNodeType.screen),
        x: 0,
        y: 0,
        width: 220,
        height: 82,
        colorValue: isEntry
            ? 0xFF0C8CE9
            : (s.category == 'modal' ? 0xFF9747FF : 0xFF10B981),
        sourceFilePath: s.filePath,
        className: s.className,
      ));
    }

    // 2. Create real Decision diamond nodes & edges
    int edgeIdx = 0;
    final addedEdgeKeys = <String>{};
    final detectedTransitionSummaries = <String>[];

    for (int i = 0; i < scan.decisions.length; i++) {
      final d = scan.decisions[i];
      final fromId = nodeIdByClass[d.fromClass];
      final trueId = nodeIdByClass[d.trueTargetClass];
      final falseId = nodeIdByClass[d.falseTargetClass];
      if (fromId == null || trueId == null || falseId == null) continue;

      final decId = 'dec_${d.fromClass}_$i';
      final isOnboarding = d.conditionLabel.contains('온보딩');
      nodes.add(FigJamNode(
        id: decId,
        title: d.conditionLabel,
        subtitle: '조건 분기',
        type: FigJamNodeType.decision,
        x: 0,
        y: 0,
        width: 185,
        height: 112,
        colorValue: 0xFFF59E0B,
      ));

      edges.add(FigJamEdge(id: 'edge_${edgeIdx++}', fromId: fromId, toId: decId, label: '상태 확인'));
      edges.add(FigJamEdge(id: 'edge_${edgeIdx++}', fromId: decId, toId: trueId, label: isOnboarding ? '기존 유저' : '예'));
      edges.add(FigJamEdge(id: 'edge_${edgeIdx++}', fromId: decId, toId: falseId, label: isOnboarding ? '신규 유저' : '아니오', isDashed: true));
      addedEdgeKeys.add('$fromId->$decId');
      addedEdgeKeys.add('$decId->$trueId');
      addedEdgeKeys.add('$decId->$falseId');
      detectedTransitionSummaries.add('${d.fromClass} -> [${d.conditionLabel}] -> ${d.trueTargetClass} / ${d.falseTargetClass}');
    }

    // 3. Add all real navigation & modal transitions
    for (final s in activeScreens) {
      final fromId = nodeIdByClass[s.className]!;
      for (final t in s.transitions) {
        final toId = nodeIdByClass[t.targetClass];
        if (toId == null) continue;
        final key = '$fromId->$toId';
        if (!addedEdgeKeys.add(key)) continue;
        edges.add(FigJamEdge(
          id: 'edge_${edgeIdx++}',
          fromId: fromId,
          toId: toId,
          label: t.label,
          isDashed: t.isDashed,
        ));
        detectedTransitionSummaries.add('${s.className} --(${t.label})--> ${t.targetClass}');
      }
    }

    // 4. BFS Shortest-Path Topological Column Layout (left -> right)
    final rootId = nodeIdByClass[scan.entryClass] ?? nodes.first.id;
    final depthMap = <String, int>{rootId: 0};
    final adj = <String, List<String>>{};
    for (final e in edges) {
      adj.putIfAbsent(e.fromId, () => []).add(e.toId);
    }
    final queue = Queue<String>()..add(rootId);
    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      final d = depthMap[cur]!;
      for (final nxt in adj[cur] ?? const <String>[]) {
        if (!depthMap.containsKey(nxt)) {
          depthMap[nxt] = d + 1;
          queue.add(nxt);
        }
      }
    }

    // Track unlinked screens (present in codebase, not reachable from root)
    final unlinkedClasses = <String>[];
    final maxReachableDepth = depthMap.values.isEmpty
        ? 0
        : depthMap.values.reduce((a, b) => a > b ? a : b);
    for (final n in nodes) {
      if (!depthMap.containsKey(n.id)) {
        depthMap[n.id] = maxReachableDepth + 1;
        if (n.className != null) {
          unlinkedClasses.add(n.className!);
        }
      }
    }

    // Group nodes by BFS depth column & assign clean non-overlapping coordinates
    final columns = <int, List<FigJamNode>>{};
    for (final n in nodes) {
      columns.putIfAbsent(depthMap[n.id]!, () => []).add(n);
    }
    final sortedCols = columns.keys.toList()..sort();
    for (final col in sortedCols) {
      final colNodes = columns[col]!;
      final x = 60.0 + col * 300.0;
      final totalH = colNodes.length * 126.0;
      final startY = (460.0 - totalH / 2.0).clamp(64.0, 260.0);
      for (int row = 0; row < colNodes.length; row++) {
        colNodes[row].x = x;
        colNodes[row].y = startY + row * 126.0;
      }
    }

    final report = ArchitectureVerificationReport(
      projectName: scan.projectName,
      entryClass: scan.entryClass,
      totalScreens: activeScreens.where((s) => s.category != 'modal').length,
      totalModals: activeScreens.where((s) => s.category == 'modal').length,
      totalRealEdges: edges.length,
      totalDecisions: scan.decisions.length,
      unlinkedClasses: unlinkedClasses,
      detectedTransitions: detectedTransitionSummaries,
    );

    // Reference screenByClass to satisfy lint if needed
    assert(screenByClass.isNotEmpty);

    return FigJamBoardData(
      title: '${scan.projectName} — 유저 플로우 (UX Flowchart)',
      mode: 'flowchart',
      nodes: nodes,
      edges: edges,
      verificationReport: report,
    );
  }

  /// Auto-generate a true hierarchical Information Architecture (IA) Tree using BFS spanning tree
  static FigJamBoardData generateIaTreeBoard(String? projectRoot) {
    final scan = _scanProject(projectRoot);
    if (scan == null || scan.screens.isEmpty) {
      return generateSampleIaBoard();
    }

    final activeScreens = scan.screens.take(24).toList();
    final screenByClass = {for (final s in activeScreens) s.className: s};
    final entryCls = scan.entryClass ?? activeScreens.first.className;

    // Build adjacency from both direct transitions and ternary decisions
    final adj = <String, List<String>>{};
    for (final s in activeScreens) {
      for (final t in s.transitions) {
        if (screenByClass.containsKey(t.targetClass)) {
          adj.putIfAbsent(s.className, () => []).add(t.targetClass);
        }
      }
    }
    for (final d in scan.decisions) {
      if (screenByClass.containsKey(d.trueTargetClass)) {
        adj.putIfAbsent(d.fromClass, () => []).add(d.trueTargetClass);
      }
      if (screenByClass.containsKey(d.falseTargetClass)) {
        adj.putIfAbsent(d.fromClass, () => []).add(d.falseTargetClass);
      }
    }

    // BFS spanning tree from entryCls -> gives true IA Depth 0, Depth 1, Depth 2, ...
    final depthMap = <String, int>{entryCls: 0};
    final parentMap = <String, String>{};
    final queue = Queue<String>()..add(entryCls);
    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      final d = depthMap[cur]!;
      for (final nxt in adj[cur] ?? const <String>[]) {
        if (!depthMap.containsKey(nxt)) {
          depthMap[nxt] = d + 1;
          parentMap[nxt] = cur;
          queue.add(nxt);
        }
      }
    }

    final unlinked = activeScreens
        .where((s) => !depthMap.containsKey(s.className))
        .map((s) => s.className)
        .toList();

    final nodes = <FigJamNode>[];
    final edges = <FigJamEdge>[];
    final nodeIdByClass = <String, String>{};

    // Place reachable nodes by IA depth rows (top -> down)
    final rows = <int, List<String>>{};
    for (final e in depthMap.entries) {
      rows.putIfAbsent(e.value, () => []).add(e.key);
    }

    final sortedDepths = rows.keys.toList()..sort();
    for (final depth in sortedDepths) {
      final list = rows[depth]!;
      final spacingX = 250.0;
      final totalW = list.length * spacingX;
      final startX = (780.0 - totalW / 2.0).clamp(50.0, 620.0);
      for (int i = 0; i < list.length; i++) {
        final cls = list[i];
        final s = screenByClass[cls]!;
        final id = 'ia_$cls';
        nodeIdByClass[cls] = id;
        nodes.add(FigJamNode(
          id: id,
          title: depth == 0 ? '${s.displayName} (최상위)' : s.displayName,
          subtitle: _uxRoleSubtitle(s.category, depth: depth),
          type: depth == 0
              ? FigJamNodeType.iaRoot
              : (s.category == 'modal' ? FigJamNodeType.modal : FigJamNodeType.screen),
          x: startX + i * spacingX,
          y: 55.0 + depth * 155.0,
          width: 220,
          height: 76,
          colorValue: depth == 0
              ? 0xFF0C8CE9
              : (s.category == 'modal' ? 0xFF9747FF : (depth == 1 ? 0xFF10B981 : 0xFF38BDF8)),
          sourceFilePath: s.filePath,
          className: cls,
        ));
      }
    }

    int edgeIdx = 0;
    for (final entry in parentMap.entries) {
      final childId = nodeIdByClass[entry.key];
      final parentId = nodeIdByClass[entry.value];
      if (childId != null && parentId != null) {
        final childInfo = screenByClass[entry.key]!;
        edges.add(FigJamEdge(
          id: 'ia_e_${edgeIdx++}',
          fromId: parentId,
          toId: childId,
          isDashed: childInfo.category == 'modal',
        ));
      }
    }

    // Place unlinked / auxiliary screens cleanly at the bottom row if any
    if (unlinked.isNotEmpty) {
      final auxY = 55.0 + (sortedDepths.length) * 155.0 + 30.0;
      const auxGroupId = 'ia_unlinked_group';
      nodes.add(FigJamNode(
        id: auxGroupId,
        title: '보조 / 미연결 화면 (${unlinked.length})',
        subtitle: '코드에 존재하나 진입점에서 직접 미연결',
        type: FigJamNodeType.sticky,
        x: 60,
        y: auxY,
        width: 220,
        height: 82,
        colorValue: 0xFFFACC15,
      ));
      for (int i = 0; i < unlinked.length; i++) {
        final cls = unlinked[i];
        final s = screenByClass[cls]!;
        final id = 'ia_aux_$cls';
        nodes.add(FigJamNode(
          id: id,
          title: s.displayName,
          subtitle: _uxRoleSubtitle(s.category),
          type: s.category == 'modal' ? FigJamNodeType.modal : FigJamNodeType.screen,
          x: 320.0 + i * 245.0,
          y: auxY,
          width: 215,
          height: 76,
          colorValue: 0xFF64748B,
          sourceFilePath: s.filePath,
          className: cls,
        ));
        edges.add(FigJamEdge(
          id: 'ia_e_${edgeIdx++}',
          fromId: auxGroupId,
          toId: id,
          isDashed: true,
        ));
      }
    }

    final report = ArchitectureVerificationReport(
      projectName: scan.projectName,
      entryClass: entryCls,
      totalScreens: activeScreens.where((s) => s.category != 'modal').length,
      totalModals: activeScreens.where((s) => s.category == 'modal').length,
      totalRealEdges: edges.length,
      totalDecisions: scan.decisions.length,
      unlinkedClasses: unlinked,
      detectedTransitions: parentMap.entries.map((e) => '${e.value} -> ${e.key}').toList(),
    );

    return FigJamBoardData(
      title: '${scan.projectName} — 정보 구조도 (IA 트리)',
      mode: 'ia',
      nodes: nodes,
      edges: edges,
      verificationReport: report,
    );
  }

  /// Auto-generate a Charts & Graphs analytics board from project stats or sample metrics
  static FigJamBoardData generateChartBoard(String? projectRoot) {
    final scan = _scanProject(projectRoot);
    final screens = scan?.screens ?? [];
    final entryCnt = screens.where((s) => s.category == 'entry').length.toDouble();
    final screenCnt = screens.where((s) => s.category == 'screen').length.toDouble();
    final modalCnt = screens.where((s) => s.category == 'modal').length.toDouble();

    final hasReal = screens.isNotEmpty;
    return FigJamBoardData(
      title: hasReal ? '${scan!.projectName} — UX 구조 분석 차트' : '서비스 지표 및 UX 차트',
      mode: 'chart',
      nodes: [
        FigJamNode(
          id: 'chart_bar_1',
          title: hasReal ? '화면 유형별 분포 (막대 차트)' : '핵심 퍼널 전환율 (막대 차트)',
          subtitle: hasReal ? '앱 내 화면 · 팝업 · 시트 구성 현황' : '온보딩 → 핵심기능 → 재방문',
          type: FigJamNodeType.chart,
          x: 80,
          y: 80,
          width: 380,
          height: 270,
          colorValue: 0xFF0C8CE9,
          chartType: 'bar',
          chartItems: hasReal
              ? [
                  FigJamChartItem(label: '진입 화면', value: entryCnt == 0 ? 1 : entryCnt, colorValue: 0xFF0C8CE9),
                  FigJamChartItem(label: '핵심 화면', value: screenCnt == 0 ? 1 : screenCnt, colorValue: 0xFF10B981),
                  FigJamChartItem(label: '팝업/시트', value: modalCnt == 0 ? 1 : modalCnt, colorValue: 0xFF9747FF),
                ]
              : [
                  FigJamChartItem(label: '방문', value: 100, colorValue: 0xFF0C8CE9),
                  FigJamChartItem(label: '가입', value: 74, colorValue: 0xFF38BDF8),
                  FigJamChartItem(label: '핵심사용', value: 58, colorValue: 0xFF10B981),
                  FigJamChartItem(label: '유지', value: 42, colorValue: 0xFF9747FF),
                ],
        ),
        FigJamNode(
          id: 'chart_pie_1',
          title: '화면 비중 (도넛 차트)',
          subtitle: '카테고리별 비율 요약',
          type: FigJamNodeType.chart,
          x: 510,
          y: 80,
          width: 340,
          height: 270,
          colorValue: 0xFF9747FF,
          chartType: 'pie',
          chartItems: [
            FigJamChartItem(label: '핵심 화면', value: hasReal ? (screenCnt + entryCnt).clamp(1, 99) : 55, colorValue: 0xFF0C8CE9),
            FigJamChartItem(label: '팝업/시트', value: hasReal ? modalCnt.clamp(1, 99) : 25, colorValue: 0xFF9747FF),
            FigJamChartItem(label: '조건 분기', value: hasReal ? (scan!.decisions.length.toDouble()).clamp(1, 99) : 20, colorValue: 0xFF10B981),
          ],
        ),
        FigJamNode(
          id: 'chart_line_1',
          title: '월간 성장 추이 (Line Chart)',
          subtitle: 'MAU / 리텐션 트렌드',
          type: FigJamNodeType.chart,
          x: 80,
          y: 390,
          width: 440,
          height: 240,
          colorValue: 0xFF10B981,
          chartType: 'line',
          chartItems: [
            FigJamChartItem(label: 'W1', value: 28, colorValue: 0xFF10B981),
            FigJamChartItem(label: 'W2', value: 44, colorValue: 0xFF10B981),
            FigJamChartItem(label: 'W3', value: 61, colorValue: 0xFF10B981),
            FigJamChartItem(label: 'W4', value: 85, colorValue: 0xFF10B981),
            FigJamChartItem(label: 'W5', value: 96, colorValue: 0xFF10B981),
          ],
        ),
        FigJamNode(
          id: 'sticky_insight',
          title: 'UX 인사이트 메모',
          subtitle: '차트를 클릭해 우측 패널에서 항목/수치를 자유롭게 수정하거나 새 차트를 추가할 수 있습니다.',
          type: FigJamNodeType.sticky,
          x: 560,
          y: 410,
          width: 240,
          height: 150,
          colorValue: 0xFFFACC15,
        ),
      ],
      edges: [],
    );
  }

  static FigJamBoardData generateSampleFlowchartBoard() {
    return FigJamBoardData(
      title: 'New UX/UI Flowchart',
      mode: 'flowchart',
      nodes: [
        FigJamNode(
          id: 'n_start',
          title: '앱 진입 (Splash)',
          subtitle: 'lib/main.dart',
          type: FigJamNodeType.iaRoot,
          x: 80,
          y: 190,
          width: 200,
          height: 80,
          colorValue: 0xFF0C8CE9,
        ),
        FigJamNode(
          id: 'n_decision',
          title: '로그인 여부?',
          subtitle: 'Auth Check',
          type: FigJamNodeType.decision,
          x: 360,
          y: 175,
          width: 170,
          height: 110,
          colorValue: 0xFFF59E0B,
        ),
        FigJamNode(
          id: 'n_home',
          title: '홈 대시보드',
          subtitle: 'lib/screens/home_screen.dart',
          type: FigJamNodeType.screen,
          x: 620,
          y: 110,
          width: 210,
          height: 82,
          colorValue: 0xFF10B981,
        ),
        FigJamNode(
          id: 'n_login',
          title: '온보딩 / 로그인',
          subtitle: 'lib/screens/login_screen.dart',
          type: FigJamNodeType.screen,
          x: 620,
          y: 260,
          width: 210,
          height: 82,
          colorValue: 0xFF9747FF,
        ),
      ],
      edges: [
        FigJamEdge(id: 'e1', fromId: 'n_start', toId: 'n_decision', label: '초기화'),
        FigJamEdge(id: 'e2', fromId: 'n_decision', toId: 'n_home', label: 'Yes'),
        FigJamEdge(id: 'e3', fromId: 'n_decision', toId: 'n_login', label: 'No', isDashed: true),
      ],
    );
  }

  static FigJamBoardData generateSampleIaBoard() {
    return FigJamBoardData(
      title: 'New Information Architecture (IA)',
      mode: 'ia',
      nodes: [
        FigJamNode(
          id: 'ia_0',
          title: 'App Root',
          subtitle: '1.0 Architecture',
          type: FigJamNodeType.iaRoot,
          x: 420,
          y: 50,
          width: 220,
          height: 76,
          colorValue: 0xFF0C8CE9,
        ),
        FigJamNode(
          id: 'ia_1',
          title: '1. 홈 / 대시보드',
          subtitle: 'Tab 1',
          type: FigJamNodeType.action,
          x: 140,
          y: 200,
          width: 200,
          height: 68,
          colorValue: 0xFF10B981,
        ),
        FigJamNode(
          id: 'ia_2',
          title: '2. 분석 / 차트',
          subtitle: 'Tab 2',
          type: FigJamNodeType.action,
          x: 430,
          y: 200,
          width: 200,
          height: 68,
          colorValue: 0xFF9747FF,
        ),
        FigJamNode(
          id: 'ia_3',
          title: '3. 설정 / 프로필',
          subtitle: 'Tab 3',
          type: FigJamNodeType.action,
          x: 720,
          y: 200,
          width: 200,
          height: 68,
          colorValue: 0xFFF59E0B,
        ),
      ],
      edges: [
        FigJamEdge(id: 'ie1', fromId: 'ia_0', toId: 'ia_1'),
        FigJamEdge(id: 'ie2', fromId: 'ia_0', toId: 'ia_2'),
        FigJamEdge(id: 'ie3', fromId: 'ia_0', toId: 'ia_3'),
      ],
    );
  }

  static FigJamBoardData generateBlankBoard(String mode) {
    return FigJamBoardData(
      title: mode == 'ia'
          ? 'Untitled IA Diagram'
          : (mode == 'chart' ? 'Untitled Chart Board' : 'Untitled Flowchart'),
      mode: mode,
      nodes: [
        FigJamNode(
          id: 'blank_${DateTime.now().millisecondsSinceEpoch}',
          title: mode == 'chart' ? '새 차트' : (mode == 'ia' ? 'Root IA' : '시작 화면'),
          subtitle: mode == 'chart' ? '항목별 수치 비교' : '클릭하여 편집하세요',
          type: mode == 'chart'
              ? FigJamNodeType.chart
              : (mode == 'ia' ? FigJamNodeType.iaRoot : FigJamNodeType.screen),
          x: 240,
          y: 180,
          width: mode == 'chart' ? 360 : 210,
          height: mode == 'chart' ? 250 : 84,
          colorValue: 0xFF0C8CE9,
          chartType: 'bar',
          chartItems: mode == 'chart'
              ? [
                  FigJamChartItem(label: 'A', value: 45, colorValue: 0xFF0C8CE9),
                  FigJamChartItem(label: 'B', value: 80, colorValue: 0xFF10B981),
                  FigJamChartItem(label: 'C', value: 60, colorValue: 0xFF9747FF),
                ]
              : [],
        ),
      ],
      edges: [],
    );
  }
}
