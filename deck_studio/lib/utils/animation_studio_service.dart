import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';

enum MotionLayerType {
  icon,
  vectorShape,
  image,
  text,
}

enum MotionEasing {
  linear('Linear'),
  easeInOut('Ease In Out'),
  easeOutBack('Pop (Back)'),
  bounceOut('Bounce'),
  elasticOut('Elastic');

  final String label;
  const MotionEasing(this.label);

  double transform(double t) {
    final c = t.clamp(0.0, 1.0);
    switch (this) {
      case MotionEasing.linear:
        return c;
      case MotionEasing.easeInOut:
        return Curves.easeInOutCubic.transform(c);
      case MotionEasing.easeOutBack:
        return Curves.easeOutBack.transform(c);
      case MotionEasing.bounceOut:
        return Curves.bounceOut.transform(c);
      case MotionEasing.elasticOut:
        return Curves.elasticOut.transform(c);
    }
  }
}

class MotionKeyframe {
  double time; // 0.0 .. 1.0
  double x;
  double y;
  double scale;
  double rotation; // degrees
  double opacity; // 0.0 .. 1.0
  double strokeProgress; // 0.0 .. 1.0 for vector path draw animation
  int colorValue;
  MotionEasing easing;

  MotionKeyframe({
    required this.time,
    this.x = 0,
    this.y = 0,
    this.scale = 1.0,
    this.rotation = 0,
    this.opacity = 1.0,
    this.strokeProgress = 1.0,
    this.colorValue = 0xFF0C8CE9,
    this.easing = MotionEasing.easeInOut,
  });

  MotionKeyframe clone() => MotionKeyframe(
        time: time,
        x: x,
        y: y,
        scale: scale,
        rotation: rotation,
        opacity: opacity,
        strokeProgress: strokeProgress,
        colorValue: colorValue,
        easing: easing,
      );
}

class MotionLayer {
  final String id;
  String name;
  MotionLayerType type;
  int iconCodePoint;
  String vectorShape; // 'circle', 'rect', 'ring', 'checkmark', 'heart', 'star'
  String? imagePath;
  String text;
  double size;
  bool isVisible;
  List<MotionKeyframe> keyframes;

  MotionLayer({
    required this.id,
    required this.name,
    required this.type,
    this.iconCodePoint = 0xe5ca, // Icons.check
    this.vectorShape = 'circle',
    this.imagePath,
    this.text = 'Motion Text',
    this.size = 96,
    this.isVisible = true,
    required this.keyframes,
  });

  MotionLayer clone() => MotionLayer(
        id: 'layer_${DateTime.now().microsecondsSinceEpoch}',
        name: '$name Copy',
        type: type,
        iconCodePoint: iconCodePoint,
        vectorShape: vectorShape,
        imagePath: imagePath,
        text: text,
        size: size,
        isVisible: isVisible,
        keyframes: keyframes.map((k) => k.clone()).toList(),
      );
}

class MotionProject {
  String name;
  int durationMs;
  bool loop;
  bool autoReverse;
  int bgColor;
  List<MotionLayer> layers;

  MotionProject({
    required this.name,
    this.durationMs = 1400,
    this.loop = true,
    this.autoReverse = false,
    this.bgColor = 0xFF141418,
    required this.layers,
  });
}

class EvaluatedMotionState {
  final double x;
  final double y;
  final double scale;
  final double rotation;
  final double opacity;
  final double strokeProgress;
  final Color color;

  const EvaluatedMotionState({
    required this.x,
    required this.y,
    required this.scale,
    required this.rotation,
    required this.opacity,
    required this.strokeProgress,
    required this.color,
  });
}

/// Core keyframe interpolation engine, project asset scanner, preset templates,
/// and production code exporters (Flutter Dart, React/CSS, Lottie JSON).
class AnimationStudioService {
  static const List<({String name, IconData icon})> curatedIcons = [
    (name: '체크', icon: Icons.check_rounded),
    (name: '하트', icon: Icons.favorite_rounded),
    (name: '별', icon: Icons.star_rounded),
    (name: '알림 벨', icon: Icons.notifications_active_rounded),
    (name: '로켓', icon: Icons.rocket_launch_rounded),
    (name: '번개', icon: Icons.bolt_rounded),
    (name: '장바구니', icon: Icons.shopping_cart_rounded),
    (name: '스파크', icon: Icons.auto_awesome),
    (name: '보안', icon: Icons.verified_user_rounded),
    (name: '재생', icon: Icons.play_arrow_rounded),
  ];

