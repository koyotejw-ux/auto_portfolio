import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/utils/react_project_parser.dart';
import 'package:deck_studio/utils/flutter_architecture_analyzer.dart';

void main() {
  group('ReactProjectParser — Load, Edit, 2-Way Sync & FigJam IA', () {
    test('detects React project, parses TSX UI into slides, syncs edits back to TSX, and builds FigJam Flowchart/IA', () {
      final tempDir = Directory.systemTemp.createTempSync('deck_react_test_');
      try {
        File('${tempDir.path}/package.json').writeAsStringSync('''
{
  "name": "my-react-saas",
  "dependencies": {
    "react": "^18.3.0",
    "react-dom": "^18.3.0"
  }
}
''');
        Directory('${tempDir.path}/src/pages').createSync(recursive: true);

        File('${tempDir.path}/src/App.tsx').writeAsStringSync('''
import HomePage from './pages/HomePage';
import SettingsPage from './pages/SettingsPage';
export default function App() {
  return (
    <div className="bg-slate-900">
      <h1>My React SaaS</h1>
      <HomePage />
      <SettingsPage />
    </div>
  );
}
''');

        final homeFile = File('${tempDir.path}/src/pages/HomePage.tsx')
          ..writeAsStringSync('''
export default function HomePage() {
  return (
    <div className="bg-slate-900">
      <h1>대시보드 메인</h1>
      <p>실시간 지표를 한눈에 확인하세요</p>
      <button className="bg-blue-600">지금 시작하기</button>
      <input placeholder="검색어를 입력하세요" />
    </div>
  );
}
''');

        File('${tempDir.path}/src/pages/SettingsPage.tsx').writeAsStringSync('''
export default function SettingsPage() {
  return (
    <div className="bg-slate-900">
      <h2>환경 설정</h2>
      <button className="bg-emerald-600">변경사항 저장</button>
    </div>
  );
}
''');

        // 1. Detect & Parse
        expect(ReactProjectParser.isReactProject(tempDir.path), isTrue);
        final proj = ReactProjectParser.parseProject(tempDir.path);
        expect(proj.title, 'my-react-saas (React)');
        expect(proj.slides.length, 3);

        // 2. Edit UI text on canvas & 2-way sync back to HomePage.tsx
        final homeSlide = proj.slides.firstWhere((s) => s.title.contains('HomePage'));
        final titleElem = homeSlide.elements.firstWhere((e) => e.props['title'] == '대시보드 메인');
        titleElem.props['title'] = '실시간 통합 대시보드';

        final updatedCount = ReactProjectParser.saveChangesToReactFiles(proj);
        expect(updatedCount, 1);
        expect(homeFile.readAsStringSync(), contains('실시간 통합 대시보드'));

        // 3. Auto-generate FigJam Flowchart & IA Tree from React routes/components
        final flow = FlutterArchitectureAnalyzer.generateFlowchartBoard(tempDir.path);
        expect(flow.nodes.length, 3);
        expect(flow.edges.length, greaterThanOrEqualTo(2));

        final ia = FlutterArchitectureAnalyzer.generateIaTreeBoard(tempDir.path);
        expect(ia.mode, 'ia');
        expect(ia.nodes.length, 3);
      } finally {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      }
    });
  });
}
