import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/deck_model.dart';
import 'flutter_live_capture_service.dart';
import 'version_history_service.dart';

enum FlutterComponentCategory {
  page,        // Full Screens / Pages (Scaffold)
  modal,       // Dialog / AlertDialog / Custom Modal / Overlays
  bottomSheet, // BottomSheet / ModalBottomSheet / DraggableScrollableSheet
  widget,      // Standalone UI Widget Component
}

class ParsedFlutterScreen {
  final String filePath;
  final String fileName;
  final String screenName;
  final FlutterComponentCategory category;
  final List<DeckElement> elements;
  final Color backgroundColor;

  ParsedFlutterScreen({
    required this.filePath,
    required this.fileName,
    required this.screenName,
    required this.category,
    required this.elements,
    this.backgroundColor = const Color(0xFF141414),
  });

  String get categoryLabel {
    switch (category) {
      case FlutterComponentCategory.page:
        return '페이지 (Page)';
      case FlutterComponentCategory.modal:
        return '모달 다이얼로그 (Modal)';
      case FlutterComponentCategory.bottomSheet:
        return '바텀시트 (BottomSheet)';
      case FlutterComponentCategory.widget:
        return 'UI 컴포넌트 (Widget)';
    }
  }

  DeckSlide toDeckSlide(int pageNumber) {
    return DeckSlide(
      id: 'flutter_slide_${DateTime.now().millisecondsSinceEpoch}_$pageNumber',
      title: '[$categoryLabel] $screenName',
      pageNumber: pageNumber,
      backgroundColor: backgroundColor,
      elements: elements,
    );
  }
}

/// Project-wide context extracted once per Flutter project:
/// - L10n / ARB string dictionary (Korean preferred, English fallback)
/// - Theme Colors & Gradients
/// - App Icon / Asset paths
class FlutterProjectContext {
  final String projectRoot;
  final Map<String, String> l10nMap;
  final Map<String, Color> colorMap;
  final Map<String, List<String>> gradientMap;
  final String? appIconPath;

  FlutterProjectContext({
    required this.projectRoot,
    required this.l10nMap,
    required this.colorMap,
    required this.gradientMap,
    this.appIconPath,
  });

  Color get darkBg => colorMap['darkBg'] ?? colorMap['backgroundDark'] ?? const Color(0xFF0F141C);
  Color get lightBg => colorMap['lightBg'] ?? colorMap['backgroundLight'] ?? const Color(0xFFF6F8FC);
  Color get darkSurface => colorMap['darkSurface'] ?? colorMap['surfaceDark'] ?? const Color(0xFF1A212E);
  Color get lightSurface => colorMap['lightSurface'] ?? Colors.white;
  Color get darkBorder => colorMap['darkCardBorder'] ?? const Color(0xFF2B3648);
  Color get lightBorder => colorMap['lightCardBorder'] ?? const Color(0xFFE2E8F0);
  Color get primaryColor =>
      colorMap['primaryBlue'] ??
      colorMap['primary'] ??
      colorMap['primaryColor'] ??
      colorMap['accentBlue'] ??
      const Color(0xFF0051FF);
  Color get accentColor =>
      colorMap['accentCyan'] ??
      colorMap['accentPurple'] ??
      colorMap['accentMagenta'] ??
      colorMap['accentMint'] ??
      const Color(0xFF00D2FF);

  List<String>? get primaryGradient =>
      gradientMap['primaryGradient'] ??
      gradientMap['heroGradient'] ??
      (gradientMap.isNotEmpty ? gradientMap.values.first : null);

  static String colorToHex(Color c) {
    return '#${c.value.toRadixString(16).padLeft(8, '0').toUpperCase()}';
  }
}

class _UiSection {
  final String name;
  final String code;
  final List<String> texts;
  final List<String> icons;
  final List<String>? gradientColors;
  final Color? accentColor;
  final bool isGrid;
  final bool isButton;
  final bool isBanner;

  _UiSection({
    required this.name,
    required this.code,
    required this.texts,
    required this.icons,
    this.gradientColors,
    this.accentColor,
    this.isGrid = false,
    this.isButton = false,
    this.isBanner = false,
  });
}

class FlutterProjectParser {
  static final Map<String, FlutterProjectContext> _contextCache = {};

  /// Clear cached project contexts (call when reloading a project)
  static void clearCache() => _contextCache.clear();

  /// Locate project root (folder containing pubspec.yaml)
  static String findProjectRoot(File file) {
    Directory dirCursor = file.parent;
    for (int depth = 0; depth < 8; depth++) {
      if (File('${dirCursor.path}/pubspec.yaml').existsSync()) {
        return dirCursor.path;
      }
      if (dirCursor.parent.path == dirCursor.path) break;
      dirCursor = dirCursor.parent;
    }
    return file.parent.path;
  }

