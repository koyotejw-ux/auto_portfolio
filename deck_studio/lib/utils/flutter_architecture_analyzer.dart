import 'dart:io';

enum FigJamNodeType {
  screen,   // Rounded rectangle (UI Screen / Page)
  decision, // Diamond / Decision branch
  action,   // Pill / User Action or Process
  modal,    // Dashed / Elevated Modal / BottomSheet
  sticky,   // FigJam Sticky Note
  iaRoot,   // IA Root / Category header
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

class FigJamBoardData {
  String title;
  String mode; // 'flowchart', 'ia', 'chart'
  List<FigJamNode> nodes;
  List<FigJamEdge> edges;

  FigJamBoardData({
    required this.title,
    required this.mode,
    required this.nodes,
    required this.edges,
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

class _ScannedScreenInfo {
  final String className;
  final String displayName;
  final String filePath;
  final String category; // 'entry', 'screen', 'modal', 'tab'
  final List<String> outgoingTargets;

  _ScannedScreenInfo({
    required this.className,
    required this.displayName,
    required this.filePath,
    required this.category,
    required this.outgoingTargets,
  });
}

/// Static analyzer that scans a Flutter project's Dart files to automatically
/// extract screens, modals, navigation routes, and IA hierarchy for FigJam boards.
class FlutterArchitectureAnalyzer {
  static String _friendlyName(String className) {
    final cleaned = className
        .replaceAll(RegExp(r'(Screen|Page|View|Modal|Dialog|Sheet|Widget)$'), '')
        .trim();
    if (cleaned.isEmpty) return className;
    // Insert spaces before capitals
    return cleaned.replaceAllMapped(RegExp(r'(?<=[a-z])(?=[A-Z])'), (_) => ' ');
  }

  static List<_ScannedScreenInfo> _scanProject(String? projectRoot) {
    if (projectRoot == null || !Directory(projectRoot).existsSync()) return [];
    final libDir = Directory('$projectRoot/lib');
    if (!libDir.existsSync()) return [];

    final dartFiles = <File>[];
    for (final entity in libDir.listSync(recursive: true, followLinks: false)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        dartFiles.add(entity);
      }
    }

    // 1. Collect all Screen / Page / Modal / Dialog / Home widget classes
    final classMap = <String, File>{};
    final fileContents = <String, String>{};
    final classRegex = RegExp(
      r'class\s+([A-Z][a-zA-Z0-9_]*(?:Screen|Page|View|Modal|Dialog|Sheet|Home|App))\s+extends\s+(?:StatelessWidget|StatefulWidget|ConsumerWidget|ConsumerStatefulWidget)',
    );

    for (final f in dartFiles) {
      try {
        final content = f.readAsStringSync();
        fileContents[f.path] = content;
        for (final m in classRegex.allMatches(content)) {
          final cls = m.group(1)!;
          if (!cls.startsWith('_')) {
            classMap[cls] = f;
          }
        }
      } catch (_) {}
    }

    if (classMap.isEmpty) return [];

    // 2. Determine entry screen from main.dart (`home: const FooScreen()`)
    String? entryClass;
    final mainFile = dartFiles.where((f) => f.path.replaceAll(r'\', '/').endsWith('/main.dart')).firstOrNull;
    if (mainFile != null) {
      final mainText = fileContents[mainFile.path] ?? '';
      final homeMatch = RegExp(r'home\s*:\s*(?:const\s+)?([A-Z][a-zA-Z0-9_]+)\s*\(').firstMatch(mainText);
      if (homeMatch != null && classMap.containsKey(homeMatch.group(1))) {
        entryClass = homeMatch.group(1);
      }
    }

    // 3. Scan outgoing navigations / modal triggers between discovered classes
    final results = <_ScannedScreenInfo>[];
    final allClassNames = classMap.keys.toList();

    for (final entry in classMap.entries) {
      final cls = entry.key;
      final file = entry.value;
      final content = fileContents[file.path] ?? '';
      final relPath = file.path.replaceAll(r'\', '/').replaceFirst(projectRoot.replaceAll(r'\', '/'), '').replaceFirst(RegExp(r'^/'), '');

      final outgoing = <String>{};
      for (final target in allClassNames) {
        if (target == cls) continue;
        // Detect direct instantiation inside Navigator.push, showDialog, showModalBottomSheet, routes, or tabs
        if (RegExp('\\b$target\\s*\\(').hasMatch(content)) {
          outgoing.add(target);
        }
      }

      final lower = cls.toLowerCase();
      String category = 'screen';
      if (cls == entryClass || lower.contains('home') || lower.endsWith('app')) {
        category = 'entry';
      } else if (lower.contains('modal') || lower.contains('dialog') || lower.contains('sheet')) {
        category = 'modal';
      }

      results.add(_ScannedScreenInfo(
        className: cls,
        displayName: _friendlyName(cls),
        filePath: relPath,
        category: category,
        outgoingTargets: outgoing.toList(),
      ));
    }

    // Sort: entry first, then screens, then modals (cap at 18 nodes for clean layout)
    results.sort((a, b) {
      int rank(String c) => c == 'entry' ? 0 : (c == 'screen' ? 1 : 2);
      final r = rank(a.category).compareTo(rank(b.category));
      if (r != 0) return r;
      return b.outgoingTargets.length.compareTo(a.outgoingTargets.length);
    });

    return results.take(18).toList();
  }

  /// Auto-generate a UX/UI Flowchart from actual Flutter project routes & navigation calls
  static FigJamBoardData generateFlowchartBoard(String? projectRoot) {
    final scanned = _scanProject(projectRoot);
    if (scanned.isEmpty) {
      return generateSampleFlowchartBoard();
    }

    final nodes = <FigJamNode>[];
    final edges = <FigJamEdge>[];
    final classToNodeId = <String, String>{};

    // Group into columns: Col 0 = Entry, Col 1 = Core Screens, Col 2 = Modals / Sub-views
    final entries = scanned.where((s) => s.category == 'entry').toList();
    final screens = scanned.where((s) => s.category == 'screen').toList();
    final modals = scanned.where((s) => s.category == 'modal').toList();

    if (entries.isEmpty && screens.isNotEmpty) {
      entries.add(screens.removeAt(0));
    }

    // Place Entry column
    for (int i = 0; i < entries.length; i++) {
      final s = entries[i];
      final id = 'node_${s.className}';
      classToNodeId[s.className] = id;
      nodes.add(FigJamNode(
        id: id,
        title: s.displayName,
        subtitle: s.filePath,
        type: FigJamNodeType.iaRoot,
        x: 80,
        y: 120 + i * 160.0,
        width: 220,
        height: 86,
        colorValue: 0xFF0C8CE9,
        sourceFilePath: s.filePath,
      ));
    }

    // Place Core Screens column
    for (int i = 0; i < screens.length; i++) {
      final s = screens[i];
      final id = 'node_${s.className}';
      classToNodeId[s.className] = id;
      final col = i ~/ 5;
      final row = i % 5;
      nodes.add(FigJamNode(
        id: id,
        title: s.displayName,
        subtitle: s.filePath,
        type: FigJamNodeType.screen,
        x: 400 + col * 290.0,
        y: 80 + row * 145.0,
        width: 220,
        height: 84,
        colorValue: 0xFF10B981,
        sourceFilePath: s.filePath,
      ));
    }

    // Place Modals / Dialogs column
    final modalBaseX = screens.isEmpty ? 420.0 : 400.0 + ((screens.length - 1) ~/ 5 + 1) * 290.0;
    for (int i = 0; i < modals.length; i++) {
      final s = modals[i];
      final id = 'node_${s.className}';
      classToNodeId[s.className] = id;
      final col = i ~/ 6;
      final row = i % 6;
      nodes.add(FigJamNode(
        id: id,
        title: s.displayName,
        subtitle: s.filePath,
        type: FigJamNodeType.modal,
        x: modalBaseX + col * 270.0,
        y: 70 + row * 125.0,
        width: 215,
        height: 78,
        colorValue: 0xFF9747FF,
        sourceFilePath: s.filePath,
      ));
    }

    // Build actual navigation edges
    int edgeIdx = 0;
    final addedPairs = <String>{};
    for (final s in scanned) {
      final fromId = classToNodeId[s.className];
      if (fromId == null) continue;
      for (final target in s.outgoingTargets) {
        final toId = classToNodeId[target];
        if (toId == null) continue;
        final pairKey = '$fromId->$toId';
        if (addedPairs.contains(pairKey)) continue;
        addedPairs.add(pairKey);

        final isModalTarget = target.toLowerCase().contains('modal') ||
            target.toLowerCase().contains('dialog') ||
            target.toLowerCase().contains('sheet');
        edges.add(FigJamEdge(
          id: 'edge_${edgeIdx++}',
          fromId: fromId,
          toId: toId,
          label: isModalTarget ? 'Open Modal' : 'Navigate',
          isDashed: isModalTarget,
        ));
      }
    }

    // Connect orphan screens to primary entry so flowchart is readable
    if (entries.isNotEmpty) {
      final rootId = classToNodeId[entries.first.className]!;
      final connectedTargets = edges.map((e) => e.toId).toSet();
      for (final n in nodes) {
        if (n.id != rootId && !connectedTargets.contains(n.id)) {
          edges.add(FigJamEdge(
            id: 'edge_${edgeIdx++}',
            fromId: rootId,
            toId: n.id,
            label: n.type == FigJamNodeType.modal ? 'Modal' : 'Route',
            isDashed: n.type == FigJamNodeType.modal,
          ));
        }
      }
    }

    final projectName = projectRoot != null
        ? projectRoot.replaceAll(r'\', '/').split('/').where((s) => s.isNotEmpty).last
        : 'App';

    return FigJamBoardData(
      title: '$projectName — UX/UI Flowchart',
      mode: 'flowchart',
      nodes: nodes,
      edges: edges,
    );
  }

  /// Auto-generate a hierarchical Information Architecture (IA) Tree from Flutter project
  static FigJamBoardData generateIaTreeBoard(String? projectRoot) {
    final scanned = _scanProject(projectRoot);
    if (scanned.isEmpty) {
      return generateSampleIaBoard();
    }

    final projectName = projectRoot != null
        ? projectRoot.replaceAll(r'\', '/').split('/').where((s) => s.isNotEmpty).last
        : 'App';

    final nodes = <FigJamNode>[];
    final edges = <FigJamEdge>[];

    // Depth 0: App Root
    const rootId = 'ia_root';
    nodes.add(FigJamNode(
      id: rootId,
      title: '$projectName (Root IA)',
      subtitle: '${scanned.length}개 구현 화면/모달 감지',
      type: FigJamNodeType.iaRoot,
      x: 520,
      y: 40,
      width: 260,
      height: 78,
      colorValue: 0xFF0C8CE9,
    ));

    // Group into 1-Depth IA Categories: Main/Entry, Core Screens, Modals & Overlays
    final categories = <String, List<_ScannedScreenInfo>>{
      '1. Entry & Home': scanned.where((s) => s.category == 'entry').toList(),
      '2. Core Screens': scanned.where((s) => s.category == 'screen').toList(),
      '3. Modals & Flows': scanned.where((s) => s.category == 'modal').toList(),
    };
    categories.removeWhere((_, list) => list.isEmpty);

    int colIdx = 0;
    int edgeIdx = 0;
    final catCount = categories.length;
    final colWidth = 310.0;
    final startX = 650.0 - (catCount * colWidth) / 2.0 + 40.0;

    for (final catEntry in categories.entries) {
      final catId = 'ia_cat_$colIdx';
      final catX = startX + colIdx * colWidth;
      nodes.add(FigJamNode(
        id: catId,
        title: catEntry.key,
        subtitle: '${catEntry.value.length} items',
        type: FigJamNodeType.action,
        x: catX,
        y: 185,
        width: 220,
        height: 68,
        colorValue: colIdx == 0 ? 0xFF10B981 : (colIdx == 1 ? 0xFF0C8CE9 : 0xFF9747FF),
      ));
      edges.add(FigJamEdge(id: 'ia_e_${edgeIdx++}', fromId: rootId, toId: catId));

      for (int j = 0; j < catEntry.value.length; j++) {
        final s = catEntry.value[j];
        final leafId = 'ia_leaf_${colIdx}_$j';
        nodes.add(FigJamNode(
          id: leafId,
          title: s.displayName,
          subtitle: s.filePath,
          type: s.category == 'modal' ? FigJamNodeType.modal : FigJamNodeType.screen,
          x: catX,
          y: 305 + j * 104.0,
          width: 220,
          height: 74,
          colorValue: 0xFF38BDF8,
          sourceFilePath: s.filePath,
        ));
        edges.add(FigJamEdge(
          id: 'ia_e_${edgeIdx++}',
          fromId: catId,
          toId: leafId,
          isDashed: s.category == 'modal',
        ));
      }
      colIdx++;
    }

    return FigJamBoardData(
      title: '$projectName — Information Architecture (IA)',
      mode: 'ia',
      nodes: nodes,
      edges: edges,
    );
  }

  /// Auto-generate a Charts & Graphs analytics board from project stats or sample metrics
  static FigJamBoardData generateChartBoard(String? projectRoot) {
    final scanned = _scanProject(projectRoot);
    final entryCnt = scanned.where((s) => s.category == 'entry').length.toDouble();
    final screenCnt = scanned.where((s) => s.category == 'screen').length.toDouble();
    final modalCnt = scanned.where((s) => s.category == 'modal').length.toDouble();

    final hasReal = scanned.isNotEmpty;
    return FigJamBoardData(
      title: hasReal ? 'Project UX Architecture Analytics' : 'Product Metrics & Charts',
      mode: 'chart',
      nodes: [
        FigJamNode(
          id: 'chart_bar_1',
          title: hasReal ? '화면 구성 분포 (Bar Chart)' : '핵심 퍼널 전환율 (Bar Chart)',
          subtitle: hasReal ? '자동 분석된 Flutter UI 구성요소' : '온보딩 → 핵심기능 → 재방문',
          type: FigJamNodeType.chart,
          x: 80,
          y: 80,
          width: 380,
          height: 270,
          colorValue: 0xFF0C8CE9,
          chartType: 'bar',
          chartItems: hasReal
              ? [
                  FigJamChartItem(label: 'Entry', value: entryCnt == 0 ? 1 : entryCnt, colorValue: 0xFF0C8CE9),
                  FigJamChartItem(label: 'Screens', value: screenCnt == 0 ? 2 : screenCnt, colorValue: 0xFF10B981),
                  FigJamChartItem(label: 'Modals', value: modalCnt == 0 ? 1 : modalCnt, colorValue: 0xFF9747FF),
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
          title: '화면 비중 (Donut Chart)',
          subtitle: '카테고리별 비율 요약',
          type: FigJamNodeType.chart,
          x: 510,
          y: 80,
          width: 340,
          height: 270,
          colorValue: 0xFF9747FF,
          chartType: 'pie',
          chartItems: [
            FigJamChartItem(label: 'Core UI', value: hasReal ? (screenCnt + entryCnt).clamp(1, 99) : 55, colorValue: 0xFF0C8CE9),
            FigJamChartItem(label: 'Modals', value: hasReal ? modalCnt.clamp(1, 99) : 25, colorValue: 0xFF9747FF),
            FigJamChartItem(label: 'Settings', value: 20, colorValue: 0xFF10B981),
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
