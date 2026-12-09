import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

/// A single 3D waypoint `[x, y, z]` in meters.
class Map3DWaypoint {
  double x;
  double y;
  double z;

  Map3DWaypoint(this.x, this.y, this.z);

  factory Map3DWaypoint.fromJsonList(List<dynamic> list) {
    final x = list.isNotEmpty ? (list[0] as num).toDouble() : 0.0;
    final y = list.length > 1 ? (list[1] as num).toDouble() : 0.0;
    final z = list.length > 2 ? (list[2] as num).toDouble() : 0.0;
    return Map3DWaypoint(x, y, z);
  }

  List<num> toJsonList() {
    num clean(double v) {
      final rounded = (v * 10).round() / 10.0;
      return rounded == rounded.roundToDouble() ? rounded.toInt() : rounded;
    }

    return [clean(x), clean(y), clean(z)];
  }

  Map3DWaypoint copy() => Map3DWaypoint(x, y, z);

  double distanceTo(Map3DWaypoint other) {
    final dx = other.x - x;
    final dy = other.y - y;
    final dz = other.z - z;
    return math.sqrt(dx * dx + dy * dy + dz * dz);
  }
}

/// Per-stage environment density & atmosphere settings (trees, rocks, clouds, fog, mountains).
class Map3DEnvironmentConfig {
  double treeDensity; // 0.0 (none) ~ 2.0 (200%)
  double rockDensity; // 0.0 ~ 2.0
  double cloudDensity; // 0.0 ~ 2.0
  double fogDensity; // 0.0 ~ 2.0
  double mountainHeightScale; // 0.3 ~ 2.0
  bool showWarningPosts;

  Map3DEnvironmentConfig({
    this.treeDensity = 1.0,
    this.rockDensity = 1.0,
    this.cloudDensity = 1.0,
    this.fogDensity = 1.0,
    this.mountainHeightScale = 1.0,
    this.showWarningPosts = true,
  });

