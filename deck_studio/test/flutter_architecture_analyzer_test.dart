import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/utils/flutter_architecture_analyzer.dart';

void main() {
  group('FlutterArchitectureAnalyzer & FigJam Board', () {
    test('automatically scans real Flutter project routes into UX/UI Flowchart and IA Tree', () {
      final projectRoot = Directory.current.path;
      final flowBoard = FlutterArchitectureAnalyzer.generateFlowchartBoard(projectRoot);

      expect(flowBoard.mode, 'flowchart');
      expect(flowBoard.nodes.length, greaterThanOrEqualTo(3));
      expect(flowBoard.edges.length, greaterThanOrEqualTo(1));

      final mermaid = flowBoard.toMermaid();
      expect(mermaid, contains('flowchart LR'));
      expect(mermaid, contains('-->'));

      final iaBoard = FlutterArchitectureAnalyzer.generateIaTreeBoard(projectRoot);
      expect(iaBoard.mode, 'ia');
      expect(iaBoard.nodes.any((n) => n.type == FigJamNodeType.iaRoot), isTrue);
      expect(iaBoard.toMermaid(), contains('flowchart TD'));
    });

    test('generates blank boards and chart boards for manual drawing', () {
      final blankFlow = FlutterArchitectureAnalyzer.generateBlankBoard('flowchart');
      expect(blankFlow.nodes.length, 1);
      expect(blankFlow.edges, isEmpty);

      final chartBoard = FlutterArchitectureAnalyzer.generateChartBoard(Directory.current.path);
      expect(chartBoard.mode, 'chart');
      expect(chartBoard.nodes.where((n) => n.type == FigJamNodeType.chart).length, greaterThanOrEqualTo(3));
    });
  });
}
