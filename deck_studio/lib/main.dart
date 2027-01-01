import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'models/deck_model.dart';
import 'models/multagi_template.dart';
import 'widgets/canvas_editor.dart';
import 'widgets/inspector_panel.dart';
import 'widgets/figma_toolbar.dart';
import 'widgets/element_library_modal.dart';
import 'widgets/design_system_library_modal.dart';
import 'widgets/figma_layers_panel.dart';
import 'widgets/figma_assets_panel.dart';
import 'widgets/flutter_project_loader_modal.dart';
import 'widgets/flutter_build_modal.dart';
import 'widgets/version_history_modal.dart';
import 'widgets/ai_agent_panel.dart';
import 'widgets/figma_import_modal.dart';
import 'widgets/figma_shortcuts_modal.dart';
import 'widgets/store_mockup_screenshot_modal.dart';
import 'widgets/google_play_console_studio_modal.dart';
import 'widgets/figjam_studio_modal.dart';
import 'widgets/studio_3d_modal.dart';
import 'widgets/map_3d_editor_modal.dart';
import 'widgets/unity_ui_editor_modal.dart';
import 'widgets/animation_studio_modal.dart';
import 'widgets/command_palette_modal.dart';
import 'widgets/prototype_player_modal.dart';
import 'utils/flutter_project_parser.dart';
import 'utils/react_project_parser.dart';
import 'utils/all_in_one_exporter.dart';
import 'utils/flutter_live_capture_service.dart';
import 'utils/auto_recovery_service.dart';
import 'utils/design_system_sync_service.dart';
import 'utils/flutter_hot_reload_service.dart';
import 'utils/unity_ui_editor_service.dart';

void main() {
  runApp(const DeckStudioApp());
}

class DeckStudioApp extends StatelessWidget {
  const DeckStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DeckStudio - Portfolio Deck Builder',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0C8CE9),
          brightness: Brightness.dark,
          primary: const Color(0xFF0C8CE9),
          surface: const Color(0xFF2C2C2C),
        ),
        fontFamily: 'Pretendard',
        scaffoldBackgroundColor: const Color(0xFF1E1E1E),
      ),
      home: const DeckStudioHomeScreen(),
    );
  }
}

class DeckStudioHomeScreen extends StatefulWidget {
  const DeckStudioHomeScreen({super.key});

  @override
  State<DeckStudioHomeScreen> createState() => DeckStudioHomeScreenState();
}

class DeckStudioHomeScreenState extends State<DeckStudioHomeScreen> {
  late PortfolioProject _project;
  int _activeSlideIndex = 0;
  DeckElement? _selectedElement;
  Set<String> _selectedElementIds = {};

  DeckElement? get selectedElement => _selectedElement;
  PortfolioProject get project => _project;
  int get activeSlideIndex => _activeSlideIndex;

  void loadProjectDirectly(PortfolioProject newProject) {
    _recordUndoState();
    setState(() {
      _project = newProject;
      _activeSlideIndex = 0;
      _selectedElement = null;
      _selectedElementIds.clear();
    });
  }

  // Figma Toolbar Mode & Undo/Redo Stacks
  FigmaToolMode _currentToolMode = FigmaToolMode.select;
  int _viewportResetToken = 0;
  final List<String> _undoStack = [];
  final List<String> _redoStack = [];
  double _zoomScale = 0.55;
  DeckElement? _clipboardElement;
  DeckTextStyle? _clipboardTextStyle;
  DeckBoxStyle? _clipboardBoxStyle;
  final FocusNode _keyboardFocusNode = FocusNode();
  bool _showLayoutGrid = false;
  bool _showRulers = true;
  bool _showUiPanels = true; // Ctrl + \ (Figma Toggle UI)
  int _leftSidebarTabIndex = 0; // 0: Layers, 1: Assets (Design System)
  int _rightSidebarTabIndex = 0; // 0: Inspector, 1: AI Agent (Gemini/Claude/ChatGPT)
  bool _isPagesExpanded = true; // Figma-style collapsible Pages header in Layers tab
  String? _loadedFlutterProjectPath;

