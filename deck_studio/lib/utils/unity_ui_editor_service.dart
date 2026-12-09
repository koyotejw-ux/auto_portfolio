import 'dart:convert';
import 'dart:io';

/// Single editable Unity HUD widget item synced via `unity_ui_layout.json`.
class UnityUiElement {
  String id; // Matches Unity GameObject name (e.g., DistanceBox, HeroTimerPanel, ForzaTachPod)
  String label;
  String category; // panel, button, text, badge
  double anchorX; // 0.0 (left), 0.5 (center), 1.0 (right)
  double anchorY; // 0.0 (bottom), 0.5 (middle), 1.0 (top) — Unity RectTransform convention
  double offsetX; // anchoredPosition.x in reference 1280x720 canvas
  double offsetY; // anchoredPosition.y in reference 1280x720 canvas
  double width;
  double height;
  bool visible;
  String backgroundHex;
  String textHex;
  int fontSize;
  double opacity;
  String sourceFile;

  UnityUiElement({
    required this.id,
    required this.label,
    this.category = 'panel',
    required this.anchorX,
    required this.anchorY,
    required this.offsetX,
    required this.offsetY,
    required this.width,
    required this.height,
    this.visible = true,
    this.backgroundHex = '#1E293B',
    this.textHex = '#FFFFFF',
    this.fontSize = 14,
    this.opacity = 0.88,
    this.sourceFile = 'ModernTouchHud.cs',
  });

