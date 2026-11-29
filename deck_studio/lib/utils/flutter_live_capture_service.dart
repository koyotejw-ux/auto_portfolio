import 'dart:convert';
import 'dart:io';

/// Result of capturing a single Flutter screen via live headless Flutter rendering
class LiveCapturedScreen {
  final String screenName;
  final String filePath;
  final String imagePath;
  final List<Map<String, dynamic>> widgets;

  LiveCapturedScreen({
    required this.screenName,
    required this.filePath,
    required this.imagePath,
    required this.widgets,
  });
}

/// Runs the target Flutter project's real widget engine in headless mode
/// to capture pixel-accurate 100% real screenshots (with system Korean/English & MaterialIcons fonts)
/// and exact RenderBox widget coordinates/text/styles as JSON.
class FlutterLiveCaptureService {
  /// Cache directory inside the target Flutter project
  static String getCacheDir(String projectRoot) =>
      '${projectRoot.replaceAll(r'\', '/')}/.deck_studio_cache';

  /// Locate Flutter SDK root to load MaterialIcons-Regular.otf for real icon rendering
  static Future<String?> _findMaterialIconsFontPath() async {
    try {
      final res = await Process.run('where', ['flutter'], runInShell: true);
      if (res.exitCode == 0) {
        final lines = res.stdout.toString().split(RegExp(r'[\r\n]+'));
        for (final line in lines) {
          final trimmed = line.trim();
          if (trimmed.isEmpty) continue;
          final flutterBinDir = File(trimmed).parent; // .../flutter/bin
          final candidate =
              '${flutterBinDir.path}/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
                  .replaceAll(r'\', '/');
          if (File(candidate).existsSync()) return candidate;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Detect package name and riverpod usage from pubspec.yaml
  static Map<String, dynamic> _inspectPubspec(String projectRoot) {
    final pubspecFile = File('$projectRoot/pubspec.yaml');
    if (!pubspecFile.existsSync()) {
      return {'name': 'app', 'usesRiverpod': false};
    }
    final text = pubspecFile.readAsStringSync();
    final nameMatch = RegExp(r'^name:\s*([a-zA-Z0-9_]+)', multiLine: true).firstMatch(text);
    final usesRiverpod = text.contains('flutter_riverpod') || text.contains('hooks_riverpod');
    return {
      'name': nameMatch?.group(1) ?? 'app',
      'usesRiverpod': usesRiverpod,
    };
  }

  /// Check if a Dart screen class can be instantiated with zero required constructor args
  static bool _hasZeroArgConstructor(String content, String className) {
    // 1. Default constructor (no constructor declared at all)
    final ctorRegex = RegExp('$className\\s*\\(([\\s\\S]*?)\\)');
    final match = ctorRegex.firstMatch(content);
    if (match == null) return true;

    final params = match.group(1)!.trim();
    if (params.isEmpty) return true;
    // Named params without 'required' (e.g. {super.key, this.initialOpenVoice = false})
    if (params.startsWith('{') && !params.contains('required ')) return true;
    return false;
  }

  /// Convert file path inside lib/ to package import URI
  static String? _toPackageImport(String projectRoot, String filePath, String pkgName) {
    final normRoot = projectRoot.replaceAll(r'\', '/');
    final normFile = filePath.replaceAll(r'\', '/');
    final libPrefix = '$normRoot/lib/';
    if (!normFile.startsWith(libPrefix)) return null;
    final rel = normFile.substring(libPrefix.length);
    return 'package:$pkgName/$rel';
  }

  /// Run live Flutter capture for the selected screen files.
  /// Calls [onLog] with real-time progress messages.
  static Future<Map<String, LiveCapturedScreen>> captureScreens({
    required String projectRoot,
    required List<File> screenFiles,
    void Function(String log)? onLog,
  }) async {
    final results = <String, LiveCapturedScreen>{};
    final normRoot = projectRoot.replaceAll(r'\', '/');
    final cacheDirPath = getCacheDir(normRoot);
    final cacheDir = Directory(cacheDirPath);
    if (!cacheDir.existsSync()) {
      cacheDir.createSync(recursive: true);
    }

    final pubspecInfo = _inspectPubspec(normRoot);
    final pkgName = pubspecInfo['name'] as String;
    final usesRiverpod = pubspecInfo['usesRiverpod'] as bool;
    final materialIconsPath = await _findMaterialIconsFontPath();

    onLog?.call('🔍 프로젝트 분석 완료: $pkgName (Riverpod: $usesRiverpod)');

    // Collect instantiable screen targets
    final targets = <Map<String, String>>[];
    final usedAliases = <String>{};

    for (final file in screenFiles) {
      try {
        final content = file.readAsStringSync();
        final classMatch = RegExp(
          r'class\s+([A-Za-z0-9_]+)\s+extends\s+(StatefulWidget|StatelessWidget|ConsumerWidget|ConsumerStatefulWidget|HookWidget)',
        ).firstMatch(content);
        if (classMatch == null) continue;
        final className = classMatch.group(1)!;
        if (!_hasZeroArgConstructor(content, className)) continue;

        final importUri = _toPackageImport(normRoot, file.path, pkgName);
        if (importUri == null) continue;

        final alias = 'scr_${targets.length}';
        if (usedAliases.contains(alias)) continue;
        usedAliases.add(alias);

        targets.add({
          'alias': alias,
          'className': className,
          'importUri': importUri,
          'filePath': file.path.replaceAll(r'\', '/'),
        });
      } catch (_) {}
    }

    if (targets.isEmpty) {
      onLog?.call('⚠️ 단독 실행 가능한 화면을 찾지 못했습니다.');
      return results;
    }

    onLog?.call('🎬 총 ${targets.length}개 실제 화면 렌더링 드라이버 생성 중...');

    // Generate temporary live capture test driver inside target project
    final driverPath = '$normRoot/test/_deck_studio_live_capture_test.dart';
    final driverDir = Directory('$normRoot/test');
    if (!driverDir.existsSync()) driverDir.createSync(recursive: true);

    final importsBuf = StringBuffer();
    for (final t in targets) {
      importsBuf.writeln("import '${t['importUri']}' as ${t['alias']};");
    }

    final targetEntriesBuf = StringBuffer();
    for (final t in targets) {
      targetEntriesBuf.writeln(
        "  {'name': '${t['className']}', 'filePath': r'${t['filePath']}', 'builder': () => ${t['alias']}.${t['className']}()},",
      );
    }

    final driverCode = '''
// AUTO-GENERATED TEMPORARY DRIVER BY DECKSTUDIO - WILL BE REMOVED AUTOMATICALLY
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
${usesRiverpod ? "import 'package:flutter_riverpod/flutter_riverpod.dart';" : ""}
$importsBuf

Future<void> _loadRealFonts() async {
  // 1. Load Windows Korean + Latin system fonts for base + all GoogleFonts weight variants (no Ahem boxes!)
  final baseFamilies = [
    'Roboto',
    'Inter',
    'NotoSansKR',
    'NotoSans',
    'Poppins',
    'Montserrat',
    'Pretendard',
    'PressStart2P',
    'Malgun Gothic',
    '',
  ];
  final googleWeightSuffixes = [
    '',
    '_thin',
    '_extraLight',
    '_light',
    '_regular',
    '_medium',
    '_semiBold',
    '_bold',
    '_extraBold',
    '_black',
    '_100',
    '_200',
    '_300',
    '_400',
    '_500',
    '_600',
    '_700',
    '_800',
    '_900',
  ];
  final winRegular = File(r'C:/Windows/Fonts/malgun.ttf');
  final winBold = File(r'C:/Windows/Fonts/malgunbd.ttf');
  if (winRegular.existsSync()) {
    final regBytes = Uint8List.fromList(winRegular.readAsBytesSync());
    final boldBytes = winBold.existsSync() ? Uint8List.fromList(winBold.readAsBytesSync()) : regBytes;
    for (final base in baseFamilies) {
      for (final suffix in googleWeightSuffixes) {
        if (base.isEmpty && suffix.isNotEmpty) continue;
        final family = '\$base\$suffix';
        final loader = FontLoader(family);
        final isBoldVariant = suffix.contains('bold') ||
            suffix.contains('Bold') ||
            suffix.contains('black') ||
            suffix.contains('700') ||
            suffix.contains('800') ||
            suffix.contains('900');
        loader.addFont(Future.value(ByteData.view((isBoldVariant ? boldBytes : regBytes).buffer)));
        if (suffix.isEmpty) {
          loader.addFont(Future.value(ByteData.view(boldBytes.buffer)));
        }
        await loader.load();
      }
    }
  }
  // 2. Load MaterialIcons font so all Icons.* render crisply
  ${materialIconsPath != null ? """
  final iconFile = File(r'$materialIconsPath');
  if (iconFile.existsSync()) {
    final iconBytes = Uint8List.fromList(iconFile.readAsBytesSync());
    final iconLoader = FontLoader('MaterialIcons');
    iconLoader.addFont(Future.value(ByteData.view(iconBytes.buffer)));
    await iconLoader.load();
  }
  """ : ""}
}

void _setupMockPlatformChannels() {
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channels = [
    'plugins.flutter.io/shared_preferences',
    'plugins.flutter.io/path_provider',
    'plugins.flutter.io/google_mobile_ads',
    'dexterous.com/flutter/local_notifications',
    'dev.fluttercommunity.plus/package_info',
    'plugins.flutter.io/url_launcher',
  ];
  for (final ch in channels) {
    messenger.setMockMethodCallHandler(MethodChannel(ch), (MethodCall call) async {
      if (call.method == 'getAll') return <String, Object>{};
      if (call.method.contains('Directory') || call.method.contains('Path')) return Directory.systemTemp.path;
      return null;
    });
  }
}

List<Map<String, dynamic>> _extractWidgetBounds(Element rootElement, RenderBox boundaryBox) {
  final results = <Map<String, dynamic>>[];
  final seen = <String>{};

  void visit(Element el) {
    final widget = el.widget;
    final ro = el.renderObject;
    if (ro is RenderBox && ro.hasSize) {
      try {
        final topLeft = ro.localToGlobal(Offset.zero, ancestor: boundaryBox);
        final size = ro.size;
        if (size.width >= 6 &&
            size.height >= 6 &&
            topLeft.dx >= -10 &&
            topLeft.dy >= -10 &&
            topLeft.dx < 395 &&
            topLeft.dy < 850) {
          if (widget is Text) {
            final textStr = (widget.data ?? widget.textSpan?.toPlainText() ?? '').trim();
            if (textStr.isNotEmpty) {
              final style = widget.style;
              final key = 't_\${textStr}_\${topLeft.dx.round()}_\${topLeft.dy.round()}';
              if (!seen.contains(key)) {
                seen.add(key);
                results.add({
                  'type': 'text',
                  'text': textStr,
                  'x': double.parse(topLeft.dx.toStringAsFixed(1)),
                  'y': double.parse(topLeft.dy.toStringAsFixed(1)),
                  'width': double.parse(size.width.toStringAsFixed(1)),
                  'height': double.parse(size.height.toStringAsFixed(1)),
                  'fontSize': style?.fontSize ?? 14.0,
                  'color': style?.color?.value ?? 0xFFFFFFFF,
                  'fontWeight': style?.fontWeight?.index ?? 4,
                });
              }
            }
          } else if (widget is DecoratedBox && size.width >= 60 && size.height >= 28 && size.height < 420) {
            final dec = widget.decoration;
            if (dec is BoxDecoration && (dec.color != null || dec.gradient != null)) {
              double radius = 0.0;
              final br = dec.borderRadius;
              if (br is BorderRadius) {
                radius = br.topLeft.x;
              }
              final bgColorVal = dec.color?.value ??
                  (dec.gradient is LinearGradient && (dec.gradient as LinearGradient).colors.isNotEmpty
                      ? (dec.gradient as LinearGradient).colors.first.value
                      : 0xFF1A212E);
              final isBtn = size.height >= 32 && size.height <= 64 && size.width >= 80 && radius >= 8;
              final key = 'b_\${topLeft.dx.round()}_\${topLeft.dy.round()}_\${size.width.round()}_\${size.height.round()}';
              if (!seen.contains(key) && radius > 0) {
                seen.add(key);
                results.add({
                  'type': isBtn ? 'button_box' : 'card_box',
                  'x': double.parse(topLeft.dx.toStringAsFixed(1)),
                  'y': double.parse(topLeft.dy.toStringAsFixed(1)),
                  'width': double.parse(size.width.toStringAsFixed(1)),
                  'height': double.parse(size.height.toStringAsFixed(1)),
                  'bgColor': bgColorVal,
                  'borderRadius': double.parse(radius.toStringAsFixed(1)),
                });
              }
            }
          }
        }
      } catch (_) {}
    }
    el.visitChildren(visit);
  }

  rootElement.visitChildren(visit);
  return results;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final targets = <Map<String, dynamic>>[
$targetEntriesBuf
  ];

  testWidgets('DeckStudio Live Screen Capture', (WidgetTester tester) async {
    await _loadRealFonts();
    _setupMockPlatformChannels();

    // Match real Korean user environment locale so L10n renders identically to real launched app
    tester.platformDispatcher.localeTestValue = const Locale('ko', 'KR');
    tester.platformDispatcher.localesTestValue = const [Locale('ko', 'KR')];

    final origOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      // Ignore layout overflow or async plugin warnings during capture
    };

    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final cacheDir = Directory(r'$cacheDirPath');
    if (!cacheDir.existsSync()) cacheDir.createSync(recursive: true);

    for (final t in targets) {
      final name = t['name'] as String;
      final filePath = t['filePath'] as String;
      final builder = t['builder'] as Widget Function();
      final boundaryKey = GlobalKey();

      try {
        final screenWidget = builder();
        Widget app = MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('ko', 'KR'),
          themeMode: ThemeMode.dark,
          theme: ThemeData.light(useMaterial3: true),
          darkTheme: ThemeData.dark(useMaterial3: true),
          home: RepaintBoundary(
            key: boundaryKey,
            child: screenWidget,
          ),
        );
        ${usesRiverpod ? "app = ProviderScope(child: app);" : ""}

        await tester.pumpWidget(app);
        await tester.pump(const Duration(milliseconds: 300));

        // Precache all Image.asset / Image widgets so app_icon.png & images render 100% crisply on first screen too!
        final ctxForImg = boundaryKey.currentContext;
        if (ctxForImg != null) {
          await tester.runAsync(() async {
            final futures = <Future<void>>[];
            void findImgs(Element el) {
              if (el.widget is Image) {
                final img = el.widget as Image;
                futures.add(precacheImage(img.image, el).catchError((_) {}));
              }
              el.visitChildren(findImgs);
            }
            (ctxForImg as Element).visitChildren(findImgs);
            if (futures.isNotEmpty) {
              await Future.wait(futures).timeout(const Duration(seconds: 3), onTimeout: () => []);
            }
          });
        }

        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(milliseconds: 1200));

        final ctx = boundaryKey.currentContext;
        if (ctx != null) {
          final boundary = ctx.findRenderObject() as RenderRepaintBoundary?;
          if (boundary != null) {
            final ui.Image image = await tester.runAsync(() async {
              return await boundary.toImage(pixelRatio: 2.0);
            }) ?? await boundary.toImage(pixelRatio: 2.0);

            final byteData = await tester.runAsync(() async {
              return await image.toByteData(format: ui.ImageByteFormat.png);
            });

            if (byteData != null) {
              final pngPath = '$cacheDirPath/live_\$name.png';
              File(pngPath).writeAsBytesSync(byteData.buffer.asUint8List());

              final widgets = _extractWidgetBounds(ctx as Element, boundary);
              final jsonPath = '$cacheDirPath/live_\$name.json';
              File(jsonPath).writeAsStringSync(jsonEncode({
                'screenName': name,
                'filePath': filePath,
                'imagePath': pngPath,
                'widgets': widgets,
              }));
              print('DECKSTUDIO_CAPTURED:\$name:\${widgets.length}');
            }
          }
        }
      } catch (e) {
        print('DECKSTUDIO_SKIP:\$name:\$e');
      }
    }

    // Clear widget tree & settle any pending timers cleanly
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));

    FlutterError.onError = origOnError;
    tester.platformDispatcher.clearLocaleTestValue();
    tester.platformDispatcher.clearLocalesTestValue();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
''';

    final driverFile = File(driverPath);
    driverFile.writeAsStringSync(driverCode);

    try {
      onLog?.call('🚀 실제 Flutter 렌더링 엔진 실행 중 (실제 픽셀 + 위젯 트리 추출)...');
      final process = await Process.start(
        'flutter',
        ['test', 'test/_deck_studio_live_capture_test.dart', '--no-pub'],
        workingDirectory: normRoot,
        runInShell: true,
      );

      process.stdout.transform(utf8.decoder).listen((data) {
        for (final line in data.split('\n')) {
          final trimmed = line.trim();
          if (trimmed.startsWith('DECKSTUDIO_CAPTURED:')) {
            final parts = trimmed.split(':');
            if (parts.length >= 3) {
              onLog?.call('✅ 실제 렌더링 캡처 완료: ${parts[1]} (추출 위젯 ${parts[2]}개)');
            }
          } else if (trimmed.startsWith('DECKSTUDIO_SKIP:')) {
            onLog?.call('⚠️ 일부 화면 건너뜀: $trimmed');
          }
        }
      });

      process.stderr.transform(utf8.decoder).listen((data) {
        final trimmed = data.trim();
        if (trimmed.isNotEmpty && !trimmed.contains('Waiting for another flutter command')) {
          onLog?.call('ℹ️ $trimmed');
        }
      });

      await process.exitCode;
    } finally {
      // Always clean up temporary driver file so target repo stays 100% clean
      try {
        if (driverFile.existsSync()) driverFile.deleteSync();
      } catch (_) {}
    }

    // Load all captured JSON + PNG results
    if (cacheDir.existsSync()) {
      for (final entity in cacheDir.listSync()) {
        if (entity is File && entity.path.endsWith('.json')) {
          try {
            final decoded = jsonDecode(entity.readAsStringSync()) as Map<String, dynamic>;
            final name = decoded['screenName'] as String;
            final fp = decoded['filePath'] as String;
            final img = decoded['imagePath'] as String;
            final rawWidgets = (decoded['widgets'] as List? ?? [])
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
            if (File(img).existsSync()) {
              results[fp] = LiveCapturedScreen(
                screenName: name,
                filePath: fp,
                imagePath: img,
                widgets: rawWidgets,
              );
            }
          } catch (_) {}
        }
      }
    }

    onLog?.call('🎉 실제 화면 렌더링 데이터 수집 완료! (총 ${results.length}개 화면 실물 렌더링 성공)');
    return results;
  }

  /// Load any previously captured screen from `.deck_studio_cache`
  static LiveCapturedScreen? loadCachedCapture(String projectRoot, String screenName) {
    final cacheDirPath = getCacheDir(projectRoot);
    final jsonFile = File('$cacheDirPath/live_$screenName.json');
    if (!jsonFile.existsSync()) return null;
    try {
      final decoded = jsonDecode(jsonFile.readAsStringSync()) as Map<String, dynamic>;
      final img = decoded['imagePath'] as String;
      if (!File(img).existsSync()) return null;
      return LiveCapturedScreen(
        screenName: decoded['screenName'] as String,
        filePath: decoded['filePath'] as String,
        imagePath: img,
        widgets: (decoded['widgets'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
      );
    } catch (_) {
      return null;
    }
  }
}