  @override
  void initState() {
    super.initState();
    // Power-loss / Crash Auto-Recovery: restore latest local editing session automatically if present!
    final recovered = AutoRecoveryService.loadLatestSession();
    if (recovered != null) {
      _project = recovered.project;
      _activeSlideIndex = recovered.activeSlideIndex;
      _loadedFlutterProjectPath = recovered.loadedFlutterProjectPath;
      if (recovered.tokens != null) {
        DesignSystemSyncService.activeTokens = recovered.tokens!;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final t = recovered.savedAt;
        final timeStr = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('⚡ 이전 편집 세션이 자동 복구되었습니다! (마지막 자동저장: $timeStr)'),
            backgroundColor: const Color(0xFF0052FF),
            duration: const Duration(seconds: 3),
          ),
        );
      });
    } else {
      // Default load Smart DCA (물타기 계산기) 12-slide full portfolio deck
      _project = MultagiProjectTemplate.createSmartDcaProject();
    }
  }

  DeckSlide get _currentSlide => _project.slides[_activeSlideIndex];

  void _recordUndoState() {
    try {
      final jsonState = jsonEncode(_project.toJson());
      _undoStack.add(jsonState);
      if (_undoStack.length > 30) {
        _undoStack.removeAt(0);
      }
      _redoStack.clear();
      // Continuously persist active session locally for crash/power-loss resilience
      AutoRecoveryService.scheduleAutoSave(
        project: _project,
        activeSlideIndex: _activeSlideIndex,
        loadedFlutterProjectPath: _loadedFlutterProjectPath,
      );
    } catch (_) {}
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    try {
      final currentState = jsonEncode(_project.toJson());
      _redoStack.add(currentState);
      final lastState = _undoStack.removeLast();
      setState(() {
        _project = PortfolioProject.fromJson(jsonDecode(lastState));
        if (_activeSlideIndex >= _project.slides.length) {
          _activeSlideIndex = _project.slides.length - 1;
        }
        _selectedElement = null;
      });
    } catch (_) {}
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    try {
      final currentState = jsonEncode(_project.toJson());
      _undoStack.add(currentState);
      final nextState = _redoStack.removeLast();
      setState(() {
        _project = PortfolioProject.fromJson(jsonDecode(nextState));
        if (_activeSlideIndex >= _project.slides.length) {
          _activeSlideIndex = _project.slides.length - 1;
        }
        _selectedElement = null;
      });
    } catch (_) {}
  }

  void _addNewSlide() {
    _recordUndoState();
    setState(() {
      final newPageNum = _project.slides.length + 1;
      _project.slides.add(DeckSlide(
        id: 'slide_$newPageNum',
        title: '$newPageNum. Custom Section',
        pageNumber: newPageNum,
        backgroundColor: const Color(0xFFF8FAFC),
        elements: [
          DeckElement(
            id: 'header_$newPageNum',
            type: ElementType.header,
            name: '상단 헤더',
            x: 100,
            y: 70,
            width: 1720,
            height: 60,
            props: {
              'badge': '0$newPageNum CORE FEATURE',
              'meta': 'Portfolio Architecture · Custom Section Spec',
            },
          ),
          DeckElement(
            id: 'title_$newPageNum',
            type: ElementType.text,
            name: '타이틀 텍스트',
            x: 100,
            y: 150,
            width: 1000,
            height: 120,
            props: {
              'titleBlack': '사용자 경험을 혁신하는 ',
              'titleBlue': '새로운 기능 섹션',
              'subtitle': '포트폴리오의 논리와 디자인 의도를 자유롭게 정의하고 커스텀하세요.',
            },
          ),
        ],
      ));
      _activeSlideIndex = _project.slides.length - 1;
      _selectedElement = null;
    });
  }

  void _saveChangesToFlutterFiles() {
    _recordUndoState();
    final updatedDart = FlutterProjectParser.saveChangesToFlutterProject(_project);
    final updatedReact = ReactProjectParser.saveChangesToReactFiles(_project);
    final totalUpdated = updatedDart + updatedReact;
    if (totalUpdated > 0) {
      FlutterHotReloadService.instance.hotReload();
      final label = updatedReact > 0 && updatedDart == 0
          ? '총 $updatedReact개의 React (TSX/JSX) 소스 항목이 원본 파일에 실시간 저장되었습니다!'
          : '총 $totalUpdated개의 소스 파일(Flutter/React)에 수정사항이 실시간 반영 저장되었습니다!';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(label)),
            ],
          ),
          backgroundColor: const Color(0xFF10B981),
          duration: const Duration(seconds: 3),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('변경된 UI 텍스트나 속성이 없거나 원본 소스 파일과 이미 일치합니다.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _openReactProjectLoader() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'React 프로젝트의 package.json 또는 .tsx/.jsx 파일 선택',
      type: FileType.custom,
      allowedExtensions: ['json', 'tsx', 'jsx', 'js'],
    );
    if (picked.isEmpty || picked.first.path == null) return;

    Directory cur = File(picked.first.path!).parent;
    String? reactRoot;
    for (int i = 0; i < 6; i++) {
      if (ReactProjectParser.isReactProject(cur.path)) {
        reactRoot = cur.path;
        break;
      }
      if (cur.parent.path == cur.path) break;
      cur = cur.parent;
    }

    if (!mounted) return;
    if (reactRoot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('선택한 위치에서 React 프로젝트(package.json)를 찾지 못했습니다.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final reactProject = ReactProjectParser.parseProject(reactRoot);
    _recordUndoState();
    setState(() {
      _loadedFlutterProjectPath = reactRoot;
      _project = reactProject;
      _activeSlideIndex = 0;
      _selectedElement = null;
      _selectedElementIds.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('⚛️ React 프로젝트 [${reactProject.title}] 불러오기 완료! (${reactProject.slides.length}개 화면 · Ctrl+S 원본 양방향 저장 지원)'),
        backgroundColor: const Color(0xFF0C8CE9),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
          label: 'IA / Flowchart 열기',
          textColor: Colors.white,
          onPressed: () => _openFigJamStudioModal(initialMode: 'flowchart'),
        ),
      ),
    );
  }

  void _openFlutterProjectLoader() {
    showDialog(
      context: context,
      builder: (ctx) => FlutterProjectLoaderModal(
        onProjectPathSelected: (path) {
          _loadedFlutterProjectPath = path;
        },
        onProjectLoaded: (loadedProject) {
          _recordUndoState();
          setState(() {
            _project = loadedProject;
            _activeSlideIndex = 0;
            _selectedElement = null;
            _selectedElementIds.clear();
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Flutter 프로젝트 [${loadedProject.title}] 불러오기 완료! (${loadedProject.slides.length}개 화면) — UX Flowchart/IA 자동 분석 준비됨'),
              backgroundColor: const Color(0xFF10B981),
              duration: const Duration(seconds: 6),
              action: SnackBarAction(
                label: 'IA / Flowchart 열기',
                textColor: Colors.white,
                onPressed: () => _openFigJamStudioModal(initialMode: 'flowchart'),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openFigmaImportModal() {
    showDialog(
      context: context,
      builder: (ctx) => FigmaImportModal(
        onImported: (figmaProject) {
          _recordUndoState();
          setState(() {
            _project = figmaProject;
            _activeSlideIndex = 0;
            _selectedElement = null;
            _selectedElementIds.clear();
          });
          AutoRecoveryService.saveNow(
            project: _project,
            activeSlideIndex: _activeSlideIndex,
            loadedFlutterProjectPath: _loadedFlutterProjectPath,
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🎨 [${figmaProject.title}] Figma 레이어를 성공적으로 가져왔습니다! (${figmaProject.slides.length}개 프레임)'),
              backgroundColor: const Color(0xFFA259FF),
              duration: const Duration(seconds: 3),
            ),
          );
        },
      ),
    );
  }

  void _openStoreMockupModal() {
    showDialog(
      context: context,
      builder: (ctx) => StoreMockupScreenshotModal(
        activeSlide: _currentSlide,
        projectRoot: _loadedFlutterProjectPath,
      ),
    );
  }

  void _openPlayConsoleStudioModal() {
    showDialog(
      context: context,
      builder: (ctx) => GooglePlayConsoleStudioModal(
        activeSlide: _currentSlide,
        projectRoot: _loadedFlutterProjectPath,
      ),
    );
  }

  void _openPrototypePlayer() {
    showDialog(
      context: context,
      builder: (ctx) => PrototypePlayerModal(
        project: _project,
        initialSlideIndex: _activeSlideIndex,
      ),
    );
  }

  Future<void> _exportAllInOnePackage() async {
    final res = await AllInOneExporter.exportAllInOnePackage(
      project: _project,
      projectRoot: _loadedFlutterProjectPath,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('📦 올인원 출시 & 포트폴리오 패키지(${res.files.length}개 파일) 생성 완료!\n${res.packageDir}'),
        backgroundColor: const Color(0xFF10B981),
        duration: const Duration(seconds: 6),
        action: Platform.isWindows
            ? SnackBarAction(
                label: '폴더 열기',
                textColor: Colors.white,
                onPressed: () => Process.run('explorer', [res.packageDir.replaceAll('/', r'\')]),
              )
            : null,
      ),
    );
  }

  void _openCommandPalette() {
    final actions = <CommandPaletteAction>[
      CommandPaletteAction(id: 'save', title: '원본 코드에 저장 (Flutter / React)', category: 'File', shortcut: 'Ctrl+S', icon: Icons.save_outlined, onExecute: _saveChangesToFlutterFiles),
      CommandPaletteAction(id: 'import_flutter', title: 'Flutter UI 프로젝트 불러오기', category: 'File', icon: Icons.folder_open_outlined, onExecute: _openFlutterProjectLoader),
      CommandPaletteAction(id: 'import_react', title: 'React 프로젝트 불러오기 (TSX/JSX/Next)', category: 'File', icon: Icons.code_rounded, onExecute: _openReactProjectLoader),
      CommandPaletteAction(id: 'import_figma', title: 'Figma URL 직접 가져오기', category: 'File', icon: Icons.link_rounded, onExecute: _openFigmaImportModal),
      CommandPaletteAction(id: 'present', title: '인터랙티브 프로토타입 실행 (Present)', category: 'Prototype', icon: Icons.play_arrow_rounded, onExecute: _openPrototypePlayer),
      CommandPaletteAction(id: 'figjam_flow', title: 'FigJam: 유저 플로우 (Flowchart) 자동 분석', category: 'FigJam', icon: Icons.alt_route_rounded, onExecute: () => _openFigJamStudioModal(initialMode: 'flowchart')),
      CommandPaletteAction(id: 'figjam_ia', title: 'FigJam: 정보 구조도 (IA 트리)', category: 'FigJam', icon: Icons.account_tree_outlined, onExecute: () => _openFigJamStudioModal(initialMode: 'ia')),
      CommandPaletteAction(id: 'figjam_chart', title: 'FigJam: UX 분석 차트 & 그래프', category: 'FigJam', icon: Icons.bar_chart_rounded, onExecute: () => _openFigJamStudioModal(initialMode: 'chart')),
      CommandPaletteAction(id: '3d', title: '3D 엔진 스튜디오 (Unity / Unreal / Blender / ZBrush)', category: 'Studio', icon: Icons.view_in_ar_rounded, onExecute: _open3DStudioModal),
      CommandPaletteAction(id: 'map_3d', title: '3D 맵 에디터 (chapters.json 웨이포인트 · 나무/지형지물 · 기믹 편집)', category: 'Studio', icon: Icons.terrain_rounded, onExecute: _open3DMapEditorModal),
      CommandPaletteAction(id: 'unity_ui', title: 'Unity 인게임 UI / HUD 비주얼 편집기 (unity_ui_layout.json)', category: 'Studio', icon: Icons.gamepad_rounded, onExecute: _openUnityUiEditorModal),
      CommandPaletteAction(id: 'figma_to_ugui', title: '현재 Figma 캔버스 → Unity uGUI로 즉시 변환', category: 'Export', icon: Icons.transform_rounded, onExecute: _convertActiveSlideToUnityUgui),
      CommandPaletteAction(id: 'hot_reload_toggle', title: 'Flutter 실시간 Hot Reload 실행/전송', category: 'Build', icon: Icons.bolt_rounded, onExecute: _triggerOrStartHotReload),
      CommandPaletteAction(id: 'distribute_h', title: '선택 요소 수평 간격 균등 분배 (3개 이상)', category: 'Arrange', icon: Icons.view_column_rounded, onExecute: () => _distributeSelected(horizontal: true)),
      CommandPaletteAction(id: 'distribute_v', title: '선택 요소 수직 간격 균등 분배 (3개 이상)', category: 'Arrange', icon: Icons.view_stream_rounded, onExecute: () => _distributeSelected(horizontal: false)),
      CommandPaletteAction(id: 'motion', title: '모션 / 애니메이션 스튜디오 (GIF · Lottie · Flutter)', category: 'Studio', icon: Icons.animation_rounded, onExecute: _openMotionStudioModal),
      CommandPaletteAction(id: 'play_console', title: 'Google Play 콘솔 올인원 스튜디오', category: 'Store', icon: Icons.storefront_outlined, onExecute: _openPlayConsoleStudioModal),
      CommandPaletteAction(id: 'mockup', title: '기기별 목업 스크린샷 추출', category: 'Store', icon: Icons.devices_outlined, onExecute: _openStoreMockupModal),
      CommandPaletteAction(id: 'all_in_one', title: '출시 & 포트폴리오 올인원 패키지 내보내기', category: 'Export', icon: Icons.inventory_2_outlined, onExecute: _exportAllInOnePackage),
      CommandPaletteAction(id: 'variables', title: 'Local Variables (디자인 시스템 & 토큰)', category: 'Design', icon: Icons.tune_rounded, onExecute: _openDesignSystemModal),
      CommandPaletteAction(id: 'build', title: 'Flutter 앱 빌드 (APK / AAB / Windows)', category: 'Build', icon: Icons.rocket_launch_outlined, onExecute: _openFlutterBuildModal),
      CommandPaletteAction(id: 'ai', title: 'AI 에이전트 패널 열기', category: 'AI', icon: Icons.auto_awesome, onExecute: () => setState(() { _showUiPanels = true; _rightSidebarTabIndex = 1; })),
      CommandPaletteAction(id: 'rulers', title: '캔버스 룰러(눈금자) 토글', category: 'View', shortcut: 'Shift+R', icon: Icons.straighten_rounded, onExecute: () => setState(() => _showRulers = !_showRulers)),
      CommandPaletteAction(id: 'grid', title: 'Layout Grid 토글', category: 'View', shortcut: 'Ctrl+Shift+4', icon: Icons.grid_on_rounded, onExecute: () => setState(() => _showLayoutGrid = !_showLayoutGrid)),
      CommandPaletteAction(id: 'shortcuts', title: 'Figma 전체 단축키 안내', category: 'Help', shortcut: 'Ctrl+/', icon: Icons.keyboard_outlined, onExecute: _showShortcutsDialog),
      ..._project.slides.asMap().entries.map((entry) => CommandPaletteAction(
            id: 'slide_${entry.key}',
            title: '슬라이드 이동: ${entry.value.title}',
            category: 'Page ${entry.key + 1}',
            icon: Icons.web_asset_outlined,
            onExecute: () => setState(() {
              _activeSlideIndex = entry.key;
              _selectedElement = null;
              _selectedElementIds.clear();
            }),
          )),
    ];

    showDialog(
      context: context,
      builder: (ctx) => CommandPaletteModal(actions: actions),
    );
  }

  void _openMotionStudioModal() {
    showDialog(
      context: context,
      builder: (ctx) => AnimationStudioModal(
        projectRoot: _loadedFlutterProjectPath,
        onInsertToCanvas: (motionElem) {
          _recordUndoState();
          setState(() {
            _currentSlide.elements.add(motionElem);
            _selectedElement = motionElem;
            _selectedElementIds = {motionElem.id};
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('모션 프로토타입 [${motionElem.name}]을 현재 슬라이드에 삽입했습니다!'),
              backgroundColor: const Color(0xFFF43F5E),
            ),
          );
        },
      ),
    );
  }

  void _open3DStudioModal() {
    showDialog(
      context: context,
      builder: (ctx) => Studio3DModal(
        workspaceRoot: _loadedFlutterProjectPath,
        onInsertToCanvas: (renderElem) {
          _recordUndoState();
          setState(() {
            _currentSlide.elements.add(renderElem);
            _selectedElement = renderElem;
            _selectedElementIds = {renderElem.id};
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('3D 씬 [${renderElem.name}]을 현재 슬라이드에 삽입했습니다!'),
              backgroundColor: const Color(0xFF0C8CE9),
            ),
          );
        },
      ),
    );
  }

  void _open3DMapEditorModal() {
    showDialog(
      context: context,
      builder: (ctx) => Map3DEditorModal(
        workspaceRoot: _loadedFlutterProjectPath,
        onInsertToCanvas: (mapElem) {
          _recordUndoState();
          setState(() {
            _currentSlide.elements.add(mapElem);
            _selectedElement = mapElem;
            _selectedElementIds = {mapElem.id};
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('3D 맵 [${mapElem.name}]을 현재 슬라이드에 삽입했습니다!'),
              backgroundColor: const Color(0xFF10B981),
            ),
          );
        },
      ),
    );
  }

  Future<void> _triggerOrStartHotReload() async {
    final hr = FlutterHotReloadService.instance;
    if (hr.isRunning) {
      hr.hotReload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚡ 실행 중인 Flutter 앱에 Hot Reload(r) 전송 완료!'), backgroundColor: Color(0xFF10B981)),
      );
      return;
    }
    final root = _loadedFlutterProjectPath;
    if (root == null || root.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먼저 Flutter 프로젝트를 불러온 뒤 Hot Reload를 시작해주세요.'), backgroundColor: Colors.orange),
      );
      return;
    }
    final ok = await hr.start(projectRoot: root, device: 'windows');
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? '🚀 Flutter 실시간 Hot Reload 세션 시작! ($root)' : '❌ Hot Reload 시작 실패 (pubspec.yaml 확인)'),
        backgroundColor: ok ? const Color(0xFF0C8CE9) : Colors.redAccent,
      ),
    );
  }

  void _distributeSelected({required bool horizontal}) {
    if (_selectedElementIds.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('간격 균등 분배는 3개 이상의 요소를 선택해야 합니다.'), duration: Duration(seconds: 2)),
      );
      return;
    }
    _recordUndoState();
    final ok = _currentSlide.distributeElements(_selectedElementIds, horizontal: horizontal);
    if (ok) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(horizontal ? '📐 선택 요소 수평 간격을 균등 분배했습니다.' : '📐 선택 요소 수직 간격을 균등 분배했습니다.'),
          backgroundColor: const Color(0xFF0C8CE9),
        ),
      );
    }
  }

  void _convertActiveSlideToUnityUgui() {
    final converted = UnityUiEditorService.convertDeckSlideToUnityUgui(
      _currentSlide,
      workspaceRoot: _loadedFlutterProjectPath,
    );
    _openUnityUiEditorModal(initialDoc: converted);
  }

  void _openUnityUiEditorModal({UnityUiDocument? initialDoc}) {
    showDialog(
      context: context,
      builder: (ctx) => UnityUiEditorModal(
        workspaceRoot: _loadedFlutterProjectPath,
        initialDocument: initialDoc,
        activeFigmaSlide: _currentSlide,
        onInsertToCanvas: (hudElem) {
          _recordUndoState();
          setState(() {
            _currentSlide.elements.add(hudElem);
            _selectedElement = hudElem;
            _selectedElementIds = {hudElem.id};
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Unity UI [${hudElem.name}]을 현재 슬라이드에 삽입했습니다!'),
              backgroundColor: const Color(0xFF9747FF),
            ),
          );
        },
      ),
    );
  }

  void _openFigJamStudioModal({String initialMode = 'flowchart'}) {
    showDialog(
      context: context,
      builder: (ctx) => FigJamStudioModal(
        projectRoot: _loadedFlutterProjectPath,
        initialMode: initialMode,
        onInsertToCanvas: (diagramElem) {
          _recordUndoState();
          setState(() {
            _currentSlide.elements.add(diagramElem);
            _selectedElement = diagramElem;
            _selectedElementIds = {diagramElem.id};
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('FigJam 다이어그램 [${diagramElem.name}]을 현재 슬라이드에 삽입했습니다!'),
              backgroundColor: const Color(0xFF0C8CE9),
            ),
          );
        },
      ),
    );
  }

  void _openFlutterBuildModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => FlutterBuildModal(
        currentProject: _project,
        initialProjectPath: _loadedFlutterProjectPath,
      ),
    );
  }

  void _openVersionHistoryModal() {
    showDialog(
      context: context,
      builder: (ctx) => VersionHistoryModal(
        currentProject: _project,
        projectRoot: _loadedFlutterProjectPath,
        onRestored: (restoredProject) {
          _recordUndoState();
          setState(() {
            _project = restoredProject;
            if (_activeSlideIndex >= _project.slides.length) {
              _activeSlideIndex = 0;
            }
            _selectedElement = null;
            _selectedElementIds.clear();
          });
        },
      ),
    );
  }

  Future<void> _recaptureCurrentSlide() async {
    String? sourceFilePath;
    for (final el in _currentSlide.elements) {
      final fp = el.props['sourceFilePath'] as String?;
      if (fp != null && File(fp).existsSync()) {
        sourceFilePath = fp;
        break;
      }
    }
    if (sourceFilePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('현재 슬라이드에 연결된 Flutter 원본 파일이 없습니다.')),
      );
      return;
    }

    final file = File(sourceFilePath);
    final root = _loadedFlutterProjectPath ?? FlutterProjectParser.findProjectRoot(file);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🔄 수정된 원본 코드로 실제 Flutter 화면을 다시 렌더링 캡처 중...'),
        backgroundColor: Color(0xFF0052FF),
        duration: Duration(seconds: 3),
      ),
    );

    await FlutterLiveCaptureService.captureScreens(
      projectRoot: root,
      screenFiles: [file],
    );

    final refreshed = FlutterProjectParser.parseDartFile(file);
    if (refreshed != null && mounted) {
      setState(() {
        _project.slides[_activeSlideIndex] = refreshed.toDeckSlide(_activeSlideIndex + 1);
        _selectedElement = null;
        _selectedElementIds.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ 최신 원본 코드 기준으로 실제 화면이 즉시 갱신되었습니다!'),
          backgroundColor: Color(0xFF10B981),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _showProjectSwitchDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('포트폴리오 프로젝트 전환', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              tileColor: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              leading: const Icon(Icons.calculate, color: Color(0xFF0052FF)),
              title: const Text('스마트 DCA (물타기 계산기) 12개 전 섹션', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
              subtitle: const Text('리서치, 페르소나, IA, 플로우차트, 와이어프레임, 디자인시스템, 0.2s 음성도크, 퀀트역산, 6대화면, 비즈니스임팩트, 라이브허브', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
              onTap: () {
                _recordUndoState();
                setState(() {
                  _project = MultagiProjectTemplate.createSmartDcaProject();
                  _activeSlideIndex = 0;
                  _selectedElement = null;
                });
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 12),
            ListTile(
              tileColor: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              leading: const Icon(Icons.qr_code_scanner, color: Color(0xFF06B6D4)),
              title: const Text('ZeroPass / 체크앤페이 엔터프라이즈 케이스스터디', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
              subtitle: const Text('1초 원터치 키오스크 UI, D-Day 수납, 3D 마스코트 패시 덱', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
              onTap: () {
                _recordUndoState();
                setState(() {
                  _project = PortfolioProject.createDefaultTemplate();
                  _activeSlideIndex = 0;
                  _selectedElement = null;
                });
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 12),
            ListTile(
              tileColor: const Color(0xFF0052FF).withOpacity(0.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: Color(0xFF0052FF)),
              ),
              leading: const Icon(Icons.folder_open, color: Color(0xFF38BDF8)),
              title: const Text('실제 Flutter 프로젝트 폴더에서 UI 불러오기', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
              subtitle: const Text('기존에 개발된 Flutter 앱의 Dart 소스 코드를 읽어와 원본 UI를 캔버스에 복원하고 수정 및 편집합니다.', style: TextStyle(color: Color(0xFF93C5FD), fontSize: 10)),
              onTap: () {
                Navigator.pop(ctx);
                _openFlutterProjectLoader();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openElementLibrary() {
    showDialog(
      context: context,
      builder: (ctx) => ElementLibraryModal(
        onSelectType: (type) {
          _insertElement(type);
        },
        onAddCustomElement: (customElem) {
          _recordUndoState();
          setState(() {
            _currentSlide.elements.add(customElem);
            _selectedElement = customElem;
            _selectedElementIds = {customElem.id};
          });
        },
      ),
    );
  }

  void _insertElement(ElementType type) {
    _recordUndoState();
    setState(() {
      final id = 'elem_${DateTime.now().millisecondsSinceEpoch}';
      late DeckElement newElem;

      switch (type) {
        case ElementType.text:
          newElem = DeckElement(
            id: id,
            type: type,
            name: '텍스트 레이블',
            x: 200,
            y: 200,
            width: 480,
            height: 100,
            props: {
              'category': 'HIGHLIGHT',
              'titleBlack': '핵심 가치 제안 ',
              'titleBlue': '강조 포인트',
              'subtitle': '상세한 UX 기획 배경 및 문제 해결 과정을 서술합니다.',
            },
          );
          break;
        case ElementType.shape:
          newElem = DeckElement(
            id: id,
            type: type,
            name: '컨테이너 / 카드',
            x: 240,
            y: 240,
            width: 460,
            height: 260,
            boxStyle: DeckBoxStyle(
              backgroundColor: Colors.white,
              borderColor: const Color(0xFFE2E8F0),
              borderWidth: 1.0,
              borderRadius: 16.0,
              padding: 20.0,
            ),
            props: {
              'title': '카드 컴포넌트',
              'desc': 'Figma처럼 자유롭게 스타일과 규격을 변경할 수 있는 다목적 카드 컨테이너입니다.',
            },
          );
          break;
        case ElementType.flowchart:
          newElem = DeckElement(
            id: id,
            type: type,
            name: '플로우차트 / 프로세스',
            x: 100,
            y: 360,
            width: 780,
            height: 440,
            props: {
              'items': [
                {'num': '01', 'tag': '원터치', 'title': '진입 및 탐색', 'desc': '직관적인 시작 단계'},
                {'num': '02', 'tag': '자동화', 'title': '핵심 작업 수행', 'desc': '마찰 없는 빠른 완결'},
                {'num': '03', 'tag': '안심 보관', 'title': '결과 동기화', 'desc': '실시간 메인 화면 반영'},
              ]
            },
          );
          break;
        case ElementType.kpiStrip:
          newElem = DeckElement(
            id: id,
            type: type,
            name: '하단 규격 바',
            x: 100,
            y: 840,
            width: 1720,
            height: 120,
            props: {
              'items': [
                {'title': '측정 지표 1', 'val': '0.8초', 'sub': '속도 혁신'},
                {'title': '측정 지표 2', 'val': '100%', 'sub': '무손실 안전성'},
                {'title': '측정 지표 3', 'val': '60 fps', 'sub': '무지연 렌더링'},
                {'title': '측정 지표 4', 'val': 'AAA', 'sub': '글로벌 표준'},
              ]
            },
          );
          break;
        case ElementType.donutChart:
          newElem = DeckElement(
            id: id,
            type: type,
            name: '도넛 차트 / 완성도 게이지',
            x: 960,
            y: 200,
            width: 500,
            height: 480,
            props: {
              'title': '시스템 완성도 지표',
              'percentage': 96.5,
              'stat1': '가이드라인 준수',
              'stat2': '고대비 최적화',
            },
          );
          break;
        case ElementType.designTokens:
          newElem = DeckElement(
            id: id,
            type: type,
            name: '디자인 토큰 시스템',
            x: 100,
            y: 200,
            width: 820,
            height: 580,
            props: {
              'colors': [
                {'name': 'Primary Blue', 'hex': '#0052FF'},
                {'name': 'Cyan Accent', 'hex': '#06B6D4'},
                {'name': 'Dark Obsidian', 'hex': '#0F172A'},
              ],
              'typography': [
                {'level': 'Display', 'size': '56px', 'sample': '헤드라인'},
                {'level': 'Body', 'size': '14px', 'sample': '본문 텍스트'},
              ]
            },
          );
          break;
        case ElementType.mockupPlaceholder:
          newElem = DeckElement(
            id: id,
            type: type,
            name: '목업 플레이스홀더',
            x: 960,
            y: 180,
            width: 800,
            height: 600,
            props: {
              'screenTitle': '모바일 앱 화면',
              'showMascot': false,
            },
          );
          break;
        default:
          newElem = DeckElement(
            id: id,
            type: type,
            name: '새 요소',
            x: 200,
            y: 200,
            width: 400,
            height: 200,
            props: {},
          );
      }

      _currentSlide.elements.add(newElem);
      _selectedElement = newElem;
    });
  }

  // --- Quick Figma Actions ---
  void _cutSelected() {
    final targets = _currentSlide.elements.where((e) => _selectedElementIds.contains(e.id)).toList();
    if (targets.isEmpty && _selectedElement != null) {
      targets.add(_selectedElement!);
    }
    if (targets.isEmpty) return;

    _copySelected();
    _recordUndoState();
    setState(() {
      for (final t in targets) {
        _currentSlide.elements.removeWhere((e) => e.id == t.id);
      }
      _selectedElement = null;
      _selectedElementIds = {};
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('요소 잘라내기 완료 (Ctrl+V로 원하는 위치에 붙여넣기)', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Color(0xFF0052FF),
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _copyProperties() {
    if (_selectedElement == null) return;
    _clipboardTextStyle = _selectedElement!.textStyle.copyWith();
    _clipboardBoxStyle = _selectedElement!.boxStyle.copyWith();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.palette, color: Colors.white, size: 16),
            const SizedBox(width: 8),
            Text(
              '[${_selectedElement!.name}] 속성/스타일 복사 완료! (Ctrl+Alt+V로 붙여넣기)',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0052FF),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _pasteProperties() {
    if (_clipboardTextStyle == null && _clipboardBoxStyle == null) return;
    final targets = _currentSlide.elements.where((e) => _selectedElementIds.contains(e.id)).toList();
    if (targets.isEmpty && _selectedElement != null) {
      targets.add(_selectedElement!);
    }
    if (targets.isEmpty) return;

    _recordUndoState();
    setState(() {
      for (final t in targets) {
        if (_clipboardTextStyle != null) {
          t.textStyle = _clipboardTextStyle!.copyWith();
        }
        if (_clipboardBoxStyle != null) {
          t.boxStyle = _clipboardBoxStyle!.copyWith();
        }
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${targets.length}개 요소에 스타일 및 속성 붙여넣기 완료!',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF10B981),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _copySelected() {
    if (_selectedElement == null) return;
    _clipboardElement = _selectedElement!.deepClone(deltaX: 0, deltaY: 0);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 16),
            const SizedBox(width: 8),
            Text(
              '컴포넌트 [${_selectedElement!.name}] 및 하위 요소(${_selectedElement!.children.length}개)가 클립보드에 복사되었습니다. (Ctrl+V로 붙여넣기)',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0052FF),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
    setState(() {});
  }

  void _pasteClipboard() {
    if (_clipboardElement == null) return;
    _recordUndoState();
    setState(() {
      // If copying a Main Component, pasting it creates a linked Instance
      final pasted = _clipboardElement!.deepClone(deltaX: 32.0, deltaY: 32.0, makeInstance: true);
      _currentSlide.elements.add(pasted);
      _selectedElement = pasted;
      _clipboardElement = pasted.deepClone(deltaX: 0, deltaY: 0, makeInstance: true);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _selectedElement!.componentId != null
              ? '컴포넌트 인스턴스 [${_selectedElement!.name}] 붙여넣기 완료!'
              : '요소 [${_selectedElement!.name}] 붙여넣기 완료!',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
        backgroundColor: _selectedElement!.componentId != null ? const Color(0xFF7C3AED) : const Color(0xFF0052FF),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _duplicateSelected() {
    if (_selectedElement == null) return;
    _recordUndoState();
    setState(() {
      // Duplicating a Component creates an Instance
      final duplicated = _selectedElement!.deepClone(deltaX: 24.0, deltaY: 24.0, makeInstance: true);
      _currentSlide.elements.add(duplicated);
      _selectedElement = duplicated;
    });
  }

  void _toggleMainComponent() {
    if (_selectedElement == null) return;
    _recordUndoState();
    setState(() {
      final elem = _selectedElement!;
      if (elem.isComponent) {
        elem.isComponent = false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('메인 컴포넌트 설정이 해제되었습니다.'),
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        elem.isComponent = true;
        elem.componentId = null; // Cannot be an instance of another if it is master
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.auto_awesome, color: Color(0xFFA78BFA), size: 16),
                const SizedBox(width: 8),
                Text('메인 컴포넌트 [${elem.name}] 생성 완료! (인스턴스 복제 가능)'),
              ],
            ),
            backgroundColor: const Color(0xFF7C3AED),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });
  }

  void _editMainComponent() {
    if (_selectedElement == null || _selectedElement!.componentId == null) return;
    final compId = _selectedElement!.componentId!;
    final master = _project.findMasterComponent(compId);
    if (master != null) {
      // Find which slide has the master component
      for (int i = 0; i < _project.slides.length; i++) {
        final slide = _project.slides[i];
        if (slide.elements.any((e) => e.id == compId)) {
          setState(() {
            _activeSlideIndex = i;
            _selectedElement = master;
            _selectedElementIds = {master.id};
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('메인 컴포넌트 [${master.name}] 로 이동하여 편집 모드로 진입했습니다.'),
              backgroundColor: const Color(0xFF7C3AED),
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
      }
    } else {
      // Master might be on external/deleted slide: offer to promote this instance to Master
      setState(() {
        _selectedElement!.isComponent = true;
        _selectedElement!.componentId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('원본 메인 컴포넌트를 찾을 수 없어 현재 요소를 새로운 메인 컴포넌트로 승격했습니다.'),
          backgroundColor: Color(0xFF7C3AED),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _detachInstance() {
    if (_selectedElement == null || _selectedElement!.componentId == null) return;
    _recordUndoState();
    setState(() {
      _selectedElement!.componentId = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('컴포넌트 인스턴스 연결이 분해(Detach)되었습니다.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _pushChangesToInstances() {
    if (_selectedElement == null) return;
    final master = _selectedElement!.isComponent
        ? _selectedElement!
        : (_selectedElement!.componentId != null
            ? _project.findMasterComponent(_selectedElement!.componentId!)
            : null);

    if (master == null) return;
    _recordUndoState();
    final updatedCount = _project.syncComponentInstances(master);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('컴포넌트 변경사항이 전체 슬라이드의 인스턴스($updatedCount개)에 일괄 동기화되었습니다!'),
        backgroundColor: const Color(0xFF7C3AED),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _deleteSelected() {
    final idsToDelete = <String>{
      ..._selectedElementIds,
      if (_selectedElement != null) _selectedElement!.id,
    };
    if (idsToDelete.isEmpty) return;
    _recordUndoState();
    setState(() {
      _currentSlide.elements.removeWhere((e) => idsToDelete.contains(e.id));
      _selectedElement = null;
      _selectedElementIds.clear();
    });
  }

  void _groupSelectedIntoAutoLayout(AutoLayoutDirection dir) {
    final targets = _currentSlide.elements.where((e) => _selectedElementIds.contains(e.id)).toList();
    if (targets.length < 2) return;

    _recordUndoState();
    double minX = targets.first.x;
    double minY = targets.first.y;
    for (final t in targets) {
      if (t.x < minX) minX = t.x;
      if (t.y < minY) minY = t.y;
    }

    // Sort children visually by axis
    if (dir == AutoLayoutDirection.horizontal) {
      targets.sort((a, b) => a.x.compareTo(b.x));
    } else {
      targets.sort((a, b) => a.y.compareTo(b.y));
    }

    final group = DeckElement(
      id: 'autolayout_${DateTime.now().microsecondsSinceEpoch}',
      type: ElementType.group,
      name: dir == AutoLayoutDirection.horizontal ? 'Auto Layout (가로)' : 'Auto Layout (세로)',
      x: minX,
      y: minY,
      width: 340,
      height: 120,
      autoLayoutDirection: dir,
      autoLayoutSpacing: 12.0,
      autoLayoutPadding: 12.0,
      autoLayoutAlignment: AutoLayoutAlignment.center,
      horizontalSizing: SizingMode.hug,
      verticalSizing: SizingMode.hug,
      boxStyle: DeckBoxStyle(
        backgroundColor: Colors.transparent,
        borderColor: const Color(0xFF38BDF8),
        borderWidth: 1.0,
        borderRadius: 12.0,
      ),
      props: {},
      children: targets,
    );
    group.applyAutoLayout();

    setState(() {
      final targetIds = targets.map((e) => e.id).toSet();
      _currentSlide.elements.removeWhere((e) => targetIds.contains(e.id));
      _currentSlide.elements.add(group);
      _selectedElement = group;
      _selectedElementIds = {group.id};
    });
  }

  void _ungroupSelectedElement() {
    final group = _selectedElement;
    if (group == null || group.type != ElementType.group) return;

    _recordUndoState();
    setState(() {
      final released = <DeckElement>[];
      for (final child in group.children) {
        child.x = group.x + child.x;
        child.y = group.y + child.y;
        released.add(child);
      }
      _currentSlide.elements.removeWhere((e) => e.id == group.id);
      _currentSlide.elements.addAll(released);
      _selectedElement = released.isNotEmpty ? released.first : null;
      _selectedElementIds = released.map((e) => e.id).toSet();
    });
  }

  void _alignSelectedBatch(String mode) {
    final targets = _currentSlide.elements.where((e) => _selectedElementIds.contains(e.id)).toList();
    if (targets.length < 2) return;

    _recordUndoState();
    setState(() {
      final minX = targets.map((e) => e.x).reduce((a, b) => a < b ? a : b);
      final maxRight = targets.map((e) => e.x + e.width).reduce((a, b) => a > b ? a : b);
      final minY = targets.map((e) => e.y).reduce((a, b) => a < b ? a : b);
      final maxBottom = targets.map((e) => e.y + e.height).reduce((a, b) => a > b ? a : b);

      switch (mode) {
        case 'left':
          for (final e in targets) {
            e.x = minX;
          }
          break;
        case 'right':
          for (final e in targets) {
            e.x = maxRight - e.width;
          }
          break;
        case 'hcenter':
          final cx = (minX + maxRight) / 2;
          for (final e in targets) {
            e.x = cx - e.width / 2;
          }
          break;
        case 'top':
          for (final e in targets) {
            e.y = minY;
          }
          break;
        case 'bottom':
          for (final e in targets) {
            e.y = maxBottom - e.height;
          }
          break;
        case 'vcenter':
          final cy = (minY + maxBottom) / 2;
          for (final e in targets) {
            e.y = cy - e.height / 2;
          }
          break;
        case 'distH':
          if (targets.length >= 3) {
            targets.sort((a, b) => a.x.compareTo(b.x));
            final totalW = targets.fold<double>(0, (s, e) => s + e.width);
            final gap = (maxRight - minX - totalW) / (targets.length - 1);
            double cur = minX;
            for (final e in targets) {
              e.x = cur;
              cur += e.width + gap;
            }
          }
          break;
        case 'distV':
          if (targets.length >= 3) {
            targets.sort((a, b) => a.y.compareTo(b.y));
            final totalH = targets.fold<double>(0, (s, e) => s + e.height);
            final gap = (maxBottom - minY - totalH) / (targets.length - 1);
            double cur = minY;
            for (final e in targets) {
              e.y = cur;
              cur += e.height + gap;
            }
          }
          break;
      }
    });
  }

  void _bringToFront() {
    if (_selectedElement == null) return;
    _recordUndoState();
    setState(() {
      final elem = _selectedElement!;
      _currentSlide.elements.removeWhere((e) => e.id == elem.id);
      _currentSlide.elements.add(elem);
    });
  }

  void _sendToBack() {
    if (_selectedElement == null) return;
    _recordUndoState();
    setState(() {
      final elem = _selectedElement!;
      _currentSlide.elements.removeWhere((e) => e.id == elem.id);
      _currentSlide.elements.insert(0, elem);
    });
  }

  void _groupSelected() {
    final targets = _currentSlide.elements.where((e) => _selectedElementIds.contains(e.id)).toList();
    if (targets.isEmpty && _selectedElement != null) {
      targets.add(_selectedElement!);
    }
    if (targets.isEmpty) return;

    _recordUndoState();
    setState(() {
      if (targets.length == 1) {
        final elem = targets.first;
        final index = _currentSlide.elements.indexOf(elem);
        if (index == -1) return;

        final group = DeckElement(
          id: 'group_${DateTime.now().millisecondsSinceEpoch}',
          type: ElementType.group,
          name: 'Frame · ${elem.name}',
          x: elem.x,
          y: elem.y,
          width: elem.width,
          height: elem.height,
          boxStyle: DeckBoxStyle(
            backgroundColor: Colors.transparent,
            borderColor: const Color(0xFF38BDF8),
            borderWidth: 1.0,
            borderRadius: 8.0,
          ),
          props: {},
          autoLayoutDirection: AutoLayoutDirection.none,
          children: [elem],
        );

        _currentSlide.elements[index] = group;
        _selectedElement = group;
        _selectedElementIds = {group.id};
      } else {
        // Multi-element grouping (Figma Ctrl+G)
        double minX = targets.first.x;
        double minY = targets.first.y;
        double maxX = targets.first.x + targets.first.width;
        double maxY = targets.first.y + targets.first.height;

        for (final t in targets) {
          if (t.x < minX) minX = t.x;
          if (t.y < minY) minY = t.y;
          if (t.x + t.width > maxX) maxX = t.x + t.width;
          if (t.y + t.height > maxY) maxY = t.y + t.height;
        }

        // Convert children coordinates relative to the new group
        final groupChildren = <DeckElement>[];
        for (final t in targets) {
          _currentSlide.elements.remove(t);
          t.x -= minX;
          t.y -= minY;
          groupChildren.add(t);
        }

        final group = DeckElement(
          id: 'group_${DateTime.now().millisecondsSinceEpoch}',
          type: ElementType.group,
          name: 'Group (${groupChildren.length} elements)',
          x: minX,
          y: minY,
          width: maxX - minX,
          height: maxY - minY,
          boxStyle: DeckBoxStyle(
            backgroundColor: Colors.transparent,
            borderColor: const Color(0xFF38BDF8),
            borderWidth: 1.0,
            borderRadius: 8.0,
          ),
          props: {},
          autoLayoutDirection: AutoLayoutDirection.none,
          children: groupChildren,
        );

        _currentSlide.elements.add(group);
        _selectedElement = group;
        _selectedElementIds = {group.id};
      }
    });
  }

  void _toggleAutoLayout() {
    final targets = _currentSlide.elements.where((e) => _selectedElementIds.contains(e.id)).toList();
    if (targets.isEmpty && _selectedElement != null) {
      targets.add(_selectedElement!);
    }
    if (targets.isEmpty) return;

    _recordUndoState();
    setState(() {
      if (targets.length == 1) {
        final elem = targets.first;
        if (elem.autoLayoutDirection == AutoLayoutDirection.none) {
          elem.autoLayoutDirection = AutoLayoutDirection.horizontal;
          elem.type = ElementType.group;
          elem.name = elem.name.startsWith('AutoLayout') ? elem.name : 'AutoLayout · ${elem.name}';
          elem.applyAutoLayout();
        } else if (elem.autoLayoutDirection == AutoLayoutDirection.horizontal) {
          elem.autoLayoutDirection = AutoLayoutDirection.vertical;
          elem.applyAutoLayout();
        } else {
          elem.autoLayoutDirection = AutoLayoutDirection.none;
        }
      } else {
        // Multi-elements Shift+A: AutoLayout Group Frame
        _groupSelected();
        final group = _selectedElement;
        if (group != null) {
          group.autoLayoutDirection = AutoLayoutDirection.horizontal;
          group.name = 'AutoLayout (${group.children.length} elements)';
          group.applyAutoLayout();
        }
      }
    });
  }

  void _ungroupSelected() {
    if (_selectedElement == null) return;
    final parent = _selectedElement!;

    // Check if it's a Figma Group with children
    if (parent.children.isNotEmpty) {
      _recordUndoState();
      setState(() {
        final index = _currentSlide.elements.indexOf(parent);
        for (final child in parent.children) {
          child.x = parent.x + child.x;
          child.y = parent.y + child.y;
        }
        if (index != -1) {
          _currentSlide.elements.removeAt(index);
          _currentSlide.elements.insertAll(index, parent.children);
          _selectedElement = parent.children.first;
        }
      });
      return;
    }

    // Check legacy composite items
    final items = parent.props['items'];
    if (items is! List || items.isEmpty) return;

    _recordUndoState();
    setState(() {
      final index = _currentSlide.elements.indexOf(parent);
      final newElements = <DeckElement>[];

      if (parent.type == ElementType.kpiStrip) {
        final count = items.length;
        const totalW = 1720.0;
        final cardW = (totalW - (count - 1) * 16.0) / count;
        final cardH = parent.height;

        for (int i = 0; i < count; i++) {
          final item = Map<String, dynamic>.from(items[i]);
          final newX = parent.x + i * (cardW + 16.0);
          final newY = parent.y;

          newElements.add(DeckElement(
            id: 'kpi_${DateTime.now().millisecondsSinceEpoch}_$i',
            type: ElementType.statCard,
            name: '${item['title'] ?? '메트릭 ${i + 1}'}',
            x: newX,
            y: newY,
            width: cardW,
            height: cardH,
            boxStyle: DeckBoxStyle(
              backgroundColor: parent.boxStyle.backgroundColor,
              borderColor: parent.boxStyle.borderColor,
            ),
            props: {
              'title': item['title'] ?? '',
              'val': item['val'] ?? '',
              'sub': item['sub'] ?? '',
            },
          ));
        }
      } else {
        // Flowchart or list items
        final count = items.length;
        final itemH = (parent.height - (count - 1) * 14.0) / count;
        final itemW = parent.width;

        for (int i = 0; i < count; i++) {
          final item = Map<String, dynamic>.from(items[i]);
          final newX = parent.x;
          final newY = parent.y + i * (itemH + 14.0);

          newElements.add(DeckElement(
            id: 'card_${DateTime.now().millisecondsSinceEpoch}_$i',
            type: ElementType.shape,
            name: '${item['tag'] ?? item['title'] ?? '카드 ${i + 1}'}',
            x: newX,
            y: newY,
            width: itemW,
            height: itemH,
            boxStyle: DeckBoxStyle(
              backgroundColor: Colors.white,
              borderColor: const Color(0xFFE2E8F0),
            ),
            props: {
              'num': item['num'] ?? '0${i + 1}',
              'tag': item['tag'] ?? '',
              'title': item['title'] ?? '',
              'desc': item['desc'] ?? '',
            },
          ));
        }
      }

      if (index != -1) {
        _currentSlide.elements.removeAt(index);
        _currentSlide.elements.insertAll(index, newElements);
        _selectedElement = newElements.isNotEmpty ? newElements.first : null;
      }
    });
  }

  void _alignSelected(String alignType) {
    if (_selectedElement == null) return;
    _recordUndoState();
    setState(() {
      final elem = _selectedElement!;
      const canvasW = 1920.0;
      const canvasH = 1080.0;

      switch (alignType) {
        case 'left':
          elem.x = 100.0;
          break;
        case 'center_h':
          elem.x = (canvasW - elem.width) / 2;
          break;
        case 'right':
          elem.x = canvasW - elem.width - 100.0;
          break;
        case 'top':
          elem.y = 80.0;
          break;
        case 'center_v':
          elem.y = (canvasH - elem.height) / 2;
          break;
        case 'bottom':
          elem.y = canvasH - elem.height - 80.0;
          break;
      }
    });
  }

  void _showShortcutsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFF333333))),
        title: const Row(
          children: [
            Icon(Icons.keyboard, color: Color(0xFF0052FF), size: 20),
            SizedBox(width: 8),
            Text('Figma 완전 단축키 치트시트 (Figma Keyboard Shortcuts)', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 580,
          height: 440,
          child: ListView(
            children: const [
              _ShortcutGroup(title: '도구 선택 (Tools)', items: [
                _ShortcutItem(keys: 'V', desc: '선택 및 이동 도구 (Move Tool)'),
                _ShortcutItem(keys: 'T', desc: '텍스트 레이어 추가 (Text Tool)'),
                _ShortcutItem(keys: 'R', desc: '사각형 / 카드 박스 (Rectangle)'),
                _ShortcutItem(keys: 'F', desc: '새 프레임 / 섹션 (Frame)'),
                _ShortcutItem(keys: 'H / Space', desc: '핸드 이동 툴 (Hand Tool)'),
              ]),
              _ShortcutGroup(title: '객체 탐색 & 포커싱 (Focus & Selection)', items: [
                _ShortcutItem(keys: 'Tab', desc: '다음 레이어로 순차 포커스 이동 (Cycle Next)'),
                _ShortcutItem(keys: 'Esc', desc: '선택 해제 (Deselect)'),
                _ShortcutItem(keys: 'Ctrl + A', desc: '전체 객체 탐색 활성화 (Select All)'),
                _ShortcutItem(keys: '더블 클릭 (Double Tap)', desc: '텍스트 제자리 인라인 편집 (Edit Text)'),
              ]),
              _ShortcutGroup(title: '그리드 & 가이드 (View & Grid)', items: [
                _ShortcutItem(keys: 'Ctrl + \' (or Ctrl+Shift+4)', desc: '피그마 12컬럼 / 8pt 레이아웃 그리드 토글'),
                _ShortcutItem(keys: 'Ctrl + + / Ctrl + -', desc: '화면 확대 / 축소 (Zoom In/Out)'),
                _ShortcutItem(keys: 'Shift + 1 (or 0)', desc: '캔버스 100% 핏 맞춤 (Zoom to Fit)'),
              ]),
              _ShortcutGroup(title: '정밀 이동 & 변형 (Nudge & Layout)', items: [
                _ShortcutItem(keys: '방향키 (↑/↓/←/→)', desc: '1px 정밀 미세 이동 (Nudge)'),
                _ShortcutItem(keys: 'Shift + 방향키', desc: '10px 고속 이동 (Big Nudge)'),
                _ShortcutItem(keys: 'Shift + A', desc: '오토레이아웃 토글 (AutoLayout H/V/None)'),
                _ShortcutItem(keys: 'Ctrl + G / Ctrl + Shift + G', desc: '그룹화 (Group) / 그룹 해제 (Ungroup)'),
              ]),
              _ShortcutGroup(title: '레이어 & 편집 (Edit & Hierarchy)', items: [
                _ShortcutItem(keys: 'Ctrl + C / Ctrl + V', desc: '하위 트리 포함 컴포넌트 복사 & 붙여넣기'),
                _ShortcutItem(keys: 'Ctrl + X', desc: '선택 요소 오려내기 / 잘라내기 (Cut)'),
                _ShortcutItem(keys: 'Ctrl + Alt + C', desc: '속성 / 스타일만 복사 (Copy Properties)'),
                _ShortcutItem(keys: 'Ctrl + Alt + V', desc: '속성 / 스타일만 붙여넣기 (Paste Properties)'),
                _ShortcutItem(keys: 'Ctrl + Alt + K', desc: '메인 컴포넌트 생성 / 해제 (Create Component)'),
                _ShortcutItem(keys: 'Ctrl + D', desc: '제자리 오프셋 복제 (Duplicate)'),
                _ShortcutItem(keys: 'Ctrl + Z / Ctrl + Y', desc: '실행 취소 (Undo) / 다시 실행 (Redo)'),
                _ShortcutItem(keys: '] / [', desc: '맨 앞으로 가져오기 / 맨 뒤로 보내기'),
                _ShortcutItem(keys: 'Ctrl + Shift + L', desc: '선택 요소 잠금 / 해제 토글 (Lock/Unlock)'),
                _ShortcutItem(keys: 'Ctrl + Shift + H', desc: '선택 요소 숨김 / 보이기 토글 (Hide/Show)'),
                _ShortcutItem(keys: 'Delete / Backspace', desc: '선택 요소 삭제 (Delete)'),
              ]),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0052FF), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('닫기'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KeyboardListener(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        onKeyEvent: (event) {
          // Space key hold/release activates temporary Figma Hand pan mode
          if (event.logicalKey == LogicalKeyboardKey.space &&
              (event is KeyDownEvent || event is KeyUpEvent)) {
            final currentFocus = FocusManager.instance.primaryFocus;
            final isText = currentFocus != null &&
                currentFocus.context != null &&
                (currentFocus.context!.widget is EditableText ||
                    currentFocus.debugLabel?.contains('EditableText') == true);
            if (!isText) {
              setState(() {});
              return;
            }
          }
          if (event is KeyDownEvent) {
            // When an inline text field is actively editing or typing in inspector, let the text field handle the key
            final currentFocus = FocusManager.instance.primaryFocus;
            final isTextInput = currentFocus != null &&
                currentFocus.context != null &&
                (currentFocus.context!.widget is EditableText ||
                 currentFocus.debugLabel?.contains('EditableText') == true);

            final isCtrl = HardwareKeyboard.instance.isControlPressed ||
                HardwareKeyboard.instance.isMetaPressed;
            final isShift = HardwareKeyboard.instance.isShiftPressed;
            final isAlt = HardwareKeyboard.instance.isAltPressed;

            // If user is typing in a text field, only allow Ctrl shortcuts or Escape
            if (isTextInput && !isCtrl && event.logicalKey != LogicalKeyboardKey.escape) {
              return;
            }

            // 0. Figma Quick Command Palette (Ctrl + K), Rulers (Shift + R) & Alt Alignment (Alt+A/H/D/W/V/S)
            if (isCtrl && !isShift && !isAlt && event.logicalKey == LogicalKeyboardKey.keyK) {
              _openCommandPalette();
              return;
            }
            if (!isTextInput && !isCtrl && isShift && !isAlt && event.logicalKey == LogicalKeyboardKey.keyR) {
              setState(() => _showRulers = !_showRulers);
              return;
            }
            if (!isTextInput && !isCtrl && !isShift && isAlt) {
              if (event.logicalKey == LogicalKeyboardKey.keyA) {
                _selectedElementIds.length >= 2 ? _alignSelectedBatch('left') : _alignSelected('left');
                return;
              } else if (event.logicalKey == LogicalKeyboardKey.keyH) {
                _selectedElementIds.length >= 2 ? _alignSelectedBatch('hcenter') : _alignSelected('center_h');
                return;
              } else if (event.logicalKey == LogicalKeyboardKey.keyD) {
                _selectedElementIds.length >= 2 ? _alignSelectedBatch('right') : _alignSelected('right');
                return;
              } else if (event.logicalKey == LogicalKeyboardKey.keyW) {
                _selectedElementIds.length >= 2 ? _alignSelectedBatch('top') : _alignSelected('top');
                return;
              } else if (event.logicalKey == LogicalKeyboardKey.keyV) {
                _selectedElementIds.length >= 2 ? _alignSelectedBatch('vcenter') : _alignSelected('center_v');
                return;
              } else if (event.logicalKey == LogicalKeyboardKey.keyS) {
                _selectedElementIds.length >= 2 ? _alignSelectedBatch('bottom') : _alignSelected('bottom');
                return;
              }
            }

            // 1. Copy / Paste / Cut / Copy Properties / Paste Properties / Duplicate
            if (isCtrl && isAlt && event.logicalKey == LogicalKeyboardKey.keyC) {
              _copyProperties();
            } else if (isCtrl && isAlt && event.logicalKey == LogicalKeyboardKey.keyV) {
              _pasteProperties();
            } else if (isCtrl && event.logicalKey == LogicalKeyboardKey.keyX) {
              _cutSelected();
            } else if (isCtrl && event.logicalKey == LogicalKeyboardKey.keyC) {
              if (_selectedElement != null || _selectedElementIds.isNotEmpty) {
                _copySelected();
              }
            } else if (isCtrl && event.logicalKey == LogicalKeyboardKey.keyV) {
              if (_clipboardElement != null) {
                _pasteClipboard();
              }
            } else if (isCtrl && event.logicalKey == LogicalKeyboardKey.keyD) {
              if (_selectedElement != null || _selectedElementIds.isNotEmpty) {
                _duplicateSelected();
              }
            // 2. Undo / Redo
            } else if (isCtrl && event.logicalKey == LogicalKeyboardKey.keyZ) {
              if (isShift) {
                _redo();
              } else {
                _undo();
              }
            } else if (isCtrl && event.logicalKey == LogicalKeyboardKey.keyY) {
              _redo();
            // 2.1 Create Main Component (Ctrl + Alt + K)
            } else if (isCtrl && isAlt && event.logicalKey == LogicalKeyboardKey.keyK) {
              _toggleMainComponent();
            // 3. Group / Ungroup
            } else if (isCtrl && event.logicalKey == LogicalKeyboardKey.keyG) {
              if (isShift) {
                _ungroupSelected();
              } else {
                _groupSelected();
              }
            // 4. AutoLayout Toggle (Shift + A)
            } else if (isShift && event.logicalKey == LogicalKeyboardKey.keyA) {
              _toggleAutoLayout();
            // 5. Delete (Delete or Backspace)
            } else if (event.logicalKey == LogicalKeyboardKey.delete || (!isTextInput && event.logicalKey == LogicalKeyboardKey.backspace)) {
              if (_selectedElement != null) {
                _deleteSelected();
              }
            // 5.1 Save changes back to Flutter files (Ctrl + S)
            } else if (isCtrl && event.logicalKey == LogicalKeyboardKey.keyS) {
              _saveChangesToFlutterFiles();
            // 5.1 Select All (Ctrl + A)
            } else if (isCtrl && event.logicalKey == LogicalKeyboardKey.keyA) {
              if (_currentSlide.elements.isNotEmpty) {
                setState(() => _selectedElement = _currentSlide.elements.first);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('전체 객체 탐색 활성화 (Tab 키로 순회 선택 가능)'),
                    duration: Duration(seconds: 1),
                  ),
                );
              }
            // 5.2 Layout Grid Toggle (Ctrl + Shift + 4 or Ctrl + ')
            } else if ((isCtrl && isShift && event.logicalKey == LogicalKeyboardKey.digit4) ||
                       (isCtrl && event.logicalKey == LogicalKeyboardKey.quote)) {
              setState(() => _showLayoutGrid = !_showLayoutGrid);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(_showLayoutGrid ? 'Figma 레이아웃 그리드 (12컬럼 / 8pt 그리드) 켜짐' : '레이아웃 그리드 꺼짐'),
                  duration: const Duration(seconds: 1),
                  backgroundColor: const Color(0xFF0052FF),
                ),
              );
            // 5.3 Lock / Unlock Selected (Ctrl + Shift + L)
            } else if (isCtrl && isShift && event.logicalKey == LogicalKeyboardKey.keyL) {
              if (_selectedElement != null) {
                _recordUndoState();
                setState(() => _selectedElement!.isLocked = !_selectedElement!.isLocked);
              }
            // 5.4 Hide / Show Selected (Ctrl + Shift + H)
            } else if (isCtrl && isShift && event.logicalKey == LogicalKeyboardKey.keyH) {
              if (_selectedElement != null) {
                _recordUndoState();
                setState(() {
                  _selectedElement!.isVisible = !_selectedElement!.isVisible;
                  if (!_selectedElement!.isVisible) _selectedElement = null;
                });
              }
            // 5.5 Show Official Figma Shortcuts CheatSheet (Ctrl + / or Ctrl + Shift + ?)
            } else if (isCtrl && (event.logicalKey == LogicalKeyboardKey.slash || event.logicalKey == LogicalKeyboardKey.question)) {
              showDialog(context: context, builder: (_) => const FigmaShortcutsModal());
            // 5.6 Figma Detach Instance (Ctrl + Alt + B)
            } else if (isCtrl && isAlt && event.logicalKey == LogicalKeyboardKey.keyB) {
              _detachInstance();
            // 5.7 Figma Toggle UI Panels (Ctrl + \)
            } else if (isCtrl && event.logicalKey == LogicalKeyboardKey.backslash) {
              setState(() => _showUiPanels = !_showUiPanels);
            // 5.8 Figma Text Formatting: Bold (Ctrl+B), FontSize +/- (Ctrl+Shift+. / ,)
            } else if (isCtrl && !isAlt && !isShift && event.logicalKey == LogicalKeyboardKey.keyB) {
              if (_selectedElement != null) {
                _recordUndoState();
                setState(() {
                  final cur = _selectedElement!.textStyle.fontWeight;
                  _selectedElement!.textStyle.fontWeight =
                      cur.index >= FontWeight.w700.index ? FontWeight.w400 : FontWeight.w800;
                });
              }
            } else if (isCtrl && isShift && event.logicalKey == LogicalKeyboardKey.period) {
              if (_selectedElement != null) {
                _recordUndoState();
                setState(() => _selectedElement!.textStyle.fontSize = (_selectedElement!.textStyle.fontSize + 2).clamp(8, 120));
              }
            } else if (isCtrl && isShift && event.logicalKey == LogicalKeyboardKey.comma) {
              if (_selectedElement != null) {
                _recordUndoState();
                setState(() => _selectedElement!.textStyle.fontSize = (_selectedElement!.textStyle.fontSize - 2).clamp(8, 120));
              }
            // 5.9 Figma Alignment Shortcuts (Alt + A/H/D/W/V/S)
            } else if (isAlt && !isCtrl && !isShift && !isTextInput) {
              if (event.logicalKey == LogicalKeyboardKey.keyA) {
                _alignSelectedBatch('left');
              } else if (event.logicalKey == LogicalKeyboardKey.keyD) {
                _alignSelectedBatch('right');
              } else if (event.logicalKey == LogicalKeyboardKey.keyH) {
                _alignSelectedBatch('hcenter');
              } else if (event.logicalKey == LogicalKeyboardKey.keyW) {
                _alignSelectedBatch('top');
              } else if (event.logicalKey == LogicalKeyboardKey.keyS) {
                _alignSelectedBatch('bottom');
              } else if (event.logicalKey == LogicalKeyboardKey.keyV) {
                _alignSelectedBatch('vcenter');
              }
            // 6. Layer Stacking Order: Ctrl+] / Ctrl+[ (step) & Ctrl+Shift+] / [ (front/back)
            } else if (event.logicalKey == LogicalKeyboardKey.bracketRight) {
              if (_selectedElement != null) {
                if (isCtrl && !isShift) {
                  final idx = _currentSlide.elements.indexOf(_selectedElement!);
                  if (idx >= 0 && idx < _currentSlide.elements.length - 1) {
                    _recordUndoState();
                    setState(() {
                      final item = _currentSlide.elements.removeAt(idx);
                      _currentSlide.elements.insert(idx + 1, item);
                    });
                  }
                } else {
                  _bringToFront();
                }
              }
            } else if (event.logicalKey == LogicalKeyboardKey.bracketLeft) {
              if (_selectedElement != null) {
                if (isCtrl && !isShift) {
                  final idx = _currentSlide.elements.indexOf(_selectedElement!);
                  if (idx > 0) {
                    _recordUndoState();
                    setState(() {
                      final item = _currentSlide.elements.removeAt(idx);
                      _currentSlide.elements.insert(idx - 1, item);
                    });
                  }
                } else {
                  _sendToBack();
                }
              }
            // 7. Figma Zoom & View Shortcuts (Ctrl++/Ctrl+-, Shift+0/1/2, Shift+R, Shift+G, Shift+I)
            } else if (isCtrl && (event.logicalKey == LogicalKeyboardKey.equal || event.logicalKey == LogicalKeyboardKey.numpadAdd)) {
              setState(() {
                if (_zoomScale < 2.0) _zoomScale += 0.05;
              });
            } else if (isCtrl && (event.logicalKey == LogicalKeyboardKey.minus || event.logicalKey == LogicalKeyboardKey.numpadSubtract)) {
              setState(() {
                if (_zoomScale > 0.2) _zoomScale -= 0.05;
              });
            } else if (isShift && !isCtrl && !isAlt && !isTextInput && event.logicalKey == LogicalKeyboardKey.digit0) {
              setState(() => _zoomScale = 1.0); // Figma Zoom to 100%
            } else if (isShift && !isCtrl && !isAlt && !isTextInput && event.logicalKey == LogicalKeyboardKey.digit1) {
              setState(() => _zoomScale = 0.55); // Figma Zoom to Fit
            } else if (isShift && !isCtrl && !isAlt && !isTextInput && event.logicalKey == LogicalKeyboardKey.digit2) {
              setState(() => _zoomScale = 0.85); // Figma Zoom to Selection
            } else if (isShift && !isCtrl && !isAlt && !isTextInput && event.logicalKey == LogicalKeyboardKey.keyR) {
              setState(() => _showRulers = !_showRulers); // Figma Toggle Rulers
            } else if (isShift && !isCtrl && !isAlt && !isTextInput && event.logicalKey == LogicalKeyboardKey.keyG) {
              setState(() => _showLayoutGrid = !_showLayoutGrid); // Figma Toggle Grid
            } else if (isShift && !isCtrl && !isAlt && !isTextInput && event.logicalKey == LogicalKeyboardKey.keyI) {
              _openElementLibrary(); // Figma Assets / Components Modal
            // 8. Tool Mode Shortcuts (V, T, R, O, L, F, H)
            } else if (!isCtrl && !isShift && !isAlt && !isTextInput) {
              if (event.logicalKey == LogicalKeyboardKey.keyV) {
                setState(() => _currentToolMode = FigmaToolMode.select);
              } else if (event.logicalKey == LogicalKeyboardKey.keyT) {
                setState(() => _currentToolMode = FigmaToolMode.text);
                _insertElement(ElementType.text);
              } else if (event.logicalKey == LogicalKeyboardKey.keyR) {
                setState(() => _currentToolMode = FigmaToolMode.rect);
                _insertElement(ElementType.shape);
              } else if (event.logicalKey == LogicalKeyboardKey.keyO) {
                // Figma Ellipse tool (O)
                _recordUndoState();
                final ell = DeckElement(
                  id: 'ellipse_${DateTime.now().microsecondsSinceEpoch}',
                  type: ElementType.shape,
                  name: 'Ellipse',
                  x: 240,
                  y: 240,
                  width: 96,
                  height: 96,
                  boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF0051FF), borderRadius: 48, borderWidth: 0),
                  props: {'title': ''},
                );
                setState(() {
                  _currentSlide.elements.add(ell);
                  _selectedElement = ell;
                  _selectedElementIds = {ell.id};
                });
              } else if (event.logicalKey == LogicalKeyboardKey.keyL) {
                // Figma Line tool (L)
                _recordUndoState();
                final line = DeckElement(
                  id: 'line_${DateTime.now().microsecondsSinceEpoch}',
                  type: ElementType.shape,
                  name: 'Line',
                  x: 180,
                  y: 300,
                  width: 300,
                  height: 2,
                  boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF475569), borderRadius: 1, borderWidth: 0),
                  props: {'title': ''},
                );
                setState(() {
                  _currentSlide.elements.add(line);
                  _selectedElement = line;
                  _selectedElementIds = {line.id};
                });
              } else if (event.logicalKey == LogicalKeyboardKey.keyF) {
                setState(() => _currentToolMode = FigmaToolMode.frame);
                _addNewSlide();
              } else if (event.logicalKey == LogicalKeyboardKey.keyH) {
                setState(() => _currentToolMode = FigmaToolMode.hand);
              } else if (event.logicalKey == LogicalKeyboardKey.escape) {
                setState(() {
                  _selectedElement = null;
                  _selectedElementIds.clear();
                  _currentToolMode = FigmaToolMode.select;
                });
              // Tab / Shift+Tab to Cycle Elements on Canvas
              } else if (event.logicalKey == LogicalKeyboardKey.tab) {
                if (_currentSlide.elements.isNotEmpty) {
                  final idx = _selectedElement == null ? -1 : _currentSlide.elements.indexOf(_selectedElement!);
                  setState(() {
                    if (idx == -1) {
                      _selectedElement = _currentSlide.elements.first;
                    } else {
                      final nextIdx = (idx + 1) % _currentSlide.elements.length;
                      _selectedElement = _currentSlide.elements[nextIdx];
                    }
                  });
                }
              }
            // 9. Nudge Arrow Keys (1px / 10px) - supports multi-selection!
            } else if (!isTextInput && (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
                event.logicalKey == LogicalKeyboardKey.arrowRight ||
                event.logicalKey == LogicalKeyboardKey.arrowUp ||
                event.logicalKey == LogicalKeyboardKey.arrowDown)) {
              final targets = _currentSlide.elements
                  .where((e) => !e.isLocked && (_selectedElementIds.contains(e.id) || e.id == _selectedElement?.id))
                  .toList();
              if (targets.isNotEmpty) {
                final delta = isShift ? 10.0 : 1.0;
                _recordUndoState();
                setState(() {
                  for (final t in targets) {
                    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) t.x -= delta;
                    if (event.logicalKey == LogicalKeyboardKey.arrowRight) t.x += delta;
                    if (event.logicalKey == LogicalKeyboardKey.arrowUp) t.y -= delta;
                    if (event.logicalKey == LogicalKeyboardKey.arrowDown) t.y += delta;
                  }
                });
              }
            }
          }
        },
        child: Stack(
          children: [
            // 1. Full-Bleed Authentic Figma Infinite Dark Canvas (#1E1E1E)
            Positioned.fill(
              child: CanvasEditor(
                slide: _currentSlide,
                selectedElement: _selectedElement,
                selectedElementIds: _selectedElementIds,
                showLayoutGrid: _showLayoutGrid,
                showRulers: _showRulers,
                zoomScale: _zoomScale,
                toolMode: _currentToolMode,
                viewportResetToken: _viewportResetToken,
                onZoomScaleChanged: (newScale) {
                  setState(() => _zoomScale = newScale);
                },
                onContextMenuAction: _handleCanvasContextMenuAction,
                onElementSelected: (elem) {
                  setState(() {
                    _selectedElement = elem;
                    _selectedElementIds = elem != null ? {elem.id} : {};
                  });
                },
                onMultiSelectChanged: (newSet) {
                  setState(() {
                    _selectedElementIds = newSet;
                    if (!newSet.contains(_selectedElement?.id)) {
                      _selectedElement = newSet.isNotEmpty
                          ? _currentSlide.elements.firstWhere(
                              (e) => newSet.contains(e.id),
                              orElse: () => _currentSlide.elements.first,
                            )
                          : null;
                    }
                  });
                },
                onSlideModified: () {
                  _recordUndoState();
                  setState(() {});
                },
              ),
            ),

            // 2. Floating Left Figma UI3 Sidebar (File / Assets + Pages + Layers)
            if (_showUiPanels)
              Positioned(
                left: 12,
                top: 12,
                bottom: 12,
                width: 244,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF2C2C2C),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF3E3E3E), width: 1),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55000000),
                        blurRadius: 20,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Column(
                      children: [
                        // Figma UI3 Left Header: [Menu ▾] + Project Name + Collapse
                        _buildFigmaLeftPanelHeader(),

                        // Figma UI3 File / Assets Tab Switcher
                        Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: const BoxDecoration(
                            border: Border(bottom: BorderSide(color: Color(0xFF3C3C3C))),
                          ),
                          child: Row(
                            children: [
                              _buildUi3PanelTab(
                                label: 'File',
                                isActive: _leftSidebarTabIndex == 0,
                                onTap: () => setState(() => _leftSidebarTabIndex = 0),
                              ),
                              const SizedBox(width: 4),
                              _buildUi3PanelTab(
                                label: 'Assets',
                                isActive: _leftSidebarTabIndex == 1,
                                onTap: () => setState(() => _leftSidebarTabIndex = 1),
                              ),
                            ],
                          ),
                        ),

                        // Tab Content Body
                        Expanded(
                          child: _leftSidebarTabIndex == 0
                              ? Column(
                                  children: [
                                    _buildFigmaPageDropdownBar(),
                                    Expanded(
                                      child: FigmaLayersPanel(
                                        slide: _currentSlide,
                                        selectedElement: _selectedElement,
                                        selectedElementIds: _selectedElementIds,
                                        onElementSelected: (elem) {
                                          setState(() {
                                            _selectedElement = elem;
                                            _selectedElementIds = elem != null ? {elem.id} : {};
                                          });
                                        },
                                        onMultiSelectChanged: (newSet) {
                                          setState(() {
                                            _selectedElementIds = newSet;
                                            if (!newSet.contains(_selectedElement?.id)) {
                                              _selectedElement = newSet.isNotEmpty
                                                  ? _currentSlide.elements.firstWhere(
                                                      (e) => newSet.contains(e.id),
                                                      orElse: () => _currentSlide.elements.first,
                                                    )
                                                  : null;
                                            }
                                          });
                                        },
                                        onSlideModified: () {
                                          _recordUndoState();
                                          setState(() {});
                                        },
                                        onGroupSelected: _groupSelected,
                                        onUngroupSelected: _ungroupSelected,
                                        onCopySelected: _copySelected,
                                        onPasteSelected: _pasteClipboard,
                                        canPaste: _clipboardElement != null,
                                        onToggleMainComponent: _toggleMainComponent,
                                      ),
                                    ),
                                  ],
                                )
                              : FigmaAssetsPanel(
                                  onAddElement: (newElem) {
                                    _recordUndoState();
                                    setState(() {
                                      newElem.isComponent = true;
                                      _currentSlide.elements.add(newElem);
                                      _selectedElement = newElem;
                                    });
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Minimal restore UI pill when panels are hidden (Ctrl+\)
            if (!_showUiPanels)
              Positioned(
                left: 12,
                top: 12,
                child: Material(
                  color: const Color(0xFF2C2C2C),
                  borderRadius: BorderRadius.circular(10),
                  elevation: 8,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _showUiPanels = true),
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF3E3E3E)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.menu_open_rounded, size: 15, color: Color(0xFFE5E5E5)),
                          SizedBox(width: 6),
                          Text('Show UI (Ctrl+\\)', style: TextStyle(color: Color(0xFFE5E5E5), fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // 3. Floating Right Figma UI3 Sidebar (Present/Save/Zoom + Design/AI)
            if (_showUiPanels)
              Positioned(
                right: 12,
                top: 12,
                bottom: 12,
                width: 276,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF2C2C2C),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF3E3E3E), width: 1),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55000000),
                        blurRadius: 20,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Column(
                      children: [
                        // Figma UI3 Right Top Action Bar: [▶ Present] [Save] [55% ▾]
                        _buildFigmaRightPanelHeader(),

                        // Design | AI Tab Bar
                        Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: const BoxDecoration(
                            border: Border(bottom: BorderSide(color: Color(0xFF3C3C3C))),
                          ),
                          child: Row(
                            children: [
                              _buildUi3PanelTab(
                                label: 'Design',
                                isActive: _rightSidebarTabIndex == 0,
                                onTap: () => setState(() => _rightSidebarTabIndex = 0),
                              ),
                              const SizedBox(width: 4),
                              _buildUi3PanelTab(
                                label: 'AI Agent',
                                isActive: _rightSidebarTabIndex == 1,
                                onTap: () => setState(() => _rightSidebarTabIndex = 1),
                              ),
                            ],
                          ),
                        ),

                        Expanded(
                          child: _rightSidebarTabIndex == 0
                              ? InspectorPanel(
                                  element: _selectedElement,
                                  selectedElements: _currentSlide.elements
                                      .where((e) => _selectedElementIds.contains(e.id))
                                      .toList(),
                                  activeSlide: _currentSlide,
                                  allSlides: _project.slides,
                                  onSlideUpdated: () {
                                    _recordUndoState();
                                    setState(() {});
                                  },
                                  onOpenVariables: _openDesignSystemModal,
                                  onOpenPlayConsole: _openPlayConsoleStudioModal,
                                  onOpenMockupCapture: _openStoreMockupModal,
                                  onOpenBuild: _openFlutterBuildModal,
                                  onElementUpdated: () {
                                    _recordUndoState();
                                    if (_selectedElement != null && _selectedElement!.isComponent) {
                                      _project.syncComponentInstances(_selectedElement!);
                                    }
                                    setState(() {});
                                  },
                                  onElementDeleted: _deleteSelected,
                                  onToggleMainComponent: _toggleMainComponent,
                                  onEditMainComponent: _editMainComponent,
                                  onDetachInstance: _detachInstance,
                                  onPushToComponent: _pushChangesToInstances,
                                  onGroupAutoLayout: _groupSelectedIntoAutoLayout,
                                  onUngroupAutoLayout: _ungroupSelectedElement,
                                  onAlignElements: _alignSelectedBatch,
                                  onAlignSingle: _alignSelected,
                                )
                              : AiAgentPanel(
                                  currentProject: _project,
                                  activeSlide: _currentSlide,
                                  selectedElement: _selectedElement,
                                  projectRoot: _loadedFlutterProjectPath,
                                  onRefreshLiveScreen: _recaptureCurrentSlide,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // 4. Floating Bottom Center Figma UI3 Pill Toolbar
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: Center(
                child: FigmaToolbar(
                  activeMode: _currentToolMode,
                  onModeChanged: (mode) {
                    setState(() => _currentToolMode = mode);
                  },
                  selectedElement: _selectedElement,
                  onAddText: () => _insertElement(ElementType.text),
                  onAddCard: () => _insertElement(ElementType.shape),
                  onAddFrame: _addNewSlide,
                  onOpenComponentLibrary: _openElementLibrary,
                  onOpenDesignSystem: _openDesignSystemModal,
                  onOpenFigJam: () => _openFigJamStudioModal(initialMode: 'flowchart'),
                  onOpen3DStudio: _open3DStudioModal,
                  onOpen3DMapEditor: _open3DMapEditorModal,
                  onOpenUnityUiEditor: _openUnityUiEditorModal,
                  onOpenMotionStudio: _openMotionStudioModal,
                  onOpenAiAgent: () {
                    setState(() {
                      _showUiPanels = true;
                      _rightSidebarTabIndex = 1;
                    });
                  },
                  onOpenPlayConsole: _openPlayConsoleStudioModal,
                  onDuplicateSelected: _duplicateSelected,
                  onCutSelected: _cutSelected,
                  onCopySelected: _copySelected,
                  onPasteSelected: _pasteClipboard,
                  canPaste: _clipboardElement != null,
                  onCopyProperties: _copyProperties,
                  onPasteProperties: _pasteProperties,
                  canPasteProperties: _clipboardTextStyle != null || _clipboardBoxStyle != null,
                  onDeleteSelected: _deleteSelected,
                  onBringToFront: _bringToFront,
                  onSendToBack: _sendToBack,
                  onGroupSelected: _groupSelected,
                  onUngroupSelected: _ungroupSelected,
                  onToggleAutoLayout: _toggleAutoLayout,
                  onAlignSelected: _alignSelected,
                  onToggleMainComponent: _toggleMainComponent,
                  onUndo: _undo,
                  onRedo: _redo,
                  canUndo: _undoStack.isNotEmpty,
                  canRedo: _redoStack.isNotEmpty,
                  zoomScale: _zoomScale,
                  onZoomIn: () {
                    setState(() {
                      if (_zoomScale < 2.0) _zoomScale = (_zoomScale + 0.1).clamp(0.15, 2.0);
                    });
                  },
                  onZoomOut: () {
                    setState(() {
                      if (_zoomScale > 0.2) _zoomScale = (_zoomScale - 0.1).clamp(0.15, 2.0);
                    });
                  },
                  onZoomFit: () {
                    setState(() => _zoomScale = 0.55);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openDesignSystemModal() {
    showDialog(
      context: context,
      builder: (ctx) => DesignSystemLibraryModal(
        currentProject: _project,
        projectRoot: _loadedFlutterProjectPath,
        onProjectUpdated: (updated) {
          _recordUndoState();
          setState(() => _project = updated);
        },
      ),
    );
  }

  void _handleCanvasContextMenuAction(String action) {
    switch (action) {
      case 'copy':
        _copySelected();
        break;
      case 'paste':
        _pasteClipboard();
        break;
      case 'duplicate':
        _duplicateSelected();
        break;
      case 'front':
        _bringToFront();
        break;
      case 'back':
        _sendToBack();
        break;
      case 'group':
        _groupSelected();
        break;
      case 'ungroup':
        _ungroupSelected();
        break;
      case 'autoLayout':
        _toggleAutoLayout();
        break;
      case 'component':
        _toggleMainComponent();
        break;
      case 'delete':
        _deleteSelected();
        break;
    }
  }

  Widget _buildUi3PanelTab({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF383838) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? const Color(0xFFF5F5F5) : const Color(0xFF999999),
            fontSize: 11.5,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildFigmaLeftPanelHeader() {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF3C3C3C))),
      ),
      child: Row(
        children: [
          // Authentic Figma Main Menu Dropdown (☰ ▾)
          PopupMenuButton<String>(
            tooltip: 'Main menu',
            color: const Color(0xFF2C2C2C),
            elevation: 16,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: const BorderSide(color: Color(0xFF424242)),
            ),
            offset: const Offset(0, 38),
            onSelected: (value) {
              switch (value) {
                case 'import_flutter':
                  _openFlutterProjectLoader();
                  break;
                case 'import_react':
                  _openReactProjectLoader();
                  break;
                case 'import_figma':
                  _openFigmaImportModal();
                  break;
                case 'save_flutter':
                  _saveChangesToFlutterFiles();
                  break;
                case 'history':
                  _openVersionHistoryModal();
                  break;
                case 'refresh':
                  _recaptureCurrentSlide();
                  break;
                case 'switch_project':
                  _showProjectSwitchDialog();
                  break;
                case 'variables':
                  _openDesignSystemModal();
                  break;
                case 'figjam_flow':
                  _openFigJamStudioModal(initialMode: 'flowchart');
                  break;
                case 'figjam_ia':
                  _openFigJamStudioModal(initialMode: 'ia');
                  break;
                case 'figjam_chart':
                  _openFigJamStudioModal(initialMode: 'chart');
                  break;
                case 'studio_3d':
                  _open3DStudioModal();
                  break;
                case 'map_3d_editor':
                  _open3DMapEditorModal();
                  break;
                case 'unity_ui_editor':
                  _openUnityUiEditorModal();
                  break;
                case 'figma_to_ugui':
                  _convertActiveSlideToUnityUgui();
                  break;
                case 'motion_studio':
                  _openMotionStudioModal();
                  break;
                case 'command_palette':
                  _openCommandPalette();
                  break;
                case 'all_in_one':
                  _exportAllInOnePackage();
                  break;
                case 'rulers':
                  setState(() => _showRulers = !_showRulers);
                  break;
                case 'components':
                  _openElementLibrary();
                  break;
                case 'mockup':
                  _openStoreMockupModal();
                  break;
                case 'play_console':
                  _openPlayConsoleStudioModal();
                  break;
                case 'build':
                  _openFlutterBuildModal();
                  break;
                case 'grid':
                  setState(() => _showLayoutGrid = !_showLayoutGrid);
                  break;
                case 'shortcuts':
                  _showShortcutsDialog();
                  break;
              }
            },
            itemBuilder: (ctx) => [
              _figmaMenuItem('command_palette', Icons.search_rounded, '퀵 커맨드 검색', 'Ctrl+K'),
              const PopupMenuDivider(height: 8),
              _figmaMenuItem('import_flutter', Icons.folder_open_outlined, 'Flutter UI 불러오기', ''),
              _figmaMenuItem('import_react', Icons.code_rounded, 'React 프로젝트 불러오기 (TSX/JSX/Next)', ''),
              _figmaMenuItem('import_figma', Icons.link_rounded, 'Figma URL 가져오기', ''),
              _figmaMenuItem('save_flutter', Icons.save_outlined, '원본 코드에 저장 (Flutter/React)', 'Ctrl+S'),
              _figmaMenuItem('history', Icons.history_rounded, '버전 히스토리 / 복원', ''),
              _figmaMenuItem('refresh', Icons.refresh_rounded, '실제 화면 다시 캡처', ''),
              _figmaMenuItem('switch_project', Icons.swap_horiz_rounded, '프로젝트 전환', ''),
              const PopupMenuDivider(height: 8),
              _figmaMenuItem('figjam_flow', Icons.alt_route_rounded, 'FigJam: UX/UI Flowchart 자동 분석', ''),
              _figmaMenuItem('figjam_ia', Icons.account_tree_outlined, 'FigJam: IA (정보구조도) 트리', ''),
              _figmaMenuItem('figjam_chart', Icons.bar_chart_rounded, 'FigJam: UX 차트 & 그래프', ''),
              _figmaMenuItem('studio_3d', Icons.view_in_ar_rounded, '3D 엔진 스튜디오 (Unity / Unreal / Blender)', ''),
              _figmaMenuItem('map_3d_editor', Icons.terrain_rounded, '3D 맵 에디터 (chapters.json 직접 편집)', ''),
              _figmaMenuItem('unity_ui_editor', Icons.gamepad_rounded, 'Unity 인게임 UI / HUD 편집기', ''),
              _figmaMenuItem('figma_to_ugui', Icons.transform_rounded, '현재 Figma 캔버스 → Unity uGUI로 변환', ''),
              _figmaMenuItem('motion_studio', Icons.animation_rounded, '애니메이션 / 모션 스튜디오 (아이콘 · 벡터 · Lottie)', ''),
              const PopupMenuDivider(height: 8),
              _figmaMenuItem('variables', Icons.tune_rounded, 'Local Variables (디자인 시스템)', ''),
              _figmaMenuItem('components', Icons.grid_view_rounded, '컴포넌트 라이브러리', 'Shift+I'),
              const PopupMenuDivider(height: 8),
              _figmaMenuItem('mockup', Icons.devices_outlined, '기기별 목업 스크린샷', ''),
              _figmaMenuItem('play_console', Icons.storefront_outlined, 'Google Play 콘솔 스튜디오', ''),
              _figmaMenuItem('build', Icons.rocket_launch_outlined, 'Flutter 앱 빌드 (APK/AAB)', ''),
              _figmaMenuItem('all_in_one', Icons.inventory_2_outlined, '올인원 출시 & 포트폴리오 패키지 내보내기', ''),
              const PopupMenuDivider(height: 8),
              _figmaMenuItem('rulers', Icons.straighten_rounded, '캔버스 룰러 ${_showRulers ? "끄기" : "켜기"}', 'Shift+R'),
              _figmaMenuItem('grid', _showLayoutGrid ? Icons.grid_on : Icons.grid_off, 'Layout Grid ${_showLayoutGrid ? "끄기" : "켜기"}', 'Ctrl+Shift+4'),
              _figmaMenuItem('shortcuts', Icons.keyboard_outlined, 'Figma 단축키 안내', 'Ctrl+/'),
            ],
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF383838),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.menu_rounded, size: 15, color: Color(0xFFF0F0F0)),
                  SizedBox(width: 2),
                  Icon(Icons.keyboard_arrow_down_rounded, size: 13, color: Color(0xFF999999)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _project.title,
                  style: const TextStyle(
                    color: Color(0xFFF5F5F5),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Text(
                  '①프로젝트 → ②편집 → ③AI → ④빌드',
                  style: TextStyle(color: Color(0xFF8C8C8C), fontSize: 9.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Tooltip(
            message: FlutterHotReloadService.instance.isRunning
                ? 'Hot Reload 전송 (r)'
                : 'Flutter 실시간 Hot Reload 시작',
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: _triggerOrStartHotReload,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.bolt_rounded,
                  size: 15,
                  color: FlutterHotReloadService.instance.isRunning
                      ? const Color(0xFF34D399)
                      : const Color(0xFFFBBF24),
                ),
              ),
            ),
          ),
          Tooltip(
            message: 'Quick Command (Ctrl+K)',
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: _openCommandPalette,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.search_rounded, size: 15, color: Color(0xFFB3B3B3)),
              ),
            ),
          ),
          Tooltip(
            message: 'Minimize UI (Ctrl+\\)',
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => setState(() => _showUiPanels = false),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.dock_rounded, size: 15, color: Color(0xFF999999)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _figmaMenuItem(String value, IconData icon, String label, String shortcut) {
    return PopupMenuItem<String>(
      value: value,
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(icon, size: 14, color: const Color(0xFFB3B3B3)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFFF0F0F0), fontSize: 11.5),
            ),
          ),
          if (shortcut.isNotEmpty) ...[
            const SizedBox(width: 16),
            Text(shortcut, style: const TextStyle(color: Color(0xFF8C8C8C), fontSize: 10.5)),
          ],
        ],
      ),
    );
  }

  Widget _buildFigmaRightPanelHeader() {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF3C3C3C))),
      ),
      child: Row(
        children: [
          // Present / Interactive Prototype Play button (▶)
          Tooltip(
            message: 'Present (Interactive Prototype)',
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: _openPrototypePlayer,
              child: Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF383838),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.play_arrow_rounded, size: 17, color: Color(0xFFF0F0F0)),
              ),
            ),
          ),
          const SizedBox(width: 6),

          // Figma Blue Primary Save/Sync CTA (like Figma "Share" button)
          Expanded(
            child: SizedBox(
              height: 28,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0C8CE9),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                onPressed: _saveChangesToFlutterFiles,
                child: const Text(
                  'Save',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),

          // Authentic Figma UI3 Zoom Dropdown (e.g. 55% ▾)
          PopupMenuButton<String>(
            tooltip: 'Zoom / View options',
            color: const Color(0xFF2C2C2C),
            elevation: 16,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: const BorderSide(color: Color(0xFF424242)),
            ),
            offset: const Offset(0, 36),
            onSelected: (val) {
              setState(() {
                switch (val) {
                  case 'in':
                    _zoomScale = (_zoomScale + 0.1).clamp(0.15, 3.0);
                    break;
                  case 'out':
                    _zoomScale = (_zoomScale - 0.1).clamp(0.15, 3.0);
                    break;
                  case 'fit':
                    _zoomScale = 0.55;
                    _viewportResetToken++;
                    break;
                  case '50':
                    _zoomScale = 0.50;
                    break;
                  case '100':
                    _zoomScale = 1.00;
                    break;
                  case 'grid':
                    _showLayoutGrid = !_showLayoutGrid;
                    break;
                }
              });
            },
            itemBuilder: (ctx) => [
              _figmaMenuItem('in', Icons.zoom_in_rounded, 'Zoom in', 'Ctrl++'),
              _figmaMenuItem('out', Icons.zoom_out_rounded, 'Zoom out', 'Ctrl+-'),
              _figmaMenuItem('fit', Icons.fit_screen_rounded, 'Zoom to fit', 'Shift+1'),
              _figmaMenuItem('50', Icons.percent_rounded, 'Zoom to 50%', ''),
              _figmaMenuItem('100', Icons.looks_one_outlined, 'Zoom to 100%', 'Ctrl+0'),
              const PopupMenuDivider(height: 8),
              _figmaMenuItem('grid', _showLayoutGrid ? Icons.check_box_outlined : Icons.check_box_outline_blank, 'Layout grids', 'Ctrl+Shift+4'),
            ],
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF383838),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(_zoomScale * 100).round()}%',
                    style: const TextStyle(color: Color(0xFFF0F0F0), fontSize: 11, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 13, color: Color(0xFF999999)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFigmaPageDropdownBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF2C2C2C),
        border: Border(bottom: BorderSide(color: Color(0xFF3C3C3C))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Collapsible Pages Header: [▾] Pages (Count)   [+]
          InkWell(
            onTap: () => setState(() => _isPagesExpanded = !_isPagesExpanded),
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Icon(
                    _isPagesExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right,
                    size: 16,
                    color: const Color(0xFFA3A3A3),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Pages',
                    style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C2C2C),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${_project.slides.length}',
                      style: const TextStyle(color: Color(0xFFA3A3A3), fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.add, size: 15, color: Color(0xFF38BDF8)),
                    onPressed: _addNewSlide,
                    tooltip: '새 페이지 추가',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                  ),
                ],
              ),
            ),
          ),

          // 2. Collapsible Figma Pages Tree List
          if (_isPagesExpanded)
            Container(
              constraints: const BoxConstraints(maxHeight: 220),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFF262626))),
              ),
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                itemCount: _project.slides.length,
                itemBuilder: (context, index) {
                  final slide = _project.slides[index];
                  final isActive = index == _activeSlideIndex;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 2),
                    decoration: BoxDecoration(
                      color: isActive ? const Color(0xFF2C2C2C) : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: isActive ? const Color(0xFF0052FF) : Colors.transparent,
                        width: 1,
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(4),
                        onTap: () {
                          setState(() {
                            _activeSlideIndex = index;
                            _selectedElement = null;
                            _selectedElementIds.clear();
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: Row(
                            children: [
                              Icon(
                                Icons.description_outlined,
                                size: 13,
                                color: isActive ? const Color(0xFF38BDF8) : const Color(0xFF737373),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  slide.title,
                                  style: TextStyle(
                                    color: isActive ? Colors.white : const Color(0xFFA3A3A3),
                                    fontSize: 11,
                                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.black26,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '${slide.elements.length}',
                                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 9.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ShortcutGroup extends StatelessWidget {
  final String title;
  final List<_ShortcutItem> items;

  const _ShortcutGroup({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF262626),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF333333)),
            ),
            child: Column(
              children: items.map<Widget>((item) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(item.desc, style: const TextStyle(color: Color(0xFFD4D4D4), fontSize: 11.5)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF171717),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFF404040)),
                      ),
                      child: Text(
                        item.keys,
                        style: const TextStyle(color: Color(0xFFE5E5E5), fontSize: 10.5, fontWeight: FontWeight.bold, fontFamily: 'Consolas'),
                      ),
                    ),
                  ],
                ),
              )).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShortcutItem {
  final String keys;
  final String desc;
  const _ShortcutItem({required this.keys, required this.desc});
}
