import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/utils/flutter_architecture_analyzer.dart';
import 'package:deck_studio/widgets/figjam_studio_modal.dart';

void main() {
  group('FlutterArchitectureAnalyzer — Ground Truth Cross-Verification', () {
    test('1:1 cross-verifies average_down_calculator real routes, branches, panels, and IA tree', () {
      const targetRoot = r'D:\097.flutter_project\average_down_calculator';
      if (!Directory(targetRoot).existsSync()) return;

      final flow = FlutterArchitectureAnalyzer.generateFlowchartBoard(targetRoot);
      final report = flow.verificationReport;
      expect(report, isNotNull);
      expect(report!.entryClass, 'MyApp');

      // 1. Verify all real core screens AND bottom-sheet panel (AiVoicePanel) are captured
      final classes = flow.nodes.map((n) => n.className).whereType<String>().toSet();
      expect(
        classes,
        containsAll([
          'MyApp',
          'HomeScreen',
          'OnboardingScreen',
          'SimulatorScreen',
          'ScenarioHistoryScreen',
          'PortfolioReportScreen',
          'SettingsScreen',
          'HelpScreen',
          'AiVoicePanel',
        ]),
      );

      // 2. Verify real ternary decision diamond (`hasSeenOnboarding?`) is generated
      final decisionNodes = flow.nodes.where((n) => n.type == FigJamNodeType.decision).toList();
      expect(decisionNodes.any((d) => d.title.contains('hasSeenOnboarding')), isTrue);

      // Helper to check directed edge between two classes
      FigJamEdge? findEdge(String fromCls, String toCls) {
        final fromId = 'node_$fromCls';
        final toId = 'node_$toCls';
        for (final e in flow.edges) {
          if (e.fromId == fromId && e.toId == toId) return e;
        }
        return null;
      }

      // 3. Verify exact real navigation transitions & transition types
      expect(findEdge('OnboardingScreen', 'HomeScreen')?.label, 'Replace');
      expect(findEdge('HomeScreen', 'SimulatorScreen')?.label, 'Push');
      expect(findEdge('HomeScreen', 'ScenarioHistoryScreen')?.label, 'Push');
      expect(findEdge('HomeScreen', 'PortfolioReportScreen')?.label, 'Push');
      expect(findEdge('HomeScreen', 'SettingsScreen')?.label, 'Push');
      expect(findEdge('HomeScreen', 'HelpScreen')?.label, 'Push');

      final aiSheetEdge = findEdge('HomeScreen', 'AiVoicePanel');
      expect(aiSheetEdge, isNotNull);
      expect(aiSheetEdge!.label, 'Bottom Sheet');
      expect(aiSheetEdge.isDashed, isTrue);

      expect(findEdge('AiVoicePanel', 'SimulatorScreen')?.label, 'Push');
      expect(findEdge('ScenarioHistoryScreen', 'SimulatorScreen')?.label, 'Push');
      expect(findEdge('SettingsScreen', 'OnboardingScreen')?.label, 'Push');
      expect(findEdge('SettingsScreen', 'HelpScreen')?.label, 'Push');

      // 4. Verify non-overlapping BFS layout coordinates
      for (int i = 0; i < flow.nodes.length; i++) {
        for (int j = i + 1; j < flow.nodes.length; j++) {
          final a = flow.nodes[i];
          final b = flow.nodes[j];
          final overlapX = (a.x - b.x).abs() < 10;
          final overlapY = (a.y - b.y).abs() < 10;
          expect(overlapX && overlapY, isFalse, reason: 'Nodes ${a.id} and ${b.id} overlap!');
        }
      }

      // 5. Verify IA Tree BFS hierarchy & unlinked auxiliary screen detection
      final ia = FlutterArchitectureAnalyzer.generateIaTreeBoard(targetRoot);
      expect(ia.mode, 'ia');
      expect(ia.nodes.any((n) => n.id == 'ia_MyApp' && n.type == FigJamNodeType.iaRoot), isTrue);
      expect(ia.nodes.any((n) => n.id == 'ia_HomeScreen'), isTrue);
      expect(ia.nodes.any((n) => n.id == 'ia_AiVoicePanel'), isTrue);
      expect(ia.toMermaid(), contains('flowchart TD'));
    });

    test('scans DeckStudio itself into Flowchart, IA Tree, and Chart boards', () {
      final projectRoot = Directory.current.path;
      final flowBoard = FlutterArchitectureAnalyzer.generateFlowchartBoard(projectRoot);
      expect(flowBoard.nodes.length, greaterThanOrEqualTo(5));
      expect(flowBoard.edges.length, greaterThanOrEqualTo(4));
      expect(flowBoard.toMermaid(), contains('flowchart LR'));

      final blankFlow = FlutterArchitectureAnalyzer.generateBlankBoard('flowchart');
      expect(blankFlow.nodes.length, 1);
      expect(blankFlow.edges, isEmpty);

      final chartBoard = FlutterArchitectureAnalyzer.generateChartBoard(projectRoot);
      expect(chartBoard.nodes.where((n) => n.type == FigJamNodeType.chart).length, greaterThanOrEqualTo(3));
    });

    testWidgets('renders FigJamStudioModal with real Flutter project across Flowchart, IA, and Chart tabs',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;

      const targetRoot = r'D:\097.flutter_project\average_down_calculator';
      final root = Directory(targetRoot).existsSync() ? targetRoot : Directory.current.path;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: FigJamStudioModal(projectRoot: root, initialMode: 'flowchart'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Flowchart mode + Cross-Verification badge rendered cleanly
      expect(find.text('FigJam Studio'), findsOneWidget);
      expect(find.text('실제 코드 경로 교차검증 완료'), findsOneWidget);

      // Switch to IA Tree tab
      await tester.tap(find.text('IA Tree'));
      await tester.pumpAndSettle();
      expect(find.text('실제 코드 경로 교차검증 완료'), findsOneWidget);

      // Switch to Charts & Graphs tab
      await tester.tap(find.text('Charts & Graphs'));
      await tester.pumpAndSettle();
      expect(find.text('막대차트'), findsOneWidget);

      addTearDown(tester.view.resetPhysicalSize);
    });
  });
}