  factory Map3DEnvironmentConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return Map3DEnvironmentConfig();
    return Map3DEnvironmentConfig(
      treeDensity: ((json['treeDensity'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 2.0),
      rockDensity: ((json['rockDensity'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 2.0),
      cloudDensity: ((json['cloudDensity'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 2.0),
      fogDensity: ((json['fogDensity'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 2.0),
      mountainHeightScale: ((json['mountainHeightScale'] as num?)?.toDouble() ?? 1.0).clamp(0.3, 2.0),
      showWarningPosts: (json['showWarningPosts'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'treeDensity': double.parse(treeDensity.toStringAsFixed(2)),
    'rockDensity': double.parse(rockDensity.toStringAsFixed(2)),
    'cloudDensity': double.parse(cloudDensity.toStringAsFixed(2)),
    'fogDensity': double.parse(fogDensity.toStringAsFixed(2)),
    'mountainHeightScale': double.parse(mountainHeightScale.toStringAsFixed(2)),
    'showWarningPosts': showWarningPosts,
  };

  Map3DEnvironmentConfig copy() => Map3DEnvironmentConfig(
    treeDensity: treeDensity,
    rockDensity: rockDensity,
    cloudDensity: cloudDensity,
    fogDensity: fogDensity,
    mountainHeightScale: mountainHeightScale,
    showWarningPosts: showWarningPosts,
  );
}

/// An individually placed 3D prop on a stage (tree, boulder, jump ramp, arch, warning sign, etc.).
class Map3DProp {
  String id;
  String kind; // pine_tree, boulder, warning_post, rock_arch, jump_ramp, log_bridge
  double x;
  double y;
  double z;
  double scale;
  double yawDeg;

  Map3DProp({
    required this.id,
    required this.kind,
    required this.x,
    required this.y,
    required this.z,
    this.scale = 1.0,
    this.yawDeg = 0.0,
  });

  factory Map3DProp.fromJson(Map<String, dynamic> json) {
    return Map3DProp(
      id: (json['id'] ?? 'prop_${DateTime.now().microsecondsSinceEpoch}').toString(),
      kind: (json['kind'] ?? 'pine_tree').toString(),
      x: (json['x'] as num?)?.toDouble() ?? 0.0,
      y: (json['y'] as num?)?.toDouble() ?? 0.0,
      z: (json['z'] as num?)?.toDouble() ?? 0.0,
      scale: ((json['scale'] as num?)?.toDouble() ?? 1.0).clamp(0.2, 5.0),
      yawDeg: (json['yawDeg'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'x': double.parse(x.toStringAsFixed(1)),
    'y': double.parse(y.toStringAsFixed(1)),
    'z': double.parse(z.toStringAsFixed(1)),
    'scale': double.parse(scale.toStringAsFixed(2)),
    'yawDeg': double.parse(yawDeg.toStringAsFixed(1)),
  };

  Map3DProp copy() => Map3DProp(
    id: id,
    kind: kind,
    x: x,
    y: y,
    z: z,
    scale: scale,
    yawDeg: yawDeg,
  );
}

/// Editable stage definition matching `assets/maps/chapters.json`.
class Map3DStage {
  String id;
  int stageNumber;
  String nameKo;
  String nameEn;
  double roadWidthMeters;
  int lengthMeters;
  int maxSlopeDeg;
  int difficulty;
  int rewardCoins;
  List<String> hazards;
  int checkpoints;
  List<Map3DWaypoint> waypoints;
  Map3DEnvironmentConfig environment;
  List<Map3DProp> props;
  Map<String, dynamic> extraFields;

  Map3DStage({
    required this.id,
    required this.stageNumber,
    required this.nameKo,
    required this.nameEn,
    required this.roadWidthMeters,
    required this.lengthMeters,
    required this.maxSlopeDeg,
    required this.difficulty,
    required this.rewardCoins,
    required this.hazards,
    required this.checkpoints,
    required this.waypoints,
    Map3DEnvironmentConfig? environment,
    List<Map3DProp>? props,
    Map<String, dynamic>? extraFields,
  }) : environment = environment ?? Map3DEnvironmentConfig(),
       props = props ?? <Map3DProp>[],
       extraFields = extraFields ?? <String, dynamic>{};

  static const Set<String> _knownKeys = {
    'id',
    'stageNumber',
    'nameKo',
    'nameEn',
    'roadWidthMeters',
    'lengthMeters',
    'maxSlopeDeg',
    'difficulty',
    'rewardCoins',
    'hazards',
    'checkpoints',
    'waypoints',
    'environment',
    'props',
  };

  factory Map3DStage.fromJson(Map<String, dynamic> json) {
    final extra = <String, dynamic>{};
    json.forEach((k, v) {
      if (!_knownKeys.contains(k)) extra[k] = v;
    });
    final rawWps = (json['waypoints'] as List<dynamic>?) ?? const [];
    final wps = rawWps
        .whereType<List<dynamic>>()
        .map(Map3DWaypoint.fromJsonList)
        .toList();
    if (wps.length < 2) {
      wps.clear();
      wps.addAll([Map3DWaypoint(0, 0, 0), Map3DWaypoint(0, 4, 80)]);
    }
    final rawProps = (json['props'] as List<dynamic>?) ?? const [];
    final parsedProps = rawProps
        .whereType<Map<String, dynamic>>()
        .map(Map3DProp.fromJson)
        .toList();
    return Map3DStage(
      id: (json['id'] ?? 'stage_1').toString(),
      stageNumber: (json['stageNumber'] as num?)?.toInt() ?? 1,
      nameKo: (json['nameKo'] ?? '새 스테이지').toString(),
      nameEn: (json['nameEn'] ?? 'New Stage').toString(),
      roadWidthMeters: (json['roadWidthMeters'] as num?)?.toDouble() ?? 3.0,
      lengthMeters: (json['lengthMeters'] as num?)?.toInt() ?? 260,
      maxSlopeDeg: (json['maxSlopeDeg'] as num?)?.toInt() ?? 15,
      difficulty: (json['difficulty'] as num?)?.toInt() ?? 1,
      rewardCoins: (json['rewardCoins'] as num?)?.toInt() ?? 200,
      hazards: ((json['hazards'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      checkpoints: (json['checkpoints'] as num?)?.toInt() ?? 2,
      waypoints: wps,
      environment: Map3DEnvironmentConfig.fromJson(
        json['environment'] as Map<String, dynamic>?,
      ),
      props: parsedProps,
      extraFields: extra,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'stageNumber': stageNumber,
      'nameKo': nameKo,
      'nameEn': nameEn,
      'roadWidthMeters': double.parse(roadWidthMeters.toStringAsFixed(2)),
      'lengthMeters': lengthMeters,
      'maxSlopeDeg': maxSlopeDeg,
      'difficulty': difficulty,
      'rewardCoins': rewardCoins,
      'hazards': List<String>.from(hazards),
      'checkpoints': checkpoints,
      'waypoints': waypoints.map((w) => w.toJsonList()).toList(),
      'environment': environment.toJson(),
      'props': props.map((p) => p.toJson()).toList(),
    };
    extraFields.forEach((k, v) {
      if (!map.containsKey(k)) map[k] = v;
    });
    return map;
  }

  Map3DStage copy({String? newId, int? newStageNumber}) {
    return Map3DStage(
      id: newId ?? id,
      stageNumber: newStageNumber ?? stageNumber,
      nameKo: nameKo,
      nameEn: nameEn,
      roadWidthMeters: roadWidthMeters,
      lengthMeters: lengthMeters,
      maxSlopeDeg: maxSlopeDeg,
      difficulty: difficulty,
      rewardCoins: rewardCoins,
      hazards: List<String>.from(hazards),
      checkpoints: checkpoints,
      waypoints: waypoints.map((w) => w.copy()).toList(),
      environment: environment.copy(),
      props: props.map((p) => p.copy()).toList(),
      extraFields: Map<String, dynamic>.from(extraFields),
    );
  }
}

/// Chapter grouping stages in `chapters.json`.
class Map3DChapter {
  String id;
  int index;
  String titleKo;
  String titleEn;
  String themeColor;
  String skyPreset;
  int unlockCost;
  List<Map3DStage> stages;
  Map<String, dynamic> extraFields;

  Map3DChapter({
    required this.id,
    required this.index,
    required this.titleKo,
    required this.titleEn,
    required this.themeColor,
    required this.skyPreset,
    required this.unlockCost,
    required this.stages,
    Map<String, dynamic>? extraFields,
  }) : extraFields = extraFields ?? <String, dynamic>{};

  static const Set<String> _knownKeys = {
    'id',
    'index',
    'titleKo',
    'titleEn',
    'themeColor',
    'skyPreset',
    'unlockCost',
    'stages',
  };

  factory Map3DChapter.fromJson(Map<String, dynamic> json) {
    final extra = <String, dynamic>{};
    json.forEach((k, v) {
      if (!_knownKeys.contains(k)) extra[k] = v;
    });
    final rawStages = (json['stages'] as List<dynamic>?) ?? const [];
    return Map3DChapter(
      id: (json['id'] ?? 'ch1').toString(),
      index: (json['index'] as num?)?.toInt() ?? 1,
      titleKo: (json['titleKo'] ?? '챕터 1').toString(),
      titleEn: (json['titleEn'] ?? 'Chapter 1').toString(),
      themeColor: (json['themeColor'] ?? '#0EA5E9').toString(),
      skyPreset: (json['skyPreset'] ?? 'alpine_mist').toString(),
      unlockCost: (json['unlockCost'] as num?)?.toInt() ?? 0,
      stages: rawStages
          .whereType<Map<String, dynamic>>()
          .map(Map3DStage.fromJson)
          .toList(),
      extraFields: extra,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'index': index,
      'titleKo': titleKo,
      'titleEn': titleEn,
      'themeColor': themeColor,
      'skyPreset': skyPreset,
      'unlockCost': unlockCost,
      'stages': stages.map((s) => s.toJson()).toList(),
    };
    extraFields.forEach((k, v) {
      if (!map.containsKey(k)) map[k] = v;
    });
    return map;
  }
}

/// Top-level 3D map document (compatible with `assets/maps/chapters.json`).
class Map3DDocument {
  int schemaVersion;
  String updatedAt;
  List<Map3DChapter> chapters;
  Map<String, dynamic> extraFields;
  String? sourceFilePath;

  Map3DDocument({
    this.schemaVersion = 1,
    required this.updatedAt,
    required this.chapters,
    Map<String, dynamic>? extraFields,
    this.sourceFilePath,
  }) : extraFields = extraFields ?? <String, dynamic>{};

  static const Set<String> _knownKeys = {
    'schemaVersion',
    'updatedAt',
    'chapters',
  };

  factory Map3DDocument.fromJson(
    Map<String, dynamic> json, {
    String? sourcePath,
  }) {
    final extra = <String, dynamic>{};
    json.forEach((k, v) {
      if (!_knownKeys.contains(k)) extra[k] = v;
    });
    final rawChapters = (json['chapters'] as List<dynamic>?) ?? const [];
    return Map3DDocument(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      updatedAt: (json['updatedAt'] ?? _todayIso()).toString(),
      chapters: rawChapters
          .whereType<Map<String, dynamic>>()
          .map(Map3DChapter.fromJson)
          .toList(),
      extraFields: extra,
      sourceFilePath: sourcePath,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'schemaVersion': schemaVersion,
      'updatedAt': updatedAt,
      'chapters': chapters.map((c) => c.toJson()).toList(),
    };
    extraFields.forEach((k, v) {
      if (!map.containsKey(k)) map[k] = v;
    });
    return map;
  }

  static String _todayIso() {
    final now = DateTime.now();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '${now.year}-$m-$d';
  }
}

/// Service for loading, editing, analyzing, and saving 3D map JSON files (`chapters.json`).
class Map3DEditorService {
  static const List<String> knownPropKinds = [
    'pine_tree',
    'boulder',
    'warning_post',
    'rock_arch',
    'jump_ramp',
    'log_bridge',
  ];

  static String propLabelKo(String kind) {
    switch (kind) {
      case 'pine_tree':
        return '소나무';
      case 'boulder':
        return '절벽 바위';
      case 'warning_post':
        return '경고 표지판';
      case 'rock_arch':
        return '암석 아치';
      case 'jump_ramp':
        return '점프대';
      case 'log_bridge':
        return '통나무 다리';
      default:
        return kind;
    }
  }

  static const List<String> knownHazards = [
    'sheer_drop_right',
    'sheer_drop_left',
    'sheer_drop_both',
    'blind_hairpin',
    'narrow_plank_bridge',
    'crosswind',
    'steep_incline',
    'falling_rocks',
    'razor_ridge',
    'low_grip_ice',
    'rope_suspension',
    'twin_log_bridge',
    'cliff_jump_gap',
    'rock_arch_tunnel',
  ];

  static String hazardLabelKo(String key) {
    switch (key) {
      case 'sheer_drop_right':
        return '우측 낭떠러지';
      case 'sheer_drop_left':
        return '좌측 낭떠러지';
      case 'sheer_drop_both':
        return '양측 낭떠러지';
      case 'blind_hairpin':
        return '블라인드 헤어핀';
      case 'narrow_plank_bridge':
        return '좁은 나무다리';
      case 'crosswind':
        return '강한 측풍';
      case 'steep_incline':
        return '급경사 오르막';
      case 'falling_rocks':
        return '낙석 위험';
      case 'razor_ridge':
        return '칼날 능선';
      case 'low_grip_ice':
        return '빙판 저마찰';
      case 'rope_suspension':
        return '로프 현수교';
      case 'twin_log_bridge':
        return '쌍통나무 다리';
      case 'cliff_jump_gap':
        return '절벽 점프 갭';
      case 'rock_arch_tunnel':
        return '절벽 암석 터널';
      default:
        return key;
    }
  }

  /// Auto-detects `assets/maps/chapters.json` from a loaded workspace root if present.
  static String? detectChaptersJsonPath(String? workspaceRoot) {
    if (workspaceRoot == null || workspaceRoot.trim().isEmpty) return null;
    final candidate = File(
      '$workspaceRoot${Platform.pathSeparator}assets${Platform.pathSeparator}maps${Platform.pathSeparator}chapters.json',
    );
    if (candidate.existsSync()) return candidate.path;
    return null;
  }

  static Map3DDocument loadFromJsonString(
    String rawJson, {
    String? sourcePath,
  }) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    return Map3DDocument.fromJson(decoded, sourcePath: sourcePath);
  }

  static Map3DDocument loadFromFile(String filePath) {
    final file = File(filePath);
    final raw = file.readAsStringSync();
    return loadFromJsonString(raw, sourcePath: filePath);
  }

  static String encodePrettyJson(Map3DDocument doc) {
    const encoder = JsonEncoder.withIndent('  ');
    return '${encoder.convert(doc.toJson())}\n';
  }

  static void saveToFile(Map3DDocument doc, String filePath) {
    doc.updatedAt = Map3DDocument._todayIso();
    doc.sourceFilePath = filePath;
    final file = File(filePath);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(encodePrettyJson(doc));
  }

  static Map3DDocument createDefaultDocument() {
    return Map3DDocument(
      schemaVersion: 1,
      updatedAt: Map3DDocument._todayIso(),
      chapters: [
        Map3DChapter(
          id: 'ch1_custom_ridge',
          index: 1,
          titleKo: '챕터 1 · 커스텀 절벽 트랙',
          titleEn: 'Chapter 1 · Custom Cliff Track',
          themeColor: '#0EA5E9',
          skyPreset: 'alpine_mist',
          unlockCost: 0,
          stages: [
            Map3DStage(
              id: 'ch1_s1',
              stageNumber: 1,
              nameKo: '1층 · 산기슭 절벽 진입로',
              nameEn: 'Tier 1 · Foothill Cliff Trail',
              roadWidthMeters: 3.4,
              lengthMeters: 266,
              maxSlopeDeg: 12,
              difficulty: 1,
              rewardCoins: 150,
              hazards: ['sheer_drop_right'],
              checkpoints: 1,
              waypoints: [
                Map3DWaypoint(0, 0, 0),
                Map3DWaypoint(0, 2, 55),
                Map3DWaypoint(14, 7, 120),
                Map3DWaypoint(18, 12, 185),
                Map3DWaypoint(6, 16, 260),
              ],
            ),
            Map3DStage(
              id: 'ch1_s2',
              stageNumber: 2,
              nameKo: '2층 · 나선 계곡 나무다리',
              nameEn: 'Tier 2 · Spiral Canyon Bridges',
              roadWidthMeters: 3.0,
              lengthMeters: 334,
              maxSlopeDeg: 16,
              difficulty: 2,
              rewardCoins: 220,
              hazards: ['sheer_drop_both', 'blind_hairpin'],
              checkpoints: 2,
              waypoints: [
                Map3DWaypoint(0, 0, 0),
                Map3DWaypoint(-18, 6, 70),
                Map3DWaypoint(20, 14, 150),
                Map3DWaypoint(-14, 21, 235),
                Map3DWaypoint(10, 26, 320),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Computes total 3D polyline length in meters.
  static double computeTotalLength(List<Map3DWaypoint> waypoints) {
    if (waypoints.length < 2) return 0.0;
    double sum = 0.0;
    for (int i = 1; i < waypoints.length; i++) {
      sum += waypoints[i - 1].distanceTo(waypoints[i]);
    }
    return sum;
  }

  /// Computes signed slope angle (degrees) between two waypoints.
  static double computeSegmentSlopeDeg(Map3DWaypoint a, Map3DWaypoint b) {
    final dx = b.x - a.x;
    final dz = b.z - a.z;
    final horiz = math.sqrt(dx * dx + dz * dz);
    if (horiz < 1e-4) return 0.0;
    return math.atan2(b.y - a.y, horiz) * 180.0 / math.pi;
  }

  /// Computes maximum absolute slope angle across all segments in degrees.
  static double computeMaxSlopeDeg(List<Map3DWaypoint> waypoints) {
    if (waypoints.length < 2) return 0.0;
    double maxDeg = 0.0;
    for (int i = 0; i < waypoints.length - 1; i++) {
      final deg = computeSegmentSlopeDeg(waypoints[i], waypoints[i + 1]).abs();
      if (deg > maxDeg) maxDeg = deg;
    }
    return maxDeg;
  }

  /// Catmull-Rom 3D spline evaluation matching Unity's `ProceduralCliffTrackBuilder.EvalSplinePos`.
  static Map3DWaypoint evalCatmullRom(
    List<Map3DWaypoint> waypoints,
    int segIdx,
    double t,
  ) {
    if (waypoints.isEmpty) return Map3DWaypoint(0, 0, 0);
    if (waypoints.length == 1) return waypoints.first.copy();
    final last = waypoints.length - 1;
    final p0 = waypoints[math.max(0, segIdx - 1)];
    final p1 = waypoints[segIdx.clamp(0, last)];
    final p2 = waypoints[(segIdx + 1).clamp(0, last)];
    final p3 = waypoints[math.min(last, segIdx + 2)];
    final t2 = t * t;
    final t3 = t2 * t;

    double interp(double v0, double v1, double v2, double v3) {
      return 0.5 *
          ((2.0 * v1) +
              (-v0 + v2) * t +
              (2.0 * v0 - 5.0 * v1 + 4.0 * v2 - v3) * t2 +
              (-v0 + 3.0 * v1 - 3.0 * v2 + v3) * t3);
    }

    return Map3DWaypoint(
      interp(p0.x, p1.x, p2.x, p3.x),
      interp(p0.y, p1.y, p2.y, p3.y),
      interp(p0.z, p1.z, p2.z, p3.z),
    );
  }

  /// Smooths interior waypoint Y elevations to eliminate abrupt vertical spikes.
  static void smoothHeights(List<Map3DWaypoint> waypoints) {
    if (waypoints.length < 3) return;
    final nextY = List<double>.filled(waypoints.length, 0.0);
    nextY[0] = waypoints.first.y;
    nextY[waypoints.length - 1] = waypoints.last.y;
    for (int i = 1; i < waypoints.length - 1; i++) {
      nextY[i] =
          (waypoints[i - 1].y + waypoints[i].y * 2.0 + waypoints[i + 1].y) *
              0.25;
    }
    for (int i = 1; i < waypoints.length - 1; i++) {
      waypoints[i].y = (nextY[i] * 10).round() / 10.0;
    }
  }

  /// Syncs a stage's `lengthMeters` and `maxSlopeDeg` metadata from its 3D waypoints.
  static void syncStageMetrics(Map3DStage stage) {
    stage.lengthMeters = computeTotalLength(stage.waypoints).round();
    stage.maxSlopeDeg = computeMaxSlopeDeg(stage.waypoints).round();
  }

  /// Generates a ready-to-paste Unity C# `List<Vector3>` snippet for the stage.
  static String exportUnityWaypointsSnippet(Map3DStage stage) {
    final buf = StringBuffer();
    buf.writeln('// ${stage.id} - ${stage.nameEn}');
    buf.writeln('var waypoints = new List<Vector3>');
    buf.writeln('{');
    for (final w in stage.waypoints) {
      buf.writeln(
        '    new Vector3(${w.x.toStringAsFixed(1)}f, ${w.y.toStringAsFixed(1)}f, ${w.z.toStringAsFixed(1)}f),',
      );
    }
    buf.writeln('};');
    return buf.toString();
  }
}