  /// Build or fetch cached FlutterProjectContext for theme, l10n, and assets
  static FlutterProjectContext getProjectContext(String projectRoot) {
    if (_contextCache.containsKey(projectRoot)) {
      return _contextCache[projectRoot]!;
    }

    final l10nMap = <String, String>{};
    final colorMap = <String, Color>{};
    final gradientMap = <String, List<String>>{};
    String? appIconPath;

    // 1. Find app icon in assets/
    final iconCandidates = [
      '$projectRoot/assets/app_icon.png',
      '$projectRoot/assets/icon/app_icon.png',
      '$projectRoot/assets/icons/app_icon.png',
      '$projectRoot/assets/images/app_icon.png',
      '$projectRoot/assets/logo.png',
      '$projectRoot/assets/images/logo.png',
    ];
    for (final p in iconCandidates) {
      if (File(p).existsSync()) {
        appIconPath = p;
        break;
      }
    }

    final libDir = Directory('$projectRoot/lib');
    if (libDir.existsSync()) {
      final allFiles = libDir
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .toList();

      // 2. Parse ARB files (l10n/*.arb)
      for (final f in allFiles) {
        final lowerPath = f.path.replaceAll(r'\', '/').toLowerCase();
        if (lowerPath.endsWith('.arb')) {
          try {
            final decoded = jsonDecode(f.readAsStringSync());
            if (decoded is Map) {
              final isKo = lowerPath.contains('_ko');
              decoded.forEach((k, v) {
                if (k is String && !k.startsWith('@') && v is String) {
                  if (isKo || !l10nMap.containsKey(k)) {
                    l10nMap[k] = v;
                  }
                }
              });
            }
          } catch (_) {}
        }
      }

      // 3. Parse Dart l10n / strings / theme / color files
      for (final f in allFiles) {
        final lowerPath = f.path.replaceAll(r'\', '/').toLowerCase();
        if (!lowerPath.endsWith('.dart')) continue;

        final isL10nFile = lowerPath.contains('l10n') ||
            lowerPath.contains('localization') ||
            lowerPath.contains('strings') ||
            lowerPath.contains('translation');
        final isThemeFile = lowerPath.contains('color') ||
            lowerPath.contains('theme') ||
            lowerPath.contains('palette');

        if (!isL10nFile && !isThemeFile) continue;

        try {
          final code = f.readAsStringSync();

          // Extract L10n map entries: 'key': { LanguageType.ko: '값', ... } or 'key': '값'
          if (isL10nFile) {
            final koBlockRegex = RegExp(
              r"'([a-zA-Z0-9_]+)'\s*:\s*\{[^}]*\.ko\s*:\s*'([^'\n\r]+)'",
              multiLine: true,
            );
            for (final m in koBlockRegex.allMatches(code)) {
              l10nMap[m.group(1)!] = m.group(2)!;
            }
            final enBlockRegex = RegExp(
              r"'([a-zA-Z0-9_]+)'\s*:\s*\{[^}]*\.en\s*:\s*'([^'\n\r]+)'",
              multiLine: true,
            );
            for (final m in enBlockRegex.allMatches(code)) {
              l10nMap.putIfAbsent(m.group(1)!, () => m.group(2)!);
            }
            // Simple key-value map: 'key': 'value'
            final simpleKv = RegExp(r"'([a-zA-Z0-9_]{3,})'\s*:\s*'([^'\n\r]{1,80})'");
            for (final m in simpleKv.allMatches(code)) {
              l10nMap.putIfAbsent(m.group(1)!, () => m.group(2)!);
            }
          }

          // Extract Colors: static const Color name = Color(0xFF...)
          if (isThemeFile) {
            final colorDefRegex = RegExp(
              r'static\s+const\s+(?:Color\s+)?([a-zA-Z0-9_]+)\s*=\s*Color\s*\(\s*0x([0-9a-fA-F]{8})\s*\)',
            );
            for (final m in colorDefRegex.allMatches(code)) {
              final hex = int.tryParse(m.group(2)!, radix: 16);
              if (hex != null) {
                colorMap[m.group(1)!] = Color(hex);
              }
            }

            // Extract LinearGradients: static const LinearGradient name = LinearGradient(... colors: [Color(0x...), ...])
            final gradDefRegex = RegExp(
              r'static\s+const\s+(?:LinearGradient\s+)?([a-zA-Z0-9_]+)\s*=\s*LinearGradient\s*\([\s\S]*?colors:\s*\[([^\]]+)\]',
            );
            for (final m in gradDefRegex.allMatches(code)) {
              final name = m.group(1)!;
              final listBody = m.group(2)!;
              final hexList = RegExp(r'Color\s*\(\s*0x([0-9a-fA-F]{8})\s*\)')
                  .allMatches(listBody)
                  .map((cm) => '#${cm.group(1)!.toUpperCase()}')
                  .toList();
              if (hexList.length >= 2) {
                gradientMap[name] = hexList;
              }
            }
          }
        } catch (_) {}
      }
    }

    final ctx = FlutterProjectContext(
      projectRoot: projectRoot,
      l10nMap: l10nMap,
      colorMap: colorMap,
      gradientMap: gradientMap,
      appIconPath: appIconPath,
    );
    _contextCache[projectRoot] = ctx;
    return ctx;
  }

  /// Scan all Dart files in the Flutter project directory, filtering out non-UI logic
  static Future<List<File>> findScreenFiles(String projectRoot) async {
    final dir = Directory(projectRoot);
    if (!await dir.exists()) return [];

    // Pre-warm project context
    getProjectContext(projectRoot);

    final libDir = Directory('$projectRoot/lib');
    final targetDir = await libDir.exists() ? libDir : dir;

    final files = <File>[];
    await for (final entity in targetDir.list(recursive: true, followLinks: false)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        final p = entity.path.replaceAll(r'\', '/').toLowerCase();

        // Exclude generated code and tests
        if (p.contains('.g.dart') ||
            p.contains('.freezed.dart') ||
            p.contains('/test/') ||
            p.contains('_test.dart')) {
          continue;
        }

        // Exclude pure non-UI backend/logic directories
        if (p.contains('/services/') ||
            p.contains('/service/') ||
            p.contains('/repositories/') ||
            p.contains('/repository/') ||
            p.contains('/models/') ||
            p.contains('/model/') ||
            p.contains('/entities/') ||
            p.contains('/entity/') ||
            p.contains('/providers/') ||
            p.contains('/provider/') ||
            p.contains('/controllers/') ||
            p.contains('/controller/') ||
            p.contains('/database/') ||
            p.contains('/db/') ||
            p.contains('/audio/') ||
            p.contains('/systems/') ||
            p.contains('/engine/') ||
            p.contains('/components/') ||
            p.contains('/network/') ||
            p.contains('/api/') ||
            p.contains('/utils/') ||
            p.contains('/util/') ||
            p.contains('/helpers/') ||
            p.contains('/helper/') ||
            p.contains('/theme/')) {
          continue;
        }

        // Exclude pure non-UI file names
        final fileName = entity.uri.pathSegments.last.toLowerCase();
        if (fileName.contains('_service.dart') ||
            fileName.contains('_repository.dart') ||
            fileName.contains('_provider.dart') ||
            fileName.contains('_controller.dart') ||
            fileName.contains('_model.dart') ||
            fileName.contains('_state.dart') ||
            fileName.contains('_component.dart') ||
            fileName.contains('_engine.dart') ||
            fileName.contains('enums.dart') ||
            fileName.contains('constants.dart')) {
          continue;
        }

        files.add(entity);
      }
    }
    return files;
  }

  /// Categorize file into Page, Modal, BottomSheet, or Widget
  static FlutterComponentCategory detectCategory(String fileName, String content) {
    final lowerName = fileName.toLowerCase();
    final lowerContent = content.toLowerCase();

    if (lowerName.contains('screen') ||
        lowerName.contains('page') ||
        lowerName.contains('view') ||
        lowerName.contains('main.dart')) {
      if (lowerContent.contains('scaffold(')) {
        return FlutterComponentCategory.page;
      }
    }

    if (lowerName.contains('bottom_sheet') ||
        lowerName.contains('bottomsheet') ||
        lowerName.contains('sheet') ||
        (lowerContent.contains('class') &&
            lowerContent.contains('extends') &&
            (lowerContent.contains('draggablescrollablesheet') ||
                lowerContent.contains('bottomsheet(')))) {
      return FlutterComponentCategory.bottomSheet;
    }

    if (lowerName.contains('modal') ||
        lowerName.contains('dialog') ||
        lowerName.contains('popup') ||
        (lowerContent.contains('class') &&
            lowerContent.contains('extends') &&
            (lowerContent.contains('alertdialog(') ||
                lowerContent.contains('dialog(') ||
                lowerContent.contains('simpledialog(')))) {
      return FlutterComponentCategory.modal;
    }

    if (lowerContent.contains('scaffold(')) {
      return FlutterComponentCategory.page;
    }

    return FlutterComponentCategory.widget;
  }

  /// Extract all human-readable texts (both literal Text('...') and L10n.s(..., 'key')) from a Dart code snippet
  static List<String> _extractResolvedTexts(String code, FlutterProjectContext ctx) {
    final results = <String>[];
    final seen = <String>{};

    // Match L10n.s(lang, 'key'), AppLocalizations...key, and literal Text('...') in order of appearance
    final combinedRegex = RegExp(
      r"""L10n\.s\s*\([^,]+,\s*['"]([a-zA-Z0-9_]+)['"]\s*\)|(?:badgeKey|titleKey|descKey)\s*:\s*['"]([a-zA-Z0-9_]+)['"]|Text\s*\(\s*['"]([^'"\n\r]{1,90})['"]""",
    );

    for (final m in combinedRegex.allMatches(code)) {
      String? resolved;
      if (m.group(1) != null) {
        final key = m.group(1)!;
        resolved = ctx.l10nMap[key] ?? _humanizeKey(key);
      } else if (m.group(2) != null) {
        final key = m.group(2)!;
        resolved = ctx.l10nMap[key] ?? _humanizeKey(key);
      } else if (m.group(3) != null) {
        final raw = m.group(3)!.trim();
        // Filter out pure template variables or formula strings
        if (raw.contains(r'${') || raw.contains(r'$index') || (raw.startsWith(r'$') && !raw.contains(' '))) {
          continue;
        }
        if (raw.length < 2) continue;
        resolved = raw;
      }

      if (resolved != null && resolved.trim().isNotEmpty && !seen.contains(resolved.trim())) {
        seen.add(resolved.trim());
        results.add(resolved.trim());
      }
    }

    return results;
  }

  static String _humanizeKey(String key) {
    return key
        .replaceAll('_', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }

  /// Extract Material icon names from a Dart code snippet
  static List<String> _extractIcons(String code) {
    final icons = <String>[];
    final seen = <String>{};
    final iconRegex = RegExp(r'Icons\.([a-zA-Z0-9_]+)');
    for (final m in iconRegex.allMatches(code)) {
      final name = m.group(1)!;
      if (!seen.contains(name)) {
        seen.add(name);
        icons.add(name);
      }
    }
    return icons;
  }

  /// Detect gradient colors referenced in a Dart code snippet
  static List<String>? _detectGradient(String code, FlutterProjectContext ctx) {
    // 1. Check named gradients from project theme (e.g., primaryGradient, cardTealBlueGradient)
    for (final entry in ctx.gradientMap.entries) {
      if (code.contains(entry.key)) {
        return entry.value;
      }
    }
    // 2. Check inline LinearGradient(colors: [Color(0x...), ...])
    final inlineMatch = RegExp(r'LinearGradient\s*\([\s\S]*?colors:\s*\[([^\]]+)\]').firstMatch(code);
    if (inlineMatch != null) {
      final hexList = RegExp(r'Color\s*\(\s*0x([0-9a-fA-F]{8})\s*\)')
          .allMatches(inlineMatch.group(1)!)
          .map((m) => '#${m.group(1)!.toUpperCase()}')
          .toList();
      if (hexList.length >= 2) return hexList;
    }
    return null;
  }

  /// Detect a primary/accent color referenced in a Dart code snippet
  static Color? _detectAccentColor(String code, FlutterProjectContext ctx) {
    for (final entry in ctx.colorMap.entries) {
      if (entry.key.contains('Bg') ||
          entry.key.contains('Surface') ||
          entry.key.contains('Text') ||
          entry.key.contains('Border') ||
          entry.key.contains('Divider')) {
        continue;
      }
      if (code.contains(entry.key)) {
        return entry.value;
      }
    }
    final hexMatch = RegExp(r'Color\s*\(\s*0x([0-9a-fA-F]{8})\s*\)').firstMatch(code);
    if (hexMatch != null) {
      final val = int.tryParse(hexMatch.group(1)!, radix: 16);
      if (val != null) return Color(val);
    }
    return null;
  }

  /// Split Dart screen file into structured UI sections (_build... methods & helper Preview classes)
  static List<_UiSection> _extractSections(String content, FlutterProjectContext ctx) {
    final sections = <_UiSection>[];

    // Match Widget _buildXxx(...) { ... } and class _StepXxxPreview extends StatelessWidget { ... }
    final sectionHeaderRegex = RegExp(
      r'(?:Widget\s+(_build[A-Za-z0-9_]+)\s*\([^)]*\)\s*\{|class\s+(_[A-Za-z0-9_]+Preview[A-Za-z0-9_]*)\s+extends\s+)',
    );

    final matches = sectionHeaderRegex.allMatches(content).toList();
    for (int i = 0; i < matches.length; i++) {
      final m = matches[i];
      final name = m.group(1) ?? m.group(2) ?? 'Section';
      final lowerName = name.toLowerCase();

      // Skip header (handled separately as top AppBar) and tiny helpers
      if (lowerName.contains('header') || lowerName.contains('appbar')) continue;

      final start = m.start;
      final end = (i + 1 < matches.length) ? matches[i + 1].start : content.length;
      final chunk = content.substring(start, end.clamp(start, start + 4500));

      final texts = _extractResolvedTexts(chunk, ctx);
      final icons = _extractIcons(chunk);
      if (texts.isEmpty && icons.isEmpty) continue;

      final gradient = _detectGradient(chunk, ctx);
      final accent = _detectAccentColor(chunk, ctx);

      final isGrid = lowerName.contains('quickaction') ||
          lowerName.contains('grid') ||
          chunk.contains('GridView');
      final isButton = lowerName.contains('button') ||
          lowerName.contains('cta') ||
          lowerName.contains('herobutton');
      final isBanner = lowerName.contains('banner') || lowerName.contains('badge');

      sections.add(
        _UiSection(
          name: name,
          code: chunk,
          texts: texts,
          icons: icons,
          gradientColors: gradient,
          accentColor: accent,
          isGrid: isGrid,
          isButton: isButton,
          isBanner: isBanner,
        ),
      );
    }

    return sections;
  }

  static bool _looksLikeValue(String s) {
    return RegExp(r'[0-9]|원|주|%|USD|KRW|\$|€|¥|M$|s$').hasMatch(s);
  }

  /// Parse a Flutter Dart file into rich structured mobile UI DeckElements
  /// Returns null if the file does not contain any Widget class
  static ParsedFlutterScreen? parseDartFile(File file) {
    final content = file.readAsStringSync();
    final fileName = file.uri.pathSegments.last;
    String screenName = fileName.replaceAll('.dart', '');

    final classMatch = RegExp(
      r'class\s+([A-Za-z0-9_]+)\s+extends\s+(StatefulWidget|StatelessWidget|ConsumerWidget|ConsumerStatefulWidget|HookWidget)',
    ).firstMatch(content);
    if (classMatch == null &&
        !content.contains('Widget build(BuildContext') &&
        !content.contains('runApp(')) {
      return null;
    }
    if (classMatch != null) {
      screenName = classMatch.group(1)!;
    }

    final projectRoot = findProjectRoot(file);
    final ctx = getProjectContext(projectRoot);
    final category = detectCategory(fileName, content);
    final elements = <DeckElement>[];
    final now = DateTime.now().microsecondsSinceEpoch;

    // Determine screen theme background color from project theme + file cues
    Color screenBg = ctx.darkBg;
    if (content.contains('Colors.black') && !content.contains('darkBg')) {
      screenBg = const Color(0xFF0A0A0F);
    } else if (content.contains('0xFF0D0B1C')) {
      screenBg = const Color(0xFF0D0B1C);
    } else if (content.contains('0xFF140826')) {
      screenBg = const Color(0xFF140826);
    } else if (content.contains('lightBg') && !content.contains('darkBg')) {
      screenBg = ctx.lightBg;
    } else if (content.contains('Colors.white') &&
        !content.contains('darkBg') &&
        !content.contains('Colors.black') &&
        !content.contains('isDark')) {
      screenBg = const Color(0xFFF8FAFC);
    }

    final isDark = screenBg.computeLuminance() < 0.45;
    final surfaceColor = isDark ? ctx.darkSurface : ctx.lightSurface;
    final cardBorderColor = isDark ? ctx.darkBorder : ctx.lightBorder;
    final primaryTextColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final secondaryTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    // Frame geometry
    double frameX = 140.0;
    double frameY = 40.0;
    double frameWidth = 390.0;
    double frameHeight = 844.0;
    double contentWidth = 350.0;
    double curY = 82.0;

    if (category == FlutterComponentCategory.modal) {
      frameWidth = 360.0;
      frameHeight = 520.0;
      frameY = 180.0;
      contentWidth = 320.0;
      curY = frameY + 24.0;
    } else if (category == FlutterComponentCategory.bottomSheet) {
      frameWidth = 390.0;
      frameHeight = 560.0;
      frameY = 324.0;
      contentWidth = 350.0;
      curY = frameY + 34.0;
    } else if (category == FlutterComponentCategory.widget) {
      frameWidth = 380.0;
      frameHeight = 460.0;
      frameY = 120.0;
      contentWidth = 340.0;
      curY = frameY + 24.0;
    }

    // Optional real screenshot lookup: prioritize LiveCapturedScreen (100% real Flutter engine render!)
    final liveCapture = FlutterLiveCaptureService.loadCachedCapture(projectRoot, screenName);
    String? screenshotPath = liveCapture?.imagePath;
    if (screenshotPath == null) {
      final cleanScreenLower =
          fileName.toLowerCase().replaceAll('_screen.dart', '').replaceAll('.dart', '');
      final screenSpecificCandidates = [
        '$projectRoot/screenshot_mobile_$cleanScreenLower.png',
        '$projectRoot/screenshot_$cleanScreenLower.png',
        if (cleanScreenLower.contains('verse')) '$projectRoot/screenshot_mobile_verse.png',
        if (cleanScreenLower.contains('settings')) '$projectRoot/screenshot_mobile_settings.png',
      ];
      for (final c in screenSpecificCandidates) {
        if (File(c).existsSync()) {
          screenshotPath = c;
          break;
        }
      }
    }

    // 1. Mobile Device Frame
    final frameGradient = content.contains('Scaffold') ? null : _detectGradient(content, ctx);
    elements.add(
      DeckElement(
        id: 'frame_${now}_0',
        type: ElementType.shape,
        name: liveCapture != null
            ? '[$screenName] 실제 앱 렌더링 프레임 (100% Live)'
            : '[$screenName] ${category.name.toUpperCase()} 프레임',
        x: frameX,
        y: frameY,
        width: frameWidth,
        height: frameHeight,
        boxStyle: DeckBoxStyle(
          backgroundColor: screenBg,
          borderColor: liveCapture != null
              ? const Color(0xFF10B981)
              : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
          borderWidth: 2.0,
          borderRadius: category == FlutterComponentCategory.bottomSheet
              ? 28.0
              : (category == FlutterComponentCategory.modal ? 22.0 : 28.0),
          padding: 0,
          hasShadow: true,
        ),
        props: {
          'title': '',
          'isFlutterFrame': true,
          'isLiveCaptured': liveCapture != null,
          'category': category.name,
          'sourceFilePath': file.path,
          'originalBgColorHex': screenBg.value.toRadixString(16).padLeft(8, '0').toUpperCase(),
          'originalBorderRadius': category == FlutterComponentCategory.bottomSheet
              ? 28.0
              : (category == FlutterComponentCategory.modal ? 22.0 : 28.0),
          if (screenshotPath != null) 'screenshotPath': screenshotPath,
          if (frameGradient != null) 'gradientColors': frameGradient,
        },
        isComponent: true,
      ),
    );

    // If 100% Live Capture succeeded, mount exact RenderBox interactive editable overlays on top!
    if (liveCapture != null) {
      // Mount live box overlays (real cards & buttons) first (behind texts)
      int boxIdx = 0;
      for (final w in liveCapture.widgets) {
        final wType = (w['type'] ?? 'text').toString();
        if (wType != 'card_box' && wType != 'button_box') continue;
        if (boxIdx >= 16) break;
        final wx = (w['x'] as num?)?.toDouble() ?? 0.0;
        final wy = (w['y'] as num?)?.toDouble() ?? 0.0;
        final ww = ((w['width'] as num?)?.toDouble() ?? 100.0).clamp(32.0, frameWidth - 8);
        final wh = ((w['height'] as num?)?.toDouble() ?? 44.0).clamp(24.0, 420.0);
        final bgVal = (w['bgColor'] as num?)?.toInt() ?? 0xFF1A212E;
        final radius = (w['borderRadius'] as num?)?.toDouble() ?? 14.0;
        final isBtnBox = wType == 'button_box';
        final hex8 = bgVal.toRadixString(16).padLeft(8, '0').toUpperCase();

        elements.add(
          DeckElement(
            id: 'live_${wType}_${now}_$boxIdx',
            type: ElementType.shape,
            name: isBtnBox ? '실제 버튼 컨테이너 (${ww.round()}x${wh.round()})' : '실제 카드 컨테이너 (${ww.round()}x${wh.round()})',
            x: frameX + wx,
            y: frameY + wy,
            width: ww,
            height: wh,
            boxStyle: DeckBoxStyle(
              backgroundColor: Color(bgVal),
              borderWidth: 0,
              borderRadius: radius,
              padding: 12.0,
            ),
            props: {
              'isLiveBoxOverlay': true,
              'isButton': isBtnBox,
              'isCard': !isBtnBox,
              'title': '',
              'sourceFilePath': file.path,
              'projectRoot': projectRoot,
              'originalBgColorHex': hex8,
              'originalBorderRadius': radius,
            },
          ),
        );
        boxIdx++;
      }

      // Mount live text overlays on top
      int txtIdx = 0;
      for (int i = 0; i < liveCapture.widgets.length && txtIdx < 60; i++) {
        final w = liveCapture.widgets[i];
        if ((w['type'] ?? 'text').toString() != 'text') continue;
        final textStr = (w['text'] ?? '').toString();
        if (textStr.isEmpty) continue;
        final wx = (w['x'] as num?)?.toDouble() ?? 0.0;
        final wy = (w['y'] as num?)?.toDouble() ?? 0.0;
        final ww = ((w['width'] as num?)?.toDouble() ?? 80.0).clamp(24.0, frameWidth - 8);
        final wh = ((w['height'] as num?)?.toDouble() ?? 24.0).clamp(18.0, 200.0);
        final fSize = (w['fontSize'] as num?)?.toDouble() ?? 14.0;
        final colorVal = (w['color'] as num?)?.toInt() ?? 0xFFFFFFFF;
        final fwIdx = ((w['fontWeight'] as num?)?.toInt() ?? 4).clamp(0, FontWeight.values.length - 1);

        elements.add(
          DeckElement(
            id: 'live_text_${now}_$txtIdx',
            type: ElementType.text,
            name: '실제 UI 텍스트: $textStr',
            x: frameX + wx,
            y: frameY + wy,
            width: ww + 6,
            height: wh + 4,
            boxStyle: DeckBoxStyle(
              backgroundColor: Colors.transparent,
              borderWidth: 0,
              borderRadius: 4,
              padding: 0,
            ),
            textStyle: DeckTextStyle(
              fontSize: fSize,
              fontWeight: FontWeight.values[fwIdx],
              color: Color(colorVal),
            ),
            props: {
              'isLiveOverlay': true,
              'title': textStr,
              'sourceFilePath': file.path,
              'projectRoot': projectRoot,
              'originalCodeText': textStr,
              'originalFontSize': fSize,
              'originalColorHex': colorVal.toRadixString(16).padLeft(8, '0').toUpperCase(),
              'patchBgColor': FlutterProjectContext.colorToHex(screenBg),
            },
          ),
        );
        txtIdx++;
      }

      // Add Right-side Dark Source Code Inspector
      elements.add(
        DeckElement(
          id: 'source_spec_${now}_${elements.length}',
          type: ElementType.designTokens,
          name: 'Flutter 원본 소스 ($fileName)',
          x: 580,
          y: 40,
          width: 1200,
          height: 844,
          boxStyle: DeckBoxStyle(
            backgroundColor: const Color(0xFF1E1E1E),
            borderColor: const Color(0xFF2C2C2C),
            borderWidth: 1.5,
            borderRadius: 20.0,
            padding: 24.0,
            hasShadow: true,
          ),
          props: {
            'title': '[LIVE 100%] Flutter 소스 동기화: $fileName',
            'sourceFile': file.path,
            'lineCount': content.split('\n').length.toString(),
            'codePreview': content.length > 2500
                ? '${content.substring(0, 2500)}\n\n// ... (이하 생략)'
                : content,
          },
        ),
      );

      return ParsedFlutterScreen(
        filePath: file.path,
        fileName: fileName,
        screenName: screenName,
        category: category,
        elements: elements,
        backgroundColor: const Color(0xFF141414),
      );
    }

    // BottomSheet Drag Handle
    if (category == FlutterComponentCategory.bottomSheet) {
      elements.add(
        DeckElement(
          id: 'sheet_pill_${now}_1',
          type: ElementType.shape,
          name: '바텀시트 핸들',
          x: frameX + (frameWidth - 44) / 2,
          y: frameY + 12,
          width: 44,
          height: 5,
          boxStyle: DeckBoxStyle(
            backgroundColor: const Color(0xFF64748B),
            borderRadius: 3,
            borderWidth: 0,
          ),
          props: {'title': ''},
        ),
      );
    }

    // 2. Status Bar (for Page)
    if (category == FlutterComponentCategory.page) {
      elements.add(
        DeckElement(
          id: 'status_bar_${now}_2',
          type: ElementType.shape,
          name: 'Status Bar (9:41)',
          x: frameX + 20,
          y: frameY + 14,
          width: contentWidth,
          height: 22,
          boxStyle: DeckBoxStyle(backgroundColor: Colors.transparent, borderWidth: 0, padding: 0),
          textStyle: DeckTextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white70 : const Color(0xFF0F172A),
          ),
          props: {
            'isStatusBar': true,
            'title': '9:41',
          },
        ),
      );
      curY = frameY + 46.0;
    }

    // 3. Mobile Header / AppBar
    final hasAppBar = content.contains('AppBar(') ||
        content.contains('_buildHeader') ||
        content.contains('app_icon.png');
    if (hasAppBar || category == FlutterComponentCategory.page) {
      String headerTitle = ctx.l10nMap['app_title'] ?? screenName;
      String headerSub = '';

      // Try to find specific AppBar title
      final appBarL10n = RegExp(r"AppBar\s*\([\s\S]{0,250}?L10n\.s\s*\([^,]+,\s*'([^']+)'")
          .firstMatch(content);
      final appBarLit = RegExp(r"AppBar\s*\([\s\S]{0,250}?Text\s*\(\s*'([^'\n\r]+)'")
          .firstMatch(content);
      if (appBarL10n != null) {
        headerTitle = ctx.l10nMap[appBarL10n.group(1)!] ?? _humanizeKey(appBarL10n.group(1)!);
      } else if (appBarLit != null) {
        headerTitle = appBarLit.group(1)!;
      } else if (fileName.contains('home') && ctx.l10nMap.containsKey('app_title')) {
        headerTitle = ctx.l10nMap['app_title']!;
        headerSub = ctx.l10nMap['app_subtitle'] ?? '';
      } else if (fileName.contains('onboarding')) {
        headerTitle = ctx.l10nMap['app_title'] ?? '온보딩 가이드';
        headerSub = ctx.l10nMap['onboarding_step_badge_1'] ?? 'STEP 01 / 04';
      } else if (fileName.contains('report')) {
        headerTitle = ctx.l10nMap['portfolio_report'] ?? '전략 리포트';
      } else if (fileName.contains('settings')) {
        headerTitle = ctx.l10nMap['settings'] ?? '설정';
      } else if (fileName.contains('help')) {
        headerTitle = ctx.l10nMap['help_title'] ?? '도움말';
      } else if (fileName.contains('simulator')) {
        headerTitle = ctx.l10nMap['sim_title'] ?? '시뮬레이터';
      }

      final headerActions = <String>[];
      if (content.contains('Icons.settings') || content.contains('SettingsScreen')) {
        headerActions.add('settings_rounded');
      }
      if (content.contains('Icons.help') || content.contains('HelpScreen')) {
        headerActions.add('help_outline_rounded');
      }
      if (content.contains('Icons.share')) {
        headerActions.add('share_rounded');
      }
      if (content.contains('Icons.notifications')) {
        headerActions.add('notifications_rounded');
      }

      elements.add(
        DeckElement(
          id: 'header_${now}_${elements.length}',
          type: ElementType.shape,
          name: '헤더 바: $headerTitle',
          x: frameX + 20,
          y: curY,
          width: contentWidth,
          height: 52,
          boxStyle: DeckBoxStyle(
            backgroundColor: Colors.transparent,
            borderWidth: 0,
            borderRadius: 12,
            padding: 0,
          ),
          textStyle: DeckTextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: primaryTextColor,
          ),
          props: {
            'isHeaderBar': true,
            'title': headerTitle,
            'subtitle': headerSub,
            if (ctx.appIconPath != null) 'assetImagePath': ctx.appIconPath,
            'leadingIcon': fileName.contains('home') ? 'home_rounded' : 'arrow_back_ios_rounded',
            'actions': headerActions,
            'sourceFilePath': file.path,
            'originalCodeText': headerTitle,
          },
        ),
      );
      curY += 60.0;
    }

    // Reserve bottom space if BottomNavigationBar or FAB exists
    final hasBottomNav =
        content.contains('BottomNavigationBar(') || content.contains('NavigationBar(');
    final hasFab = content.contains('FloatingActionButton');
    final maxY = frameY + frameHeight - (hasBottomNav ? 82.0 : 28.0);

    // 4. Structured UI Sections (Cards, Banners, Grids, Hero Buttons)
    final sections = _extractSections(content, ctx);

    for (final sec in sections) {
      if (curY >= maxY - 40) break;

      final accent = sec.accentColor ?? ctx.primaryColor;
      final accentHex = FlutterProjectContext.colorToHex(accent);

      // Case A: 2-Column Quick Action Grid
      if (sec.isGrid && sec.texts.length >= 2) {
        final tileCount = sec.texts.length.clamp(2, 4);
        final tileW = (contentWidth - 10) / 2;
        final tileH = 82.0;

        for (int i = 0; i < tileCount; i++) {
          final col = i % 2;
          final row = i ~/ 2;
          final tileY = curY + row * (tileH + 10);
          if (tileY + tileH > maxY) break;

          final tileTitle = sec.texts[i];
          final tileIcon = i < sec.icons.length ? sec.icons[i] : 'widgets_rounded';
          final tileColors = [
            ctx.primaryColor,
            const Color(0xFF7A22FF),
            const Color(0xFF00D2FF),
            const Color(0xFF00E676),
          ];
          final tAccent = tileColors[i % tileColors.length];

          elements.add(
            DeckElement(
              id: 'grid_tile_${now}_${elements.length}',
              type: ElementType.shape,
              name: '퀵 액션: $tileTitle',
              x: frameX + 20 + col * (tileW + 10),
              y: tileY,
              width: tileW,
              height: tileH,
              boxStyle: DeckBoxStyle(
                backgroundColor: surfaceColor,
                borderColor: cardBorderColor,
                borderWidth: 1.0,
                borderRadius: 16.0,
                padding: 12.0,
                hasShadow: true,
              ),
              textStyle: DeckTextStyle(color: primaryTextColor, fontSize: 12.5, fontWeight: FontWeight.w800),
              props: {
                'isCard': true,
                'isCompactTile': true,
                'title': tileTitle,
                'subtitle': '',
                'cardIcon': tileIcon,
                'accentColor': FlutterProjectContext.colorToHex(tAccent),
                'sourceFilePath': file.path,
                'originalCodeText': tileTitle,
              },
            ),
          );
        }
        final rowsUsed = (tileCount + 1) ~/ 2;
        curY += rowsUsed * (tileH + 10) + 4;
        continue;
      }

      // Case B: Hero CTA Button
      if (sec.isButton) {
        final label = sec.texts.isNotEmpty ? sec.texts.first : _humanizeKey(sec.name);
        final btnIcon = sec.icons.isNotEmpty ? sec.icons.first : 'play_arrow_rounded';
        final btnGrad = sec.gradientColors ?? ctx.primaryGradient;
        const btnH = 50.0;
        if (curY + btnH > maxY) break;

        elements.add(
          DeckElement(
            id: 'hero_btn_${now}_${elements.length}',
            type: ElementType.shape,
            name: '히어로 버튼: $label',
            x: frameX + 20,
            y: curY,
            width: contentWidth,
            height: btnH,
            boxStyle: DeckBoxStyle(
              backgroundColor: accent,
              borderRadius: 16.0,
              borderWidth: 0,
              padding: 14.0,
              hasShadow: true,
            ),
            textStyle: DeckTextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800),
            props: {
              'isButton': true,
              'title': label,
              'btnIcon': btnIcon,
              if (btnGrad != null) 'gradientColors': btnGrad,
              'sourceFilePath': file.path,
              'originalCodeText': label,
            },
          ),
        );
        curY += btnH + 12;
        continue;
      }

      // Case C: Card / Banner / Preview Widget with Key-Value Rows
      final cardRows = <Map<String, String>>[];
      String cardTitle = '';
      String cardSubtitle = '';
      String highlightLabel = '';
      String highlightValue = '';

      // Group label + value pairs when numbers/units appear alternately
      int idx = 0;
      while (idx < sec.texts.length) {
        final cur = sec.texts[idx];
        final next = (idx + 1 < sec.texts.length) ? sec.texts[idx + 1] : null;
        if (next != null && !_looksLikeValue(cur) && _looksLikeValue(next)) {
          if (cur.contains('탈출') || cur.contains('목표') || cur.contains('수익')) {
            highlightLabel = cur;
            highlightValue = next;
          } else {
            cardRows.add({
              'label': cur,
              'value': next,
              'valueColor': FlutterProjectContext.colorToHex(
                sec.gradientColors != null ? Colors.white : primaryTextColor,
              ),
            });
          }
          idx += 2;
        } else {
          if (cardTitle.isEmpty) {
            cardTitle = cur;
          } else if (cardSubtitle.isEmpty) {
            cardSubtitle = cur;
          }
          idx += 1;
        }
      }

      if (cardTitle.isEmpty && cardRows.isNotEmpty) {
        cardTitle = sec.name.replaceAll(RegExp(r'^(_build|_)'), '').replaceAll('Preview', ' 미리보기');
      }

      final isGradCard = sec.gradientColors != null;
      double cardH = sec.isBanner ? 62.0 : 84.0;
      if (cardSubtitle.isNotEmpty) cardH += 22.0;
      if (cardRows.isNotEmpty) cardH += (cardRows.length.clamp(1, 4) * 24.0) + 18.0;
      if (highlightLabel.isNotEmpty) cardH += 42.0;
      cardH = cardH.clamp(60.0, 220.0);

      if (curY + cardH > maxY) break;

      elements.add(
        DeckElement(
          id: 'card_${now}_${elements.length}',
          type: ElementType.shape,
          name: '카드: ${cardTitle.isNotEmpty ? cardTitle : sec.name}',
          x: frameX + 20,
          y: curY,
          width: contentWidth,
          height: cardH,
          boxStyle: DeckBoxStyle(
            backgroundColor: surfaceColor,
            borderColor: isGradCard ? Colors.transparent : cardBorderColor,
            borderWidth: isGradCard ? 0 : 1.0,
            borderRadius: 20.0,
            padding: 14.0,
            hasShadow: true,
          ),
          textStyle: DeckTextStyle(
            color: isGradCard ? Colors.white : primaryTextColor,
            fontSize: sec.isBanner ? 12.5 : 14,
            fontWeight: FontWeight.w800,
          ),
          props: {
            'isCard': true,
            'title': cardTitle,
            'subtitle': cardSubtitle,
            if (sec.icons.isNotEmpty) 'cardIcon': sec.icons.first,
            'accentColor': accentHex,
            if (sec.gradientColors != null) 'gradientColors': sec.gradientColors,
            if (cardRows.isNotEmpty) 'rows': cardRows,
            if (highlightLabel.isNotEmpty) 'highlightLabel': highlightLabel,
            if (highlightValue.isNotEmpty) 'highlightValue': highlightValue,
            'sourceFilePath': file.path,
            'originalCodeText': cardTitle,
          },
        ),
      );
      curY += cardH + 12;
    }

    // 5. Fallback: If the screen had no _build sections (e.g., all UI directly inside build())
    if (sections.isEmpty) {
      final allTexts = _extractResolvedTexts(content, ctx);
      final allIcons = _extractIcons(content);
      final inlineGrad = _detectGradient(content, ctx) ?? ctx.primaryGradient;

      // Group top texts into a main Hero/Summary Card
      if (allTexts.isNotEmpty) {
        final rows = <Map<String, String>>[];
        String heroTitle = allTexts.first;
        String heroSub = allTexts.length > 1 ? allTexts[1] : '';

        for (int i = 2; i < allTexts.length && rows.length < 4; i++) {
          final t = allTexts[i];
          if (t.contains('RETRY') ||
              t.contains('LOBBY') ||
              t.contains('CONTINUE') ||
              t.contains('START') ||
              t.contains('Share') ||
              t.contains('공유')) {
            continue;
          }
          rows.add({
            'label': '항목 ${rows.length + 1}',
            'value': t,
            'valueColor': FlutterProjectContext.colorToHex(primaryTextColor),
          });
        }

        final heroH = (110.0 + (rows.length * 24.0)).clamp(110.0, 240.0);
        if (curY + heroH <= maxY) {
          elements.add(
            DeckElement(
              id: 'main_card_${now}_${elements.length}',
              type: ElementType.shape,
              name: '메인 카드: $heroTitle',
              x: frameX + 20,
              y: curY,
              width: contentWidth,
              height: heroH,
              boxStyle: DeckBoxStyle(
                backgroundColor: surfaceColor,
                borderColor: cardBorderColor,
                borderWidth: 1.0,
                borderRadius: 20.0,
                padding: 16.0,
                hasShadow: true,
              ),
              textStyle: DeckTextStyle(
                color: inlineGrad != null ? Colors.white : primaryTextColor,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
              props: {
                'isCard': true,
                'badge': screenName.toUpperCase(),
                'title': heroTitle,
                'subtitle': heroSub,
                if (allIcons.isNotEmpty) 'cardIcon': allIcons.first,
                'accentColor': FlutterProjectContext.colorToHex(ctx.primaryColor),
                if (inlineGrad != null) 'gradientColors': inlineGrad,
                if (rows.isNotEmpty) 'rows': rows,
                'sourceFilePath': file.path,
                'originalCodeText': heroTitle,
              },
            ),
          );
          curY += heroH + 14;
        }

        // Extract CTA buttons from ElevatedButton / FilledButton / OutlinedButton / action texts
        final btnCandidates = <String>[];
        final btnRegex = RegExp(
          r"(?:ElevatedButton|FilledButton|OutlinedButton|TextButton)(?:\.icon)?\s*\([\s\S]{0,300}?(?:Text\(\s*'([^'\n\r]+)'|L10n\.s\s*\([^,]+,\s*'([^']+)'\))",
        );
        for (final bm in btnRegex.allMatches(content)) {
          final label = bm.group(1) ?? (bm.group(2) != null ? (ctx.l10nMap[bm.group(2)!] ?? bm.group(2)!) : null);
          if (label != null && label.trim().isNotEmpty && !btnCandidates.contains(label.trim())) {
            btnCandidates.add(label.trim());
          }
        }
        // Also catch retro arcade action labels
        for (final t in allTexts) {
          if ((t.contains('CONTINUE') ||
                  t.contains('RETRY') ||
                  t.contains('LOBBY') ||
                  t.contains('START') ||
                  t.contains('Share')) &&
              !btnCandidates.contains(t)) {
            btnCandidates.add(t);
          }
        }

        for (int b = 0; b < btnCandidates.length && b < 3; b++) {
          if (curY + 48 > maxY) break;
          final label = btnCandidates[b];
          final isPrimaryBtn = b == 0;
          elements.add(
            DeckElement(
              id: 'btn_${now}_${elements.length}',
              type: ElementType.shape,
              name: '버튼: $label',
              x: frameX + 20,
              y: curY,
              width: contentWidth,
              height: 46,
              boxStyle: DeckBoxStyle(
                backgroundColor: isPrimaryBtn ? ctx.primaryColor : surfaceColor,
                borderColor: isPrimaryBtn ? Colors.transparent : cardBorderColor,
                borderWidth: isPrimaryBtn ? 0 : 1.2,
                borderRadius: 14.0,
                padding: 12.0,
                hasShadow: isPrimaryBtn,
              ),
              textStyle: DeckTextStyle(
                color: isPrimaryBtn ? Colors.white : primaryTextColor,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
              props: {
                'isButton': true,
                'title': label,
                if (allIcons.length > b) 'btnIcon': allIcons[b],
                if (isPrimaryBtn && ctx.primaryGradient != null)
                  'gradientColors': ctx.primaryGradient,
                'sourceFilePath': file.path,
                'originalCodeText': label,
              },
            ),
          );
          curY += 54;
        }
      }
    }

    // 6. Floating Action Button (FAB)
    if (hasFab && category == FlutterComponentCategory.page) {
      String fabLabel = 'Action';
      final fabL10n = RegExp(r"FloatingActionButton[\s\S]{0,300}?L10n\.s\s*\([^,]+,\s*'([^']+)'")
          .firstMatch(content);
      final fabLit = RegExp(r"FloatingActionButton[\s\S]{0,300}?Text\s*\(\s*'([^'\n\r]+)'")
          .firstMatch(content);
      final fabIconMatch =
          RegExp(r'FloatingActionButton[\s\S]{0,250}?Icons\.([a-zA-Z0-9_]+)').firstMatch(content);

      if (fabL10n != null) {
        fabLabel = ctx.l10nMap[fabL10n.group(1)!] ?? _humanizeKey(fabL10n.group(1)!);
      } else if (fabLit != null) {
        fabLabel = fabLit.group(1)!;
      }

      final fabW = fabLabel.length > 2 ? 124.0 : 54.0;
      elements.add(
        DeckElement(
          id: 'fab_${now}_${elements.length}',
          type: ElementType.shape,
          name: '플로팅 버튼 (FAB): $fabLabel',
          x: frameX + frameWidth - fabW - 18,
          y: frameY + frameHeight - (hasBottomNav ? 126 : 74),
          width: fabW,
          height: 46,
          boxStyle: DeckBoxStyle(
            backgroundColor: ctx.primaryColor,
            borderRadius: 24.0,
            borderWidth: 0,
            padding: 12.0,
            hasShadow: true,
          ),
          textStyle: DeckTextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800),
          props: {
            'isButton': true,
            'title': fabLabel,
            'btnIcon': fabIconMatch?.group(1) ?? 'add_rounded',
            'sourceFilePath': file.path,
            'originalCodeText': fabLabel,
          },
        ),
      );
    }

    // 7. Bottom Navigation Bar
    if (hasBottomNav && category == FlutterComponentCategory.page) {
      final tabIcons = _extractIcons(content).take(4).toList();
      final tabs = <Map<String, String>>[
        {'icon': tabIcons.isNotEmpty ? tabIcons[0] : 'home_rounded', 'label': '홈'},
        {'icon': tabIcons.length > 1 ? tabIcons[1] : 'analytics_rounded', 'label': '분석'},
        {'icon': tabIcons.length > 2 ? tabIcons[2] : 'history_rounded', 'label': '기록'},
        {'icon': tabIcons.length > 3 ? tabIcons[3] : 'settings_rounded', 'label': '설정'},
      ];

      elements.add(
        DeckElement(
          id: 'bottom_nav_${now}_${elements.length}',
          type: ElementType.shape,
          name: '하단 네비게이션 바',
          x: frameX + 2,
          y: frameY + frameHeight - 62,
          width: frameWidth - 4,
          height: 60,
          boxStyle: DeckBoxStyle(
            backgroundColor: surfaceColor,
            borderColor: cardBorderColor,
            borderWidth: 1.0,
            borderRadius: 38.0,
          ),
          textStyle: DeckTextStyle(color: secondaryTextColor, fontSize: 10),
          props: {
            'isBottomBar': true,
            'tabs': tabs,
            'accentColor': FlutterProjectContext.colorToHex(ctx.primaryColor),
          },
        ),
      );
    }

    // 8. Right-side Dark Source Code Inspector
    elements.add(
      DeckElement(
        id: 'source_spec_${now}_${elements.length}',
        type: ElementType.designTokens,
        name: 'Flutter 원본 소스 ($fileName)',
        x: 580,
        y: 40,
        width: 1200,
        height: 844,
        boxStyle: DeckBoxStyle(
          backgroundColor: const Color(0xFF1E1E1E),
          borderColor: const Color(0xFF2C2C2C),
          borderWidth: 1.5,
          borderRadius: 20.0,
          padding: 24.0,
          hasShadow: true,
        ),
        props: {
          'title': '[${category.name.toUpperCase()}] Flutter 소스 동기화: $fileName',
          'sourceFile': file.path,
          'lineCount': content.split('\n').length.toString(),
          'codePreview': content.length > 2500
              ? '${content.substring(0, 2500)}\n\n// ... (이하 생략)'
              : content,
        },
      ),
    );

    return ParsedFlutterScreen(
      filePath: file.path,
      fileName: fileName,
      screenName: screenName,
      category: category,
      elements: elements,
      backgroundColor: const Color(0xFF141414),
    );
  }

  /// Two-way Sync: Write canvas modifications (Text, L10n, Colors, FontSize, BorderRadius)
  /// back into actual Flutter source files, automatically creating a local Version History snapshot first!
  static int saveChangesToFlutterProject(PortfolioProject project) {
    int modifiedFilesCount = 0;
    final textModsByFile = <String, Map<String, String>>{};
    final colorModsByFile = <String, Map<String, String>>{}; // oldHex8 -> newHex8
    final fontSizeModsByFile = <String, List<Map<String, dynamic>>>{};
    final radiusModsByFile = <String, Map<double, double>>{};
    final projectRoots = <String>{};
    final changeSummaries = <String>[];

    for (final slide in project.slides) {
      for (final elem in slide.elements) {
        final filePath = elem.props['sourceFilePath'] as String?;
        if (filePath == null || !File(filePath).existsSync()) continue;
        projectRoots.add(findProjectRoot(File(filePath)));

        // 1. Text modifications
        final originalText = elem.props['originalCodeText'] as String?;
        final currentText = (elem.props['title'] ?? elem.props['meta'] ?? elem.name).toString().trim();
        if (originalText != null &&
            originalText.isNotEmpty &&
            currentText.isNotEmpty &&
            originalText != currentText) {
          final cleanCurrent = currentText.replaceFirst(RegExp(r'^[▶\s]+'), '');
          textModsByFile.putIfAbsent(filePath, () => {})[originalText] = cleanCurrent;
          changeSummaries.add('텍스트 "$originalText" → "$cleanCurrent"');
        }

        // 2. FontSize modifications
        final origFontSize = (elem.props['originalFontSize'] as num?)?.toDouble();
        if (origFontSize != null && (elem.textStyle.fontSize - origFontSize).abs() >= 0.5) {
          fontSizeModsByFile.putIfAbsent(filePath, () => []).add({
            'anchor': originalText ?? currentText,
            'from': origFontSize,
            'to': elem.textStyle.fontSize,
          });
          changeSummaries.add('폰트크기 ${origFontSize.toStringAsFixed(0)} → ${elem.textStyle.fontSize.toStringAsFixed(0)}');
        }

        // 3. Text color modifications
        final origColorHex = elem.props['originalColorHex'] as String?;
        final curColorHex = elem.textStyle.color.value.toRadixString(16).padLeft(8, '0').toUpperCase();
        if (origColorHex != null && origColorHex != curColorHex) {
          colorModsByFile.putIfAbsent(filePath, () => {})[origColorHex] = curColorHex;
          changeSummaries.add('텍스트색 #$origColorHex → #$curColorHex');
        }

        // 4. Frame / Card Background Color modifications
        final origBgHex = elem.props['originalBgColorHex'] as String?;
        final curBgHex = elem.boxStyle.backgroundColor.value.toRadixString(16).padLeft(8, '0').toUpperCase();
        if (origBgHex != null && origBgHex != curBgHex) {
          colorModsByFile.putIfAbsent(filePath, () => {})[origBgHex] = curBgHex;
          changeSummaries.add('배경색 #$origBgHex → #$curBgHex');
        }

        // 5. BorderRadius modifications
        final origRadius = (elem.props['originalBorderRadius'] as num?)?.toDouble();
        if (origRadius != null && (elem.boxStyle.borderRadius - origRadius).abs() >= 0.5) {
          radiusModsByFile.putIfAbsent(filePath, () => {})[origRadius] = elem.boxStyle.borderRadius;
          changeSummaries.add('모서리 ${origRadius.toStringAsFixed(0)} → ${elem.boxStyle.borderRadius.toStringAsFixed(0)}');
        }
      }
    }

    if (changeSummaries.isEmpty) return 0;

    // Collect all candidate files to back up BEFORE writing any change (auto local Version History!)
    final candidateFiles = <String>{
      ...textModsByFile.keys,
      ...colorModsByFile.keys,
      ...fontSizeModsByFile.keys,
      ...radiusModsByFile.keys,
    };

    for (final root in projectRoots) {
      final libDir = Directory('$root/lib');
      if (!libDir.existsSync()) continue;
      for (final entity in libDir.listSync(recursive: true, followLinks: false)) {
        if (entity is File) {
          final lp = entity.path.replaceAll(r'\', '/').toLowerCase();
          if (lp.contains('l10n') ||
              lp.contains('localization') ||
              lp.endsWith('.arb') ||
              lp.contains('app_colors') ||
              lp.contains('colors.dart')) {
            candidateFiles.add(entity.path);
          }
        }
      }
    }

    // Create automatic pre-save local snapshot in `.deck_studio_history/`
    final primaryRoot = projectRoots.isNotEmpty ? projectRoots.first : null;
    VersionHistoryService.createSnapshot(
      project: project,
      projectRoot: primaryRoot,
      label: '저장 전 자동 백업',
      summary: changeSummaries.take(4).join(', '),
      filesToBackup: candidateFiles.toList(),
    );

    // Apply modifications to each target Dart file
    final globalL10nMods = <String, String>{};
    final globalThemeColorMods = <String, String>{};

    final allTargetFiles = <String>{
      ...textModsByFile.keys,
      ...colorModsByFile.keys,
      ...fontSizeModsByFile.keys,
      ...radiusModsByFile.keys,
    };

    for (final filePath in allTargetFiles) {
      final file = File(filePath);
      if (!file.existsSync()) continue;

      String code = file.readAsStringSync();
      bool fileChanged = false;

      // Apply text replacements
      for (final mod in (textModsByFile[filePath] ?? {}).entries) {
        final s1 = "'${mod.key}'";
        final s2 = '"${mod.key}"';
        if (code.contains(s1)) {
          code = code.replaceAll(s1, "'${mod.value}'");
          fileChanged = true;
        } else if (code.contains(s2)) {
          code = code.replaceAll(s2, '"${mod.value}"');
          fileChanged = true;
        } else {
          globalL10nMods[mod.key] = mod.value;
        }
      }

      // Apply fontSize replacements near anchor text
      for (final fs in (fontSizeModsByFile[filePath] ?? [])) {
        final fromStr = (fs['from'] as double).toStringAsFixed(0);
        final toStr = (fs['to'] as double).toStringAsFixed(1);
        final fsRegex = RegExp('fontSize\\s*:\\s*$fromStr(?:\\.0)?\\b');
        if (fsRegex.hasMatch(code)) {
          code = code.replaceFirst(fsRegex, 'fontSize: $toStr');
          fileChanged = true;
        }
      }

      // Apply color replacements
      for (final cm in (colorModsByFile[filePath] ?? {}).entries) {
        final hexPattern = RegExp('0x${cm.key}', caseSensitive: false);
        if (hexPattern.hasMatch(code)) {
          code = code.replaceAll(hexPattern, '0x${cm.value}');
          fileChanged = true;
        } else {
          globalThemeColorMods[cm.key] = cm.value;
        }
      }

      // Apply borderRadius replacements
      for (final rm in (radiusModsByFile[filePath] ?? {}).entries) {
        final fromStr = rm.key.toStringAsFixed(0);
        final toStr = rm.value.toStringAsFixed(1);
        final brRegex = RegExp('BorderRadius\\.circular\\(\\s*$fromStr(?:\\.0)?\\s*\\)');
        if (brRegex.hasMatch(code)) {
          code = code.replaceFirst(brRegex, 'BorderRadius.circular($toStr)');
          fileChanged = true;
        }
      }

      if (fileChanged) {
        file.writeAsStringSync(code);
        modifiedFilesCount++;
      }
    }

    // Apply unmatched text changes to l10n.dart / *.arb & unmatched colors to app_colors.dart / theme/*.dart
    if (globalL10nMods.isNotEmpty || globalThemeColorMods.isNotEmpty) {
      for (final root in projectRoots) {
        final libDir = Directory('$root/lib');
        if (!libDir.existsSync()) continue;
        for (final entity in libDir.listSync(recursive: true, followLinks: false)) {
          if (entity is! File) continue;
          final lp = entity.path.replaceAll(r'\', '/').toLowerCase();
          final isL10n = lp.contains('l10n') || lp.contains('localization') || lp.endsWith('.arb') || lp.contains('strings');
          final isTheme = lp.contains('color') || lp.contains('theme');
          if (!isL10n && !isTheme) continue;

          try {
            String code = entity.readAsStringSync();
            bool changed = false;

            if (isL10n && globalL10nMods.isNotEmpty) {
              for (final mod in globalL10nMods.entries) {
                final s1 = "'${mod.key}'";
                final s2 = '"${mod.key}"';
                if (code.contains(s1)) {
                  code = code.replaceAll(s1, "'${mod.value}'");
                  changed = true;
                } else if (code.contains(s2)) {
                  code = code.replaceAll(s2, '"${mod.value}"');
                  changed = true;
                }
              }
            }

            if (isTheme && globalThemeColorMods.isNotEmpty) {
              for (final cm in globalThemeColorMods.entries) {
                final hexPattern = RegExp('0x${cm.key}', caseSensitive: false);
                if (hexPattern.hasMatch(code)) {
                  code = code.replaceAll(hexPattern, '0x${cm.value}');
                  changed = true;
                }
              }
            }

            if (changed) {
              entity.writeAsStringSync(code);
              modifiedFilesCount++;
            }
          } catch (_) {}
        }
      }
    }

    return modifiedFilesCount;
  }
}