  static const List<({String id, String label})> vectorShapes = [
    (id: 'circle', label: '원형 배지'),
    (id: 'ring', label: '로딩 링'),
    (id: 'checkmark', label: '체크 벡터'),
    (id: 'heart', label: '하트 벡터'),
    (id: 'star', label: '별 벡터'),
    (id: 'rect', label: '라운드 사각'),
  ];

  /// Evaluate interpolated transform, opacity, color, and vector draw progress at normalized time t (0..1)
  static EvaluatedMotionState evaluateLayerAt(MotionLayer layer, double t) {
    final kfs = List<MotionKeyframe>.from(layer.keyframes)..sort((a, b) => a.time.compareTo(b.time));
    if (kfs.isEmpty) {
      return const EvaluatedMotionState(
        x: 0,
        y: 0,
        scale: 1,
        rotation: 0,
        opacity: 1,
        strokeProgress: 1,
        color: Color(0xFF0C8CE9),
      );
    }
    if (kfs.length == 1 || t <= kfs.first.time) {
      final k = kfs.first;
      return EvaluatedMotionState(
        x: k.x,
        y: k.y,
        scale: k.scale,
        rotation: k.rotation,
        opacity: k.opacity,
        strokeProgress: k.strokeProgress,
        color: Color(k.colorValue),
      );
    }
    if (t >= kfs.last.time) {
      final k = kfs.last;
      return EvaluatedMotionState(
        x: k.x,
        y: k.y,
        scale: k.scale,
        rotation: k.rotation,
        opacity: k.opacity,
        strokeProgress: k.strokeProgress,
        color: Color(k.colorValue),
      );
    }

    MotionKeyframe a = kfs.first;
    MotionKeyframe b = kfs.last;
    for (int i = 0; i < kfs.length - 1; i++) {
      if (t >= kfs[i].time && t <= kfs[i + 1].time) {
        a = kfs[i];
        b = kfs[i + 1];
        break;
      }
    }

    final span = (b.time - a.time).clamp(0.0001, 1.0);
    final localT = ((t - a.time) / span).clamp(0.0, 1.0);
    final eased = b.easing.transform(localT);

    double lerpD(double v1, double v2) => v1 + (v2 - v1) * eased;

    return EvaluatedMotionState(
      x: lerpD(a.x, b.x),
      y: lerpD(a.y, b.y),
      scale: lerpD(a.scale, b.scale).clamp(0.01, 5.0),
      rotation: lerpD(a.rotation, b.rotation),
      opacity: lerpD(a.opacity, b.opacity).clamp(0.0, 1.0),
      strokeProgress: lerpD(a.strokeProgress, b.strokeProgress).clamp(0.0, 1.0),
      color: Color.lerp(Color(a.colorValue), Color(b.colorValue), eased.clamp(0.0, 1.0)) ?? Color(a.colorValue),
    );
  }

