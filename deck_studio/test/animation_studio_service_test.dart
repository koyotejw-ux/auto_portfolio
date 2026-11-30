import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deck_studio/utils/animation_studio_service.dart';
import 'package:deck_studio/widgets/animation_studio_modal.dart';

void main() {
  group('AnimationStudioService — Keyframe Engine & Flutter/React/Lottie Export', () {
    test('interpolates keyframes accurately and exports valid Flutter, React/CSS, and Lottie JSON', () {
      final proj = AnimationStudioService.createPreset('checkmark_draw');
      expect(proj.layers.length, 3);

      final strokeLayer = proj.layers.firstWhere((l) => l.vectorShape == 'checkmark');
      final s0 = AnimationStudioService.evaluateLayerAt(strokeLayer, 0.0);
      final sMid = AnimationStudioService.evaluateLayerAt(strokeLayer, 0.54);
      final s1 = AnimationStudioService.evaluateLayerAt(strokeLayer, 1.0);
      expect(s0.strokeProgress, closeTo(0.0, 0.01));
      expect(sMid.strokeProgress, greaterThan(0.2));
      expect(s1.strokeProgress, closeTo(1.0, 0.01));

      final flutterCode = AnimationStudioService.generateFlutterAnimationCode(proj);
      expect(flutterCode, contains('AnimationController'));
      expect(flutterCode, contains('TweenSequence<double>'));
      expect(flutterCode, contains('_DeckVectorDrawPainter'));

      final reactCode = AnimationStudioService.generateReactCssCode(proj);
      expect(reactCode, contains('@keyframes layer_0'));

      final lottieRaw = AnimationStudioService.generateLottieJson(proj);
      final lottieJson = jsonDecode(lottieRaw) as Map<String, dynamic>;
      expect(lottieJson['v'], '5.7.4');
      expect((lottieJson['layers'] as List).length, 3);

      // Verify pure-Dart Animated GIF89a binary output
      final frame1 = Uint8List.fromList(List.filled(16 * 16 * 4, 200));
      final frame2 = Uint8List.fromList(List.filled(16 * 16 * 4, 80));
      final gifBytes = AnimationStudioService.encodeAnimatedGif(
        rgbaFrames: [frame1, frame2],
        width: 16,
        height: 16,
      );
      expect(ascii.decode(gifBytes.sublist(0, 6)), 'GIF89a');
      expect(gifBytes.last, 0x3B);
    });

    test('generates AI / procedural multi-layer motion from prompt', () async {
      final rocket = await AnimationStudioService.generateMotionWithAi(prompt: '로켓 발사 모션');
      expect(rocket.layers.length, greaterThanOrEqualTo(2));
      expect(rocket.layers.first.keyframes.length, greaterThanOrEqualTo(3));
    });

    testWidgets('renders AnimationStudioModal cleanly without overflow and switches presets & layers',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const Scaffold(body: AnimationStudioModal()),
        ),
      );
      // Use pump with duration instead of pumpAndSettle because animation loops continuously
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Motion Studio'), findsOneWidget);
      expect(find.text('체크 드로우'), findsOneWidget);
      expect(find.text('키프레임 속성'), findsOneWidget);
      expect(find.text('AI 모션 자동 생성'), findsOneWidget);
      expect(find.text('GIF / PNG 시퀀스'), findsOneWidget);

      // Switch to Heart Bounce preset
      await tester.tap(find.text('하트 바운스'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('하트 아이콘'), findsWidgets);

      // Add a new icon layer
      await tester.tap(find.text('아이콘'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('아이콘 레이어 3'), findsWidgets);
    });
  });
}