  factory UnityUiElement.fromJson(Map<String, dynamic> json) {
    return UnityUiElement(
      id: (json['id'] ?? 'HudItem').toString(),
      label: (json['label'] ?? json['id'] ?? 'HUD').toString(),
      category: (json['category'] ?? 'panel').toString(),
      anchorX: ((json['anchorX'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      anchorY: ((json['anchorY'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 1.0),
      offsetX: (json['offsetX'] as num?)?.toDouble() ?? 0.0,
      offsetY: (json['offsetY'] as num?)?.toDouble() ?? 0.0,
      width: ((json['width'] as num?)?.toDouble() ?? 160.0).clamp(24.0, 900.0),
      height: ((json['height'] as num?)?.toDouble() ?? 48.0).clamp(20.0, 600.0),
      visible: (json['visible'] as bool?) ?? true,
      backgroundHex: (json['backgroundHex'] ?? '#1E293B').toString(),
      textHex: (json['textHex'] ?? '#FFFFFF').toString(),
      fontSize: ((json['fontSize'] as num?)?.toInt() ?? 14).clamp(8, 48),
      opacity: ((json['opacity'] as num?)?.toDouble() ?? 0.88).clamp(0.0, 1.0),
      sourceFile: (json['sourceFile'] ?? 'ModernTouchHud.cs').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'category': category,
    'anchorX': double.parse(anchorX.toStringAsFixed(2)),
    'anchorY': double.parse(anchorY.toStringAsFixed(2)),
    'offsetX': double.parse(offsetX.toStringAsFixed(1)),
    'offsetY': double.parse(offsetY.toStringAsFixed(1)),
    'width': double.parse(width.toStringAsFixed(1)),
    'height': double.parse(height.toStringAsFixed(1)),
    'visible': visible,
    'backgroundHex': backgroundHex,
    'textHex': textHex,
    'fontSize': fontSize,
    'opacity': double.parse(opacity.toStringAsFixed(2)),
    'sourceFile': sourceFile,
  };

  UnityUiElement copy({String? newId}) => UnityUiElement(
    id: newId ?? id,
    label: label,
    category: category,
    anchorX: anchorX,
    anchorY: anchorY,
    offsetX: offsetX,
    offsetY: offsetY,
    width: width,
    height: height,
    visible: visible,
    backgroundHex: backgroundHex,
    textHex: textHex,
    fontSize: fontSize,
    opacity: opacity,
    sourceFile: sourceFile,
  );
}

class UnityUiDocument {
  int schemaVersion;
  int referenceWidth;
  int referenceHeight;
  String updatedAt;
  List<UnityUiElement> elements;
  String? sourceFilePath;

  UnityUiDocument({
    this.schemaVersion = 1,
    this.referenceWidth = 1280,
    this.referenceHeight = 720,
    required this.updatedAt,
    required this.elements,
    this.sourceFilePath,
  });

  factory UnityUiDocument.fromJson(
    Map<String, dynamic> json, {
    String? sourcePath,
  }) {
    final raw = (json['elements'] as List<dynamic>?) ?? const [];
    return UnityUiDocument(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      referenceWidth: (json['referenceWidth'] as num?)?.toInt() ?? 1280,
      referenceHeight: (json['referenceHeight'] as num?)?.toInt() ?? 720,
      updatedAt: (json['updatedAt'] ?? _todayIso()).toString(),
      elements: raw
          .whereType<Map<String, dynamic>>()
          .map(UnityUiElement.fromJson)
          .toList(),
      sourceFilePath: sourcePath,
    );
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'referenceWidth': referenceWidth,
    'referenceHeight': referenceHeight,
    'updatedAt': updatedAt,
    'elements': elements.map((e) => e.toJson()).toList(),
  };

  static String _todayIso() {
    final now = DateTime.now();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '${now.year}-$m-$d';
  }
}

/// Scans Unity C# UI scripts (`Assets/Scripts/UI/*.cs`) and manages `unity_ui_layout.json`.
class UnityUiEditorService {
  static String? detectLayoutJsonPath(String? workspaceRoot) {
    if (workspaceRoot == null || workspaceRoot.trim().isEmpty) return null;
    final candidate = File(
      '$workspaceRoot${Platform.pathSeparator}assets${Platform.pathSeparator}maps${Platform.pathSeparator}unity_ui_layout.json',
    );
    if (candidate.existsSync()) return candidate.path;
    return null;
  }

  static String defaultSavePath(String? workspaceRoot) {
    if (workspaceRoot != null && workspaceRoot.trim().isNotEmpty) {
      return '$workspaceRoot${Platform.pathSeparator}assets${Platform.pathSeparator}maps${Platform.pathSeparator}unity_ui_layout.json';
    }
    return 'unity_ui_layout.json';
  }

  /// Scans `unity/*/Assets/Scripts/UI/*.cs` under [workspaceRoot] for `CreatePanel(...)` HUD elements.
  static UnityUiDocument? scanFromUnityProject(String? workspaceRoot) {
    if (workspaceRoot == null || workspaceRoot.trim().isEmpty) return null;
    final unityDir = Directory('$workspaceRoot${Platform.pathSeparator}unity');
    if (!unityDir.existsSync()) return null;

    final csFiles = <File>[];
    try {
      for (final projectDir in unityDir.listSync()) {
        if (projectDir is! Directory) continue;
        final scriptsDir = Directory(
          '${projectDir.path}${Platform.pathSeparator}Assets${Platform.pathSeparator}Scripts',
        );
        if (!scriptsDir.existsSync()) continue;
        for (final entity in scriptsDir.listSync(recursive: true)) {
          if (entity is File &&
              entity.path.endsWith('.cs') &&
              (entity.path.contains('${Platform.pathSeparator}UI${Platform.pathSeparator}') ||
                  entity.path.toLowerCase().contains('hud'))) {
            csFiles.add(entity);
          }
        }
      }
    } catch (_) {
      return null;
    }
    if (csFiles.isEmpty) return null;

    final panelRegex = RegExp(
      r'CreatePanel\s*\(\s*\w+\s*,\s*"([^"]+)"\s*,\s*new\s+Vector2\s*\(\s*(-?[\d.]+)f?\s*,\s*(-?[\d.]+)f?\s*\)\s*,\s*new\s+Vector2\s*\(\s*(-?[\d.]+)f?\s*,\s*(-?[\d.]+)f?\s*\)\s*,\s*(?:Vector2\.zero|new\s+Vector2\s*\(\s*(-?[\d.]+)f?\s*,\s*(-?[\d.]+)f?\s*\))\s*,\s*new\s+Vector2\s*\(\s*(-?[\d.]+)f?\s*,\s*(-?[\d.]+)f?\s*\)',
    );

    final seen = <String>{};
    final elements = <UnityUiElement>[];

    for (final file in csFiles) {
      final content = file.readAsStringSync();
      final fileName = file.path.split(Platform.pathSeparator).last;
      for (final m in panelRegex.allMatches(content)) {
        final name = m.group(1)!;
        if (seen.contains(name)) continue;
        seen.add(name);
        final ax = double.tryParse(m.group(2) ?? '0') ?? 0.0;
        final ay = double.tryParse(m.group(3) ?? '1') ?? 1.0;
        final px = double.tryParse(m.group(6) ?? '0') ?? 0.0;
        final py = double.tryParse(m.group(7) ?? '0') ?? 0.0;
        final w = double.tryParse(m.group(8) ?? '180') ?? 180.0;
        final h = double.tryParse(m.group(9) ?? '54') ?? 54.0;
        elements.add(
          UnityUiElement(
            id: name,
            label: _friendlyLabelFor(name),
            category: name.toLowerCase().contains('btn') ? 'button' : 'panel',
            anchorX: ax.clamp(0.0, 1.0),
            anchorY: ay.clamp(0.0, 1.0),
            offsetX: px,
            offsetY: py,
            width: w.clamp(36.0, 720.0),
            height: h.clamp(24.0, 420.0),
            backgroundHex: _defaultColorFor(name),
            sourceFile: fileName,
          ),
        );
      }
    }

    if (elements.isEmpty) return null;
    return UnityUiDocument(
      updatedAt: UnityUiDocument._todayIso(),
      elements: elements,
      sourceFilePath: defaultSavePath(workspaceRoot),
    );
  }

  static String _friendlyLabelFor(String id) {
    switch (id) {
      case 'DistanceBox':
        return '남은 거리 (1,180m)';
      case 'HeroTimerPanel':
        return '남은 시간 01:30';
      case 'StatsBox':
        return '체크포인트 · 코인';
      case 'AiRaceRankCard':
        return 'AI 레이스 순위';
      case 'AiRaceProgressBar':
        return '레이스 진행바';
      case 'ForzaTachPod':
        return '속도계 84 KM/H';
      case 'GhostProtectionHudBadge':
        return '고스트 보호 활성화';
      case 'AiRaceFinishBanner':
        return '피니시 배너';
      default:
        return id;
    }
  }

  static String _defaultColorFor(String id) {
    if (id.contains('Finish')) return '#DC2626';
    if (id.contains('Timer')) return '#0F172A';
    if (id.contains('Tach')) return '#111827';
    if (id.contains('Ghost')) return '#0284C7';
    return '#1E293B';
  }

  static UnityUiDocument createDefaultHudDocument({String? workspaceRoot}) {
    return UnityUiDocument(
      updatedAt: UnityUiDocument._todayIso(),
      sourceFilePath:
          workspaceRoot != null ? defaultSavePath(workspaceRoot) : null,
      elements: [
        UnityUiElement(
          id: 'DistanceBox',
          label: '남은 1,180m',
          category: 'panel',
          anchorX: 0.0,
          anchorY: 1.0,
          offsetX: 168,
          offsetY: -16,
          width: 252,
          height: 58,
          backgroundHex: '#1E293B',
        ),
        UnityUiElement(
          id: 'HeroTimerPanel',
          label: '남은 시간 01:30',
          category: 'panel',
          anchorX: 0.0,
          anchorY: 1.0,
          offsetX: 22,
          offsetY: -82,
          width: 174,
          height: 62,
          backgroundHex: '#0F172A',
        ),
        UnityUiElement(
          id: 'StatsBox',
          label: 'CP 1/3 · 450 C',
          category: 'panel',
          anchorX: 1.0,
          anchorY: 1.0,
          offsetX: -22,
          offsetY: -16,
          width: 210,
          height: 54,
          backgroundHex: '#1E293B',
        ),
        UnityUiElement(
          id: 'ForzaTachPod',
          label: '84 KM/H · D3',
          category: 'panel',
          anchorX: 0.5,
          anchorY: 0.0,
          offsetX: 0,
          offsetY: 24,
          width: 256,
          height: 82,
          backgroundHex: '#111827',
        ),
        UnityUiElement(
          id: 'SteerLeftBtn',
          label: '◀ 좌회전',
          category: 'button',
          anchorX: 0.0,
          anchorY: 0.0,
          offsetX: 28,
          offsetY: 28,
          width: 112,
          height: 92,
          backgroundHex: '#334155',
        ),
        UnityUiElement(
          id: 'SteerRightBtn',
          label: '우회전 ▶',
          category: 'button',
          anchorX: 0.0,
          anchorY: 0.0,
          offsetX: 152,
          offsetY: 28,
          width: 112,
          height: 92,
          backgroundHex: '#334155',
        ),
        UnityUiElement(
          id: 'BrakePedalBtn',
          label: 'BRAKE',
          category: 'button',
          anchorX: 1.0,
          anchorY: 0.0,
          offsetX: -164,
          offsetY: 28,
          width: 112,
          height: 116,
          backgroundHex: '#B91C1C',
        ),
        UnityUiElement(
          id: 'GasPedalBtn',
          label: 'GAS',
          category: 'button',
          anchorX: 1.0,
          anchorY: 0.0,
          offsetX: -32,
          offsetY: 28,
          width: 116,
          height: 138,
          backgroundHex: '#059669',
        ),
      ],
    );
  }

  static UnityUiDocument loadFromFile(String filePath) {
    final raw = File(filePath).readAsStringSync();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return UnityUiDocument.fromJson(decoded, sourcePath: filePath);
  }

  static String encodePrettyJson(UnityUiDocument doc) {
    const encoder = JsonEncoder.withIndent('  ');
    return '${encoder.convert(doc.toJson())}\n';
  }

  static void saveToFile(UnityUiDocument doc, String filePath) {
    doc.updatedAt = UnityUiDocument._todayIso();
    doc.sourceFilePath = filePath;
    final file = File(filePath);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(encodePrettyJson(doc));
  }
}