  /// Scan loaded Flutter / React project for local PNG/JPG image assets so user can animate them in 1 click
  static List<File> scanProjectImages(String? projectRoot) {
    if (projectRoot == null || !Directory(projectRoot).existsSync()) return [];
    final results = <File>[];
    final candidateDirs = [
      Directory('$projectRoot/assets'),
      Directory('$projectRoot/public'),
      Directory('$projectRoot/src/assets'),
      Directory('$projectRoot/google_play_assets'),
    ];
    for (final dir in candidateDirs) {
      if (!dir.existsSync()) continue;
      for (final entity in dir.listSync(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        final lp = entity.path.toLowerCase();
        if (lp.endsWith('.png') || lp.endsWith('.jpg') || lp.endsWith('.jpeg') || lp.endsWith('.webp')) {
          results.add(entity);
        }
      }
    }
    return results.take(16).toList();
  }

  /// Preset motion templates for instant prototyping
  static MotionProject createPreset(String presetId) {
    switch (presetId) {
      case 'heart_pop':
        return MotionProject(
          name: '좋아요 하트 바운스',
          durationMs: 1200,
          loop: true,
          layers: [
            MotionLayer(
              id: 'ring_burst',
              name: '외곽 링 확산',
              type: MotionLayerType.vectorShape,
              vectorShape: 'ring',
              size: 150,
              keyframes: [
                MotionKeyframe(time: 0.0, scale: 0.2, opacity: 0.0, colorValue: 0xFFF43F5E),
                MotionKeyframe(time: 0.35, scale: 1.0, opacity: 0.9, colorValue: 0xFFF43F5E, easing: MotionEasing.easeInOut),
                MotionKeyframe(time: 0.85, scale: 1.55, opacity: 0.0, colorValue: 0xFFFB7185, easing: MotionEasing.easeInOut),
              ],
            ),
            MotionLayer(
              id: 'heart_icon',
              name: '하트 아이콘',
              type: MotionLayerType.icon,
              iconCodePoint: Icons.favorite_rounded.codePoint,
              size: 92,
              keyframes: [
                MotionKeyframe(time: 0.0, scale: 0.4, opacity: 0.5, colorValue: 0xFF94A3B8),
                MotionKeyframe(time: 0.45, scale: 1.25, opacity: 1.0, colorValue: 0xFFF43F5E, easing: MotionEasing.easeOutBack),
                MotionKeyframe(time: 0.75, scale: 1.0, opacity: 1.0, colorValue: 0xFFF43F5E, easing: MotionEasing.bounceOut),
                MotionKeyframe(time: 1.0, scale: 1.0, opacity: 1.0, colorValue: 0xFFF43F5E),
              ],
            ),
          ],
        );

      case 'spinner':
        return MotionProject(
          name: '벡터 로딩 스피너',
          durationMs: 1400,
          loop: true,
          layers: [
            MotionLayer(
              id: 'spin_ring',
              name: '회전 벡터 링',
              type: MotionLayerType.vectorShape,
              vectorShape: 'ring',
              size: 136,
              keyframes: [
                MotionKeyframe(time: 0.0, rotation: 0, strokeProgress: 0.2, colorValue: 0xFF0C8CE9, easing: MotionEasing.linear),
                MotionKeyframe(time: 0.5, rotation: 180, strokeProgress: 0.85, colorValue: 0xFF38BDF8, easing: MotionEasing.linear),
                MotionKeyframe(time: 1.0, rotation: 360, strokeProgress: 0.2, colorValue: 0xFF9747FF, easing: MotionEasing.linear),
              ],
            ),
            MotionLayer(
              id: 'center_bolt',
              name: '중앙 아이콘 펄스',
              type: MotionLayerType.icon,
              iconCodePoint: Icons.bolt_rounded.codePoint,
              size: 56,
              keyframes: [
                MotionKeyframe(time: 0.0, scale: 0.85, opacity: 0.7, colorValue: 0xFF38BDF8),
                MotionKeyframe(time: 0.5, scale: 1.15, opacity: 1.0, colorValue: 0xFFFDE047, easing: MotionEasing.easeInOut),
                MotionKeyframe(time: 1.0, scale: 0.85, opacity: 0.7, colorValue: 0xFF38BDF8, easing: MotionEasing.easeInOut),
              ],
            ),
          ],
        );

      case 'bell_shake':
        return MotionProject(
          name: '알림 벨 스윙',
          durationMs: 1100,
          loop: true,
          layers: [
            MotionLayer(
              id: 'bell_bg',
              name: '배경 원형',
              type: MotionLayerType.vectorShape,
              vectorShape: 'circle',
              size: 130,
              keyframes: [
                MotionKeyframe(time: 0.0, scale: 0.9, opacity: 0.25, colorValue: 0xFFF59E0B),
                MotionKeyframe(time: 0.5, scale: 1.08, opacity: 0.35, colorValue: 0xFFF59E0B),
                MotionKeyframe(time: 1.0, scale: 0.9, opacity: 0.25, colorValue: 0xFFF59E0B),
              ],
            ),
            MotionLayer(
              id: 'bell_icon',
              name: '알림 벨 아이콘',
              type: MotionLayerType.icon,
              iconCodePoint: Icons.notifications_active_rounded.codePoint,
              size: 80,
              keyframes: [
                MotionKeyframe(time: 0.0, rotation: 0, colorValue: 0xFFFBBF24),
                MotionKeyframe(time: 0.2, rotation: -24, colorValue: 0xFFFBBF24),
                MotionKeyframe(time: 0.45, rotation: 22, colorValue: 0xFFF59E0B),
                MotionKeyframe(time: 0.7, rotation: -14, colorValue: 0xFFFBBF24),
                MotionKeyframe(time: 1.0, rotation: 0, colorValue: 0xFFFBBF24),
              ],
            ),
          ],
        );

      case 'blank':
        return MotionProject(
          name: '새 애니메이션',
          durationMs: 1200,
          loop: true,
          layers: [
            MotionLayer(
              id: 'blank_icon',
              name: '메인 아이콘',
              type: MotionLayerType.icon,
              iconCodePoint: Icons.auto_awesome.codePoint,
              size: 88,
              keyframes: [
                MotionKeyframe(time: 0.0, scale: 0.6, opacity: 0.3, colorValue: 0xFF0C8CE9),
                MotionKeyframe(time: 0.6, scale: 1.1, opacity: 1.0, colorValue: 0xFF38BDF8, easing: MotionEasing.easeOutBack),
                MotionKeyframe(time: 1.0, scale: 1.0, opacity: 1.0, colorValue: 0xFF0C8CE9),
              ],
            ),
          ],
        );

      case 'checkmark_draw':
      default:
        return MotionProject(
          name: '체크 완료 벡터 드로우',
          durationMs: 1400,
          loop: true,
          layers: [
            MotionLayer(
              id: 'check_bg',
              name: '완료 원형 배지',
              type: MotionLayerType.vectorShape,
              vectorShape: 'circle',
              size: 140,
              keyframes: [
                MotionKeyframe(time: 0.0, scale: 0.15, opacity: 0.0, colorValue: 0xFF10B981),
                MotionKeyframe(time: 0.4, scale: 1.05, opacity: 1.0, colorValue: 0xFF10B981, easing: MotionEasing.easeOutBack),
                MotionKeyframe(time: 1.0, scale: 1.0, opacity: 1.0, colorValue: 0xFF059669),
              ],
            ),
            MotionLayer(
              id: 'check_stroke',
              name: '체크마크 벡터 드로우',
              type: MotionLayerType.vectorShape,
              vectorShape: 'checkmark',
              size: 110,
              keyframes: [
                MotionKeyframe(time: 0.0, strokeProgress: 0.0, opacity: 0.0, colorValue: 0xFFFFFFFF),
                MotionKeyframe(time: 0.3, strokeProgress: 0.0, opacity: 1.0, colorValue: 0xFFFFFFFF),
                MotionKeyframe(time: 0.78, strokeProgress: 1.0, opacity: 1.0, colorValue: 0xFFFFFFFF, easing: MotionEasing.easeInOut),
                MotionKeyframe(time: 1.0, strokeProgress: 1.0, opacity: 1.0, colorValue: 0xFFFFFFFF),
              ],
            ),
            MotionLayer(
              id: 'check_label',
              name: '완료 타이틀',
              type: MotionLayerType.text,
              text: '완료되었습니다!',
              size: 20,
              keyframes: [
                MotionKeyframe(time: 0.0, y: 120, opacity: 0.0, colorValue: 0xFFFFFFFF),
                MotionKeyframe(time: 0.55, y: 120, opacity: 0.0, colorValue: 0xFFFFFFFF),
                MotionKeyframe(time: 0.85, y: 102, opacity: 1.0, colorValue: 0xFFFFFFFF, easing: MotionEasing.easeOutBack),
                MotionKeyframe(time: 1.0, y: 102, opacity: 1.0, colorValue: 0xFFFFFFFF),
              ],
            ),
          ],
        );
    }
  }

  /// Export production-ready Flutter AnimationController Widget (.dart)
  static String generateFlutterAnimationCode(MotionProject project) {
    final className = project.name.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final safeClass = className.isEmpty ? 'DeckMotionWidget' : '${className}Motion';
    final buf = StringBuffer()
      ..writeln("import 'dart:math' as math;")
      ..writeln("import 'package:flutter/material.dart';")
      ..writeln()
      ..writeln('/// Generated by DeckStudio Motion Studio (${project.name})')
      ..writeln('class $safeClass extends StatefulWidget {')
      ..writeln('  const $safeClass({super.key});')
      ..writeln('  @override')
      ..writeln('  State<$safeClass> createState() => _${safeClass}State();')
      ..writeln('}')
      ..writeln()
      ..writeln('class _${safeClass}State extends State<$safeClass> with SingleTickerProviderStateMixin {')
      ..writeln('  late final AnimationController _ctrl;')
      ..writeln('  @override')
      ..writeln('  void initState() {')
      ..writeln('    super.initState();')
      ..writeln('    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: ${project.durationMs}));')
      ..writeln(project.loop
          ? '    _ctrl.repeat(reverse: ${project.autoReverse});'
          : '    _ctrl.forward();')
      ..writeln('  }')
      ..writeln('  @override')
      ..writeln('  void dispose() { _ctrl.dispose(); super.dispose(); }')
      ..writeln('  @override')
      ..writeln('  Widget build(BuildContext context) {')
      ..writeln('    return AnimatedBuilder(')
      ..writeln('      animation: _ctrl,')
      ..writeln('      builder: (context, _) {')
      ..writeln('        final t = _ctrl.value;')
      ..writeln('        return Stack(')
      ..writeln('          alignment: Alignment.center,')
      ..writeln('          children: [');

    for (final l in project.layers.where((e) => e.isVisible)) {
      final first = l.keyframes.isNotEmpty ? l.keyframes.first : MotionKeyframe(time: 0);
      final last = l.keyframes.isNotEmpty ? l.keyframes.last : MotionKeyframe(time: 1);
      final hex = last.colorValue.toRadixString(16).padLeft(8, '0').toUpperCase();
      buf
        ..writeln('            // Layer: ${l.name}')
        ..writeln('            Opacity(')
        ..writeln('              opacity: (${first.opacity} + (${last.opacity - first.opacity}) * t).clamp(0.0, 1.0),')
        ..writeln('              child: Transform.translate(')
        ..writeln('                offset: Offset(${first.x} + (${last.x - first.x}) * t, ${first.y} + (${last.y - first.y}) * t),')
        ..writeln('                child: Transform.rotate(')
        ..writeln('                  angle: (${first.rotation} + (${last.rotation - first.rotation}) * t) * math.pi / 180,')
        ..writeln('                  child: Transform.scale(')
        ..writeln('                    scale: ${first.scale} + (${last.scale - first.scale}) * t,')
        ..writeln(l.type == MotionLayerType.text
            ? "                    child: const Text('${l.text}', style: TextStyle(color: Color(0x$hex), fontSize: ${l.size}, fontWeight: FontWeight.bold)),"
            : '                    child: const Icon(IconData(0x${l.iconCodePoint.toRadixString(16)}, fontFamily: "MaterialIcons"), size: ${l.size}, color: Color(0x$hex)),')
        ..writeln('                  ),')
        ..writeln('                ),')
        ..writeln('              ),')
        ..writeln('            ),');
    }

    buf
      ..writeln('          ],')
      ..writeln('        );')
      ..writeln('      },')
      ..writeln('    );')
      ..writeln('  }')
      ..writeln('}');
    return buf.toString();
  }

  /// Export React / CSS @keyframes code (.tsx)
  static String generateReactCssCode(MotionProject project) {
    final sec = (project.durationMs / 1000.0).toStringAsFixed(2);
    final buf = StringBuffer()
      ..writeln('// Generated by DeckStudio Motion Studio (${project.name})')
      ..writeln('export function DeckMotionPrototype() {')
      ..writeln('  return (')
      ..writeln('    <div style={{ position: "relative", width: 280, height: 280, display: "flex", alignItems: "center", justifyContent: "center" }}>')
      ..writeln('      <style>{`');

    for (int i = 0; i < project.layers.length; i++) {
      final l = project.layers[i];
      buf.writeln('        @keyframes layer_$i {');
      for (final kf in l.keyframes) {
        final pct = (kf.time * 100).round();
        buf.writeln(
          '          $pct% { transform: translate(${kf.x.round()}px, ${kf.y.round()}px) scale(${kf.scale.toStringAsFixed(2)}) rotate(${kf.rotation.round()}deg); opacity: ${kf.opacity.toStringAsFixed(2)}; }',
        );
      }
      buf.writeln('        }');
    }

    buf.writeln('      `}</style>');
    for (int i = 0; i < project.layers.length; i++) {
      final l = project.layers[i];
      final iter = project.loop ? 'infinite' : '1';
      final dir = project.autoReverse ? 'alternate' : 'normal';
      buf.writeln(
        '      <div style={{ position: "absolute", animation: "layer_$i ${sec}s ease-in-out $iter $dir" }}>${l.type == MotionLayerType.text ? l.text : l.name}</div>',
      );
    }
    buf
      ..writeln('    </div>')
      ..writeln('  );')
      ..writeln('}');
    return buf.toString();
  }

  /// Export standard Lottie / Bodymovin 5.7.4 JSON animation file
  static String generateLottieJson(MotionProject project) {
    const fps = 60;
    final totalFrames = math.max(12, ((project.durationMs / 1000.0) * fps).round());
    final lottieLayers = <Map<String, dynamic>>[];

    for (int i = 0; i < project.layers.length; i++) {
      final l = project.layers[i];
      final posKfs = l.keyframes
          .map((k) => {'t': (k.time * totalFrames).round(), 's': [256 + k.x, 256 + k.y, 0]})
          .toList();
      final scaleKfs = l.keyframes
          .map((k) => {'t': (k.time * totalFrames).round(), 's': [k.scale * 100, k.scale * 100, 100]})
          .toList();
      final rotKfs = l.keyframes
          .map((k) => {'t': (k.time * totalFrames).round(), 's': [k.rotation]})
          .toList();
      final opKfs = l.keyframes
          .map((k) => {'t': (k.time * totalFrames).round(), 's': [k.opacity * 100]})
          .toList();

      final c = l.keyframes.isNotEmpty ? l.keyframes.last.colorValue : 0xFF0C8CE9;
      final r = ((c >> 16) & 0xFF) / 255.0;
      final g = ((c >> 8) & 0xFF) / 255.0;
      final b = (c & 0xFF) / 255.0;

      lottieLayers.add({
        'ddd': 0,
        'ind': i + 1,
        'ty': 4, // Shape layer
        'nm': l.name,
        'sr': 1,
        'ks': {
          'o': {'a': 1, 'k': opKfs},
          'r': {'a': 1, 'k': rotKfs},
          'p': {'a': 1, 'k': posKfs},
          'a': {'a': 0, 'k': [0, 0, 0]},
          's': {'a': 1, 'k': scaleKfs},
        },
        'shapes': [
          {
            'ty': 'el',
            'p': {'a': 0, 'k': [0, 0]},
            's': {'a': 0, 'k': [l.size, l.size]},
            'nm': l.vectorShape,
          },
          {
            'ty': 'fl',
            'c': {'a': 0, 'k': [r, g, b, 1]},
            'o': {'a': 0, 'k': 100},
            'nm': 'Fill',
          },
        ],
        'ip': 0,
        'op': totalFrames,
        'st': 0,
      });
    }

    return const JsonEncoder.withIndent('  ').convert({
      'v': '5.7.4',
      'fr': fps,
      'ip': 0,
      'op': totalFrames,
      'w': 512,
      'h': 512,
      'nm': project.name,
      'ddd': 0,
      'assets': [],
      'layers': lottieLayers,
    });
  }
}
