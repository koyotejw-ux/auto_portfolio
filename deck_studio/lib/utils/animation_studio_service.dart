import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'ai_agent_service.dart';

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

  static String _curveDartCode(MotionEasing e) {
    switch (e) {
      case MotionEasing.linear:
        return 'Curves.linear';
      case MotionEasing.easeInOut:
        return 'Curves.easeInOutCubic';
      case MotionEasing.easeOutBack:
        return 'Curves.easeOutBack';
      case MotionEasing.bounceOut:
        return 'Curves.bounceOut';
      case MotionEasing.elasticOut:
        return 'Curves.elasticOut';
    }
  }

  static String _buildTweenSeqCode(List<MotionKeyframe> kfs, double Function(MotionKeyframe) getter) {
    if (kfs.length < 2) {
      final v = kfs.isNotEmpty ? getter(kfs.first) : 0.0;
      return 'ConstantTween<double>(${v.toStringAsFixed(3)})';
    }
    final items = <String>[];
    for (int i = 0; i < kfs.length - 1; i++) {
      final a = kfs[i];
      final b = kfs[i + 1];
      final w = ((b.time - a.time) * 100).clamp(1.0, 100.0).toStringAsFixed(1);
      final v1 = getter(a).toStringAsFixed(3);
      final v2 = getter(b).toStringAsFixed(3);
      items.add(
        'TweenSequenceItem(tween: Tween<double>(begin: $v1, end: $v2).chain(CurveTween(curve: ${_curveDartCode(b.easing)})), weight: $w)',
      );
    }
    return 'TweenSequence<double>([\n      ${items.join(',\n      ')},\n    ])';
  }

  /// Export production-ready Flutter AnimationController Widget (.dart)
  /// with exact multi-keyframe TweenSequence + CurveTween + Vector PathMetrics CustomPainter!
  static String generateFlutterAnimationCode(MotionProject project) {
    final className = project.name.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final safeClass = className.isEmpty ? 'DeckMotionWidget' : '${className}Motion';
    final visibleLayers = project.layers.where((e) => e.isVisible).toList();
    final hasVector = visibleLayers.any((l) => l.type == MotionLayerType.vectorShape);

    final buf = StringBuffer()
      ..writeln("import 'dart:math' as math;")
      ..writeln("import 'package:flutter/material.dart';")
      ..writeln()
      ..writeln('/// Generated by DeckStudio Motion Studio (${project.name})')
      ..writeln('/// Multi-keyframe TweenSequence + CurveTween production widget')
      ..writeln('class $safeClass extends StatefulWidget {')
      ..writeln('  const $safeClass({super.key});')
      ..writeln('  @override')
      ..writeln('  State<$safeClass> createState() => _${safeClass}State();')
      ..writeln('}')
      ..writeln()
      ..writeln('class _${safeClass}State extends State<$safeClass> with SingleTickerProviderStateMixin {')
      ..writeln('  late final AnimationController _ctrl;');

    // Declare per-layer TweenSequence animations
    for (int i = 0; i < visibleLayers.length; i++) {
      final l = visibleLayers[i];
      final kfs = List<MotionKeyframe>.from(l.keyframes)..sort((a, b) => a.time.compareTo(b.time));
      buf
        ..writeln('  late final Animation<double> _x$i = ${_buildTweenSeqCode(kfs, (k) => k.x)}.animate(_ctrl);')
        ..writeln('  late final Animation<double> _y$i = ${_buildTweenSeqCode(kfs, (k) => k.y)}.animate(_ctrl);')
        ..writeln('  late final Animation<double> _scale$i = ${_buildTweenSeqCode(kfs, (k) => k.scale)}.animate(_ctrl);')
        ..writeln('  late final Animation<double> _rot$i = ${_buildTweenSeqCode(kfs, (k) => k.rotation)}.animate(_ctrl);')
        ..writeln('  late final Animation<double> _op$i = ${_buildTweenSeqCode(kfs, (k) => k.opacity)}.animate(_ctrl);');
      if (l.type == MotionLayerType.vectorShape) {
        buf.writeln('  late final Animation<double> _draw$i = ${_buildTweenSeqCode(kfs, (k) => k.strokeProgress)}.animate(_ctrl);');
      }
    }

    buf
      ..writeln()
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
      ..writeln()
      ..writeln('  @override')
      ..writeln('  Widget build(BuildContext context) {')
      ..writeln('    return AnimatedBuilder(')
      ..writeln('      animation: _ctrl,')
      ..writeln('      builder: (context, _) {')
      ..writeln('        return Stack(')
      ..writeln('          alignment: Alignment.center,')
      ..writeln('          children: [');

    for (int i = 0; i < visibleLayers.length; i++) {
      final l = visibleLayers[i];
      final last = l.keyframes.isNotEmpty ? l.keyframes.last : MotionKeyframe(time: 1);
      final hex = last.colorValue.toRadixString(16).padLeft(8, '0').toUpperCase();
      String childCode;
      if (l.type == MotionLayerType.text) {
        childCode = "const Text('${l.text}', style: TextStyle(color: Color(0x$hex), fontSize: ${l.size}, fontWeight: FontWeight.bold))";
      } else if (l.type == MotionLayerType.image) {
        final imgName = (l.imagePath ?? 'assets/app_icon.png').replaceAll(r'\', '/').split('/').last;
        childCode = "Image.asset('assets/$imgName', width: ${l.size}, height: ${l.size}, fit: BoxFit.contain)";
      } else if (l.type == MotionLayerType.vectorShape) {
        childCode = "SizedBox(width: ${l.size}, height: ${l.size}, child: CustomPaint(painter: _DeckVectorDrawPainter(shape: '${l.vectorShape}', color: const Color(0x$hex), progress: _draw$i.value.clamp(0.0, 1.0))))";
      } else {
        childCode = 'const Icon(IconData(0x${l.iconCodePoint.toRadixString(16)}, fontFamily: "MaterialIcons"), size: ${l.size}, color: Color(0x$hex))';
      }

      buf
        ..writeln('            // Layer $i: ${l.name}')
        ..writeln('            Opacity(')
        ..writeln('              opacity: _op$i.value.clamp(0.0, 1.0),')
        ..writeln('              child: Transform.translate(')
        ..writeln('                offset: Offset(_x$i.value, _y$i.value),')
        ..writeln('                child: Transform.rotate(')
        ..writeln('                  angle: _rot$i.value * math.pi / 180.0,')
        ..writeln('                  child: Transform.scale(')
        ..writeln('                    scale: _scale$i.value.clamp(0.01, 5.0),')
        ..writeln('                    child: $childCode,')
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

    if (hasVector) {
      buf
        ..writeln()
        ..writeln('class _DeckVectorDrawPainter extends CustomPainter {')
        ..writeln('  final String shape;')
        ..writeln('  final Color color;')
        ..writeln('  final double progress;')
        ..writeln('  const _DeckVectorDrawPainter({required this.shape, required this.color, required this.progress});')
        ..writeln('  @override')
        ..writeln('  void paint(Canvas canvas, Size size) {')
        ..writeln('    final c = Offset(size.width / 2, size.height / 2);')
        ..writeln('    final r = math.min(c.dx, c.dy) * 0.85;')
        ..writeln('    if (shape == "circle") { canvas.drawCircle(c, r, Paint()..color = color); return; }')
        ..writeln('    if (shape == "ring") {')
        ..writeln('      canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 2, math.pi * 2 * progress.clamp(0.05, 1.0), false, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 9..strokeCap = StrokeCap.round);')
        ..writeln('      return;')
        ..writeln('    }')
        ..writeln('    if (shape == "checkmark") {')
        ..writeln('      final p = Path()..moveTo(size.width * 0.22, size.height * 0.52)..lineTo(size.width * 0.44, size.height * 0.72)..lineTo(size.width * 0.78, size.height * 0.30);')
        ..writeln('      final paint = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 10..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;')
        ..writeln('      for (final m in p.computeMetrics()) { canvas.drawPath(m.extractPath(0, m.length * progress), paint); }')
        ..writeln('    }')
        ..writeln('  }')
        ..writeln('  @override')
        ..writeln('  bool shouldRepaint(covariant _DeckVectorDrawPainter old) => old.progress != progress;')
        ..writeln('}');
    }
    return buf.toString();
  }

  /// Generate a multi-keyframe MotionProject using Gemini AI, with smart procedural fallback
  static Future<MotionProject> generateMotionWithAi({
    required String prompt,
    String? activeImagePath,
  }) async {
    try {
      final aiPrompt = '''
You are a Motion Designer (Rive/Lottie/Flutter).
User request: "$prompt"
Return ONLY valid JSON (no markdown fences):
{"name":"Korean title","durationMs":1400,"layers":[{"name":"str","type":"icon|vectorShape|text","vectorShape":"circle|ring|checkmark|heart|star|rect","text":"str","size":96,"keyframes":[{"time":0.0,"x":0,"y":0,"scale":0.5,"rotation":0,"opacity":0.0,"strokeProgress":0.0,"colorValue":4279012585,"easing":"linear|easeInOut|easeOutBack|bounceOut|elasticOut"}]}]}
Use 2-3 layers and 3-4 keyframes per layer.
''';
      final config = AiAgentService.loadConfig();
      final raw = await AiAgentService.sendPrompt(
        config: config,
        systemPrompt: 'You are a senior motion designer. Output ONLY raw JSON.',
        history: const [],
        userMessage: aiPrompt,
      );
      if (raw.contains('{')) {
        final s = raw.indexOf('{');
        final e = raw.lastIndexOf('}');
        if (e > s) {
          final j = jsonDecode(raw.substring(s, e + 1)) as Map<String, dynamic>;
          final rawLayers = (j['layers'] as List?) ?? [];
          final parsedLayers = <MotionLayer>[];
          for (int i = 0; i < rawLayers.length; i++) {
            final l = rawLayers[i] as Map<String, dynamic>;
            final tStr = l['type'] as String? ?? 'icon';
            final lType = MotionLayerType.values.firstWhere((v) => v.name == tStr, orElse: () => MotionLayerType.icon);
            final kfs = ((l['keyframes'] as List?) ?? []).whereType<Map<String, dynamic>>().map((k) {
              final eStr = k['easing'] as String? ?? 'easeInOut';
              final easing = MotionEasing.values.firstWhere((v) => v.name == eStr, orElse: () => MotionEasing.easeInOut);
              return MotionKeyframe(
                time: (k['time'] as num?)?.toDouble() ?? 0.0,
                x: (k['x'] as num?)?.toDouble() ?? 0.0,
                y: (k['y'] as num?)?.toDouble() ?? 0.0,
                scale: (k['scale'] as num?)?.toDouble() ?? 1.0,
                rotation: (k['rotation'] as num?)?.toDouble() ?? 0.0,
                opacity: (k['opacity'] as num?)?.toDouble() ?? 1.0,
                strokeProgress: (k['strokeProgress'] as num?)?.toDouble() ?? 1.0,
                colorValue: (k['colorValue'] as num?)?.toInt() ?? 0xFF0C8CE9,
                easing: easing,
              );
            }).toList();
            if (kfs.isNotEmpty) {
              parsedLayers.add(MotionLayer(
                id: 'ai_layer_$i',
                name: l['name'] as String? ?? 'AI 레이어 ${i + 1}',
                type: lType,
                vectorShape: l['vectorShape'] as String? ?? 'circle',
                text: l['text'] as String? ?? 'Motion',
                size: (l['size'] as num?)?.toDouble() ?? 96,
                keyframes: kfs,
              ));
            }
          }
          if (parsedLayers.isNotEmpty) {
            return MotionProject(
              name: j['name'] as String? ?? prompt,
              durationMs: (j['durationMs'] as num?)?.toInt().clamp(400, 4000) ?? 1400,
              loop: true,
              layers: parsedLayers,
            );
          }
        }
      }
    } catch (_) {}

    // Smart procedural fallback for instant offline/no-key motion generation
    final low = prompt.toLowerCase();
    if (low.contains('로켓') || low.contains('발사') || low.contains('rocket') || low.contains('launch')) {
      return MotionProject(
        name: '로켓 발사 모션',
        durationMs: 1400,
        loop: true,
        layers: [
          MotionLayer(
            id: 'r_ring',
            name: '발사 파동 링',
            type: MotionLayerType.vectorShape,
            vectorShape: 'ring',
            size: 160,
            keyframes: [
              MotionKeyframe(time: 0.0, scale: 0.3, opacity: 0.0, colorValue: 0xFF38BDF8),
              MotionKeyframe(time: 0.45, scale: 1.15, opacity: 0.85, colorValue: 0xFF0C8CE9, easing: MotionEasing.easeOutBack),
              MotionKeyframe(time: 1.0, scale: 1.6, opacity: 0.0, colorValue: 0xFF9747FF),
            ],
          ),
          MotionLayer(
            id: 'r_icon',
            name: '로켓 아이콘',
            type: MotionLayerType.icon,
            iconCodePoint: Icons.rocket_launch_rounded.codePoint,
            size: 92,
            keyframes: [
              MotionKeyframe(time: 0.0, y: 70, scale: 0.7, rotation: -12, opacity: 0.0, colorValue: 0xFF38BDF8),
              MotionKeyframe(time: 0.45, y: 0, scale: 1.15, rotation: 0, opacity: 1.0, colorValue: 0xFFFFFFFF, easing: MotionEasing.easeOutBack),
              MotionKeyframe(time: 1.0, y: -90, scale: 0.9, rotation: 10, opacity: 0.0, colorValue: 0xFFFDE047, easing: MotionEasing.easeInOut),
            ],
          ),
        ],
      );
    }
    if (low.contains('하트') || low.contains('좋아요') || low.contains('heart')) {
      return createPreset('heart_pop');
    }
    if (low.contains('로딩') || low.contains('스피너') || low.contains('spin')) {
      return createPreset('spinner');
    }
    if (low.contains('벨') || low.contains('알림') || low.contains('bell')) {
      return createPreset('bell_shake');
    }
    // Default: App Icon Bounce & Sparkle Intro
    return MotionProject(
      name: '앱 아이콘 탄성 인트로',
      durationMs: 1400,
      loop: true,
      layers: [
        MotionLayer(
          id: 'ai_glow',
          name: '글로우 링',
          type: MotionLayerType.vectorShape,
          vectorShape: 'ring',
          size: 165,
          keyframes: [
            MotionKeyframe(time: 0.0, scale: 0.5, rotation: 0, opacity: 0.0, colorValue: 0xFF0C8CE9),
            MotionKeyframe(time: 0.5, scale: 1.1, rotation: 180, opacity: 0.85, colorValue: 0xFF38BDF8, easing: MotionEasing.easeInOut),
            MotionKeyframe(time: 1.0, scale: 1.4, rotation: 360, opacity: 0.0, colorValue: 0xFF9747FF),
          ],
        ),
        MotionLayer(
          id: 'ai_hero',
          name: activeImagePath != null ? '앱 아이콘 이미지' : '메인 아이콘',
          type: activeImagePath != null ? MotionLayerType.image : MotionLayerType.icon,
          imagePath: activeImagePath,
          iconCodePoint: Icons.auto_awesome.codePoint,
          size: 100,
          keyframes: [
            MotionKeyframe(time: 0.0, y: 40, scale: 0.35, rotation: -18, opacity: 0.0, colorValue: 0xFF38BDF8),
            MotionKeyframe(time: 0.45, y: -8, scale: 1.2, rotation: 6, opacity: 1.0, colorValue: 0xFFFFFFFF, easing: MotionEasing.easeOutBack),
            MotionKeyframe(time: 0.75, y: 0, scale: 1.0, rotation: 0, opacity: 1.0, colorValue: 0xFFFFFFFF, easing: MotionEasing.bounceOut),
            MotionKeyframe(time: 1.0, y: 0, scale: 1.0, rotation: 0, opacity: 1.0, colorValue: 0xFFFFFFFF),
          ],
        ),
      ],
    );
  }

  /// Pure-Dart Animated GIF89a Encoder (216-color uniform web palette + LZW compression + infinite loop)
  /// Zero external packages required — outputs universally playable .gif bytes!
  static Uint8List encodeAnimatedGif({
    required List<Uint8List> rgbaFrames,
    required int width,
    required int height,
    int delayCs = 6, // 60ms per frame (~16fps)
  }) {
    final out = BytesBuilder();
    // 1. GIF89a Header
    out.add(ascii.encode('GIF89a'));

    // 2. Logical Screen Descriptor (256-color Global Color Table: 0xF7)
    out.add([
      width & 0xFF, (width >> 8) & 0xFF,
      height & 0xFF, (height >> 8) & 0xFF,
      0xF7, // GCT flag=1, color res=7, sort=0, size=7 (256 colors)
      0x00, // background color index
      0x00, // pixel aspect ratio
    ]);

    // 3. 256-Color Global Color Table (6x6x6 RGB cube = 216 colors + 40 grayscale/padding)
    for (int r = 0; r < 6; r++) {
      for (int g = 0; g < 6; g++) {
        for (int b = 0; b < 6; b++) {
          out.add([r * 51, g * 51, b * 51]);
        }
      }
    }
    for (int i = 216; i < 256; i++) {
      final v = ((i - 216) * 255 ~/ 39).clamp(0, 255);
      out.add([v, v, v]);
    }

    // 4. NETSCAPE2.0 Application Extension (infinite loop)
    out.add([
      0x21, 0xFF, 0x0B,
      ...ascii.encode('NETSCAPE2.0'),
      0x03, 0x01, 0x00, 0x00, // loop forever
      0x00,
    ]);

    // 5. Encode each frame
    for (final rgba in rgbaFrames) {
      // Graphic Control Extension
      out.add([
        0x21, 0xF9, 0x04,
        0x04, // dispose = do not dispose
        delayCs & 0xFF, (delayCs >> 8) & 0xFF,
        0x00,
        0x00,
      ]);

      // Image Descriptor
      out.add([
        0x2C,
        0x00, 0x00, 0x00, 0x00,
        width & 0xFF, (width >> 8) & 0xFF,
        height & 0xFF, (height >> 8) & 0xFF,
        0x00, // no local color table
      ]);

      // Quantize RGBA -> 6x6x6 palette index
      final pixelCount = width * height;
      final indices = Uint8List(pixelCount);
      for (int i = 0; i < pixelCount; i++) {
        final o = i * 4;
        if (o + 2 < rgba.length) {
          final r = (rgba[o] * 5 + 127) ~/ 255;
          final g = (rgba[o + 1] * 5 + 127) ~/ 255;
          final b = (rgba[o + 2] * 5 + 127) ~/ 255;
          indices[i] = r * 36 + g * 6 + b;
        }
      }

      // LZW Encode (minCodeSize = 8)
      out.addByte(8);
      final lzwBytes = _lzwEncode(indices, 8);
      int pos = 0;
      while (pos < lzwBytes.length) {
        final chunk = math.min(255, lzwBytes.length - pos);
        out.addByte(chunk);
        out.add(lzwBytes.sublist(pos, pos + chunk));
        pos += chunk;
      }
      out.addByte(0x00); // block terminator
    }

    // 6. GIF Trailer
    out.addByte(0x3B);
    return out.toBytes();
  }

  static Uint8List _lzwEncode(Uint8List indices, int minCodeSize) {
    final clearCode = 1 << minCodeSize;
    final eoiCode = clearCode + 1;
    int codeSize = minCodeSize + 1;
    int nextCode = eoiCode + 1;
    final dict = <int, int>{};

    final bytes = BytesBuilder();
    int bitBuf = 0;
    int bitCount = 0;

    void writeCode(int code) {
      bitBuf |= (code << bitCount);
      bitCount += codeSize;
      while (bitCount >= 8) {
        bytes.addByte(bitBuf & 0xFF);
        bitBuf >>= 8;
        bitCount -= 8;
      }
    }

    writeCode(clearCode);
    if (indices.isEmpty) {
      writeCode(eoiCode);
      if (bitCount > 0) bytes.addByte(bitBuf & 0xFF);
      return bytes.toBytes();
    }

    int prefix = indices[0];
    for (int i = 1; i < indices.length; i++) {
      final k = indices[i];
      final key = (prefix << 8) | k;
      final existing = dict[key];
      if (existing != null) {
        prefix = existing;
      } else {
        writeCode(prefix);
        if (nextCode < 4096) {
          dict[key] = nextCode++;
          if (nextCode > (1 << codeSize) && codeSize < 12) {
            codeSize++;
          }
        } else {
          writeCode(clearCode);
          dict.clear();
          codeSize = minCodeSize + 1;
          nextCode = eoiCode + 1;
        }
        prefix = k;
      }
    }
    writeCode(prefix);
    writeCode(eoiCode);
    if (bitCount > 0) bytes.addByte(bitBuf & 0xFF);
    return bytes.toBytes();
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
