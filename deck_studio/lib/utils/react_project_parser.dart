import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/deck_model.dart';

/// Parses React / Vite / Next.js projects (.tsx, .jsx, .js) into editable DeckStudio slides
/// and supports two-way code synchronization (Ctrl+S writes edited text back into original JSX/TSX).
class ReactProjectParser {
  static bool isReactProject(String? dirPath) {
    if (dirPath == null || !Directory(dirPath).existsSync()) return false;
    final pkgFile = File('$dirPath/package.json');
    if (!pkgFile.existsSync()) return false;
    try {
      final raw = pkgFile.readAsStringSync();
      return raw.contains('"react"') || raw.contains('"next"') || raw.contains('"react-dom"');
    } catch (_) {
      return false;
    }
  }

  static String readProjectName(String projectRoot) {
    final pkgFile = File('$projectRoot/package.json');
    if (pkgFile.existsSync()) {
      try {
        final j = jsonDecode(pkgFile.readAsStringSync()) as Map<String, dynamic>;
        final name = j['name'] as String?;
        if (name != null && name.trim().isNotEmpty) return name.trim();
      } catch (_) {}
    }
    return projectRoot.replaceAll(r'\', '/').split('/').where((s) => s.isNotEmpty).last;
  }

  /// Discover React screen/page component files in src/ or app/
  static List<File> discoverReactScreenFiles(String projectRoot) {
    final candidates = <File>[];
    final searchDirs = [
      Directory('$projectRoot/src'),
      Directory('$projectRoot/app'),
      Directory('$projectRoot/pages'),
    ];

    for (final dir in searchDirs) {
      if (!dir.existsSync()) continue;
      for (final entity in dir.listSync(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        final lp = entity.path.replaceAll(r'\', '/').toLowerCase();
        if (lp.contains('/node_modules/') || lp.contains('/dist/') || lp.contains('/.next/')) continue;
        if (lp.endsWith('.test.tsx') || lp.endsWith('.spec.tsx') || lp.endsWith('.d.ts')) continue;
        if (lp.endsWith('.tsx') || lp.endsWith('.jsx')) {
          candidates.add(entity);
        } else if (lp.endsWith('.js') && (lp.contains('/pages/') || lp.contains('/screens/') || lp.endsWith('/app.js'))) {
          candidates.add(entity);
        }
      }
    }

    // Prioritize App, pages, screens, views first
    int rank(File f) {
      final lp = f.path.replaceAll(r'\', '/').toLowerCase();
      if (lp.endsWith('/app.tsx') || lp.endsWith('/app.jsx') || lp.endsWith('/page.tsx')) return 0;
      if (lp.contains('/pages/') || lp.contains('/screens/') || lp.contains('/views/')) return 1;
      if (lp.contains('/components/')) return 2;
      return 3;
    }

    candidates.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : a.path.compareTo(b.path);
    });
    return candidates.take(15).toList();
  }

  /// Parse an entire React project into a DeckStudio PortfolioProject
  static PortfolioProject parseProject(String projectRoot) {
    final name = readProjectName(projectRoot);
    final files = discoverReactScreenFiles(projectRoot);
    final slides = <DeckSlide>[];

    for (int i = 0; i < files.length; i++) {
      slides.add(parseReactFileToSlide(files[i], index: i));
    }

    if (slides.isEmpty) {
      slides.add(DeckSlide(
        id: 'react_empty',
        title: '$name — Main View',
        pageNumber: 1,
        backgroundColor: const Color(0xFF0F172A),
        elements: [
          DeckElement(
            id: 'react_info',
            type: ElementType.text,
            name: 'React 프로젝트 안내',
            x: 160,
            y: 160,
            width: 820,
            height: 120,
            textStyle: DeckTextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
            props: {'title': '$name (React 프로젝트)', 'subtitle': 'src/ 또는 app/ 폴더에 .tsx / .jsx 화면 파일을 추가하면 자동으로 불러옵니다.'},
          ),
        ],
      ));
    }

    return PortfolioProject(
      title: '$name (React)',
      author: 'React Project',
      slides: slides,
    );
  }

  /// Parse a single React .tsx/.jsx file into an editable DeckSlide with Figma-style cards, buttons & text
  static DeckSlide parseReactFileToSlide(File file, {int index = 0}) {
    final content = file.readAsStringSync();
    final fileName = file.path.replaceAll(r'\', '/').split('/').last;
    final cleanTitle = fileName.replaceAll(RegExp(r'\.(tsx|jsx|js)$', caseSensitive: false), '');
    final isDark = content.contains('bg-slate-900') ||
        content.contains('bg-gray-900') ||
        content.contains('bg-zinc-900') ||
        content.contains('bg-black') ||
        content.contains('#0F172A') ||
        content.contains('#1E1E1E');

    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    final elements = <DeckElement>[];
    int elemIdx = 0;

    // 1. Desktop Web / App Frame Container
    const frameX = 180.0;
    const frameY = 70.0;
    const frameW = 1560.0;
    const frameH = 940.0;

    elements.add(DeckElement(
      id: 'react_frame_${index}_${elemIdx++}',
      type: ElementType.shape,
      name: 'React Frame ($fileName)',
      x: frameX,
      y: frameY,
      width: frameW,
      height: frameH,
      boxStyle: DeckBoxStyle(
        backgroundColor: bgColor,
        borderColor: borderColor,
        borderWidth: 1.5,
        borderRadius: 16,
      ),
      props: {
        'title': '',
        'sourceFilePath': file.path,
        'framework': 'react',
      },
    ));

    // 2. Extract headings, paragraphs, buttons, links, inputs from JSX
    final tagRegex = RegExp(
      r'<(h1|h2|h3|p|span|button|a|label)([^>]*)>([^<{]+)</\1>',
      multiLine: true,
    );

    double curY = frameY + 64.0;
    double btnX = frameX + 72.0;
    int btnCount = 0;

    for (final m in tagRegex.allMatches(content)) {
      final tag = m.group(1)!.toLowerCase();
      final attrs = m.group(2) ?? '';
      final rawText = m.group(3)!.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (rawText.isEmpty || rawText.length > 160) continue;

      final parsedColor = _extractTailwindOrHexColor(attrs);

      if (tag == 'button' || tag == 'a') {
        final btnBg = parsedColor ?? (tag == 'button' ? const Color(0xFF0C8CE9) : cardColor);
        final btnTextColor = tag == 'button' ? Colors.white : textColor;
        elements.add(DeckElement(
          id: 'react_btn_${index}_${elemIdx++}',
          type: ElementType.shape,
          name: 'Button: $rawText',
          x: btnX,
          y: curY + 12,
          width: (rawText.length * 14.0 + 64.0).clamp(150.0, 340.0),
          height: 52,
          textStyle: DeckTextStyle(color: btnTextColor, fontSize: 16, fontWeight: FontWeight.w700),
          boxStyle: DeckBoxStyle(
            backgroundColor: btnBg,
            borderColor: tag == 'button' ? btnBg : borderColor,
            borderWidth: 1,
            borderRadius: 10,
          ),
          props: {
            'title': rawText,
            'originalText': rawText,
            'sourceFilePath': file.path,
            'framework': 'react',
            'reactTag': tag,
          },
        ));
        btnX += 240.0;
        btnCount++;
        if (btnCount % 4 == 0) {
          btnX = frameX + 72.0;
          curY += 76.0;
        }
      } else {
        final fontSize = switch (tag) {
          'h1' => 40.0,
          'h2' => 28.0,
          'h3' => 22.0,
          'p' => 17.0,
          _ => 15.0,
        };
        final fontWeight = (tag == 'h1' || tag == 'h2' || tag == 'h3') ? FontWeight.w800 : FontWeight.w500;
        elements.add(DeckElement(
          id: 'react_txt_${index}_${elemIdx++}',
          type: ElementType.text,
          name: '${tag.toUpperCase()}: $rawText',
          x: frameX + 72.0,
          y: curY,
          width: 1180,
          height: fontSize + 28,
          textStyle: DeckTextStyle(
            color: parsedColor ?? textColor,
            fontSize: fontSize,
            fontWeight: fontWeight,
          ),
          props: {
            'title': rawText,
            'originalText': rawText,
            'sourceFilePath': file.path,
            'framework': 'react',
            'reactTag': tag,
          },
        ));
        curY += fontSize + 44.0;
        btnX = frameX + 72.0;
      }

      if (curY > frameY + frameH - 120) break;
    }

    // 3. Extract <input placeholder="..."> fields as editable UI boxes
    final inputRegex = RegExp(r'<input[^>]*placeholder\s*=\s*["\x27]([^"\x27]+)["\x27]');
    for (final m in inputRegex.allMatches(content)) {
      final ph = m.group(1)!.trim();
      if (ph.isEmpty || curY > frameY + frameH - 80) continue;
      elements.add(DeckElement(
        id: 'react_inp_${index}_${elemIdx++}',
        type: ElementType.shape,
        name: 'Input: $ph',
        x: frameX + 72.0,
        y: curY,
        width: 440,
        height: 48,
        textStyle: DeckTextStyle(color: const Color(0xFF94A3B8), fontSize: 15),
        boxStyle: DeckBoxStyle(
          backgroundColor: cardColor,
          borderColor: borderColor,
          borderWidth: 1,
          borderRadius: 8,
        ),
        props: {
          'title': ph,
          'originalText': ph,
          'sourceFilePath': file.path,
          'framework': 'react',
          'reactTag': 'input',
        },
      ));
      curY += 66.0;
    }

    return DeckSlide(
      id: 'react_slide_${index}_$cleanTitle',
      title: '$cleanTitle ($fileName)',
      pageNumber: index + 1,
      backgroundColor: const Color(0xFF1E1E1E),
      elements: elements,
    );
  }

  static Color? _extractTailwindOrHexColor(String attrs) {
    final hexMatch = RegExp(r'#([0-9a-fA-F]{6})').firstMatch(attrs);
    if (hexMatch != null) {
      return Color(int.parse('FF${hexMatch.group(1)!}', radix: 16));
    }
    if (attrs.contains('bg-blue-600') || attrs.contains('bg-blue-500')) return const Color(0xFF2563EB);
    if (attrs.contains('bg-indigo-600') || attrs.contains('bg-indigo-500')) return const Color(0xFF4F46E5);
    if (attrs.contains('bg-emerald-600') || attrs.contains('bg-green-600')) return const Color(0xFF059669);
    if (attrs.contains('bg-purple-600') || attrs.contains('bg-violet-600')) return const Color(0xFF7C3AED);
    if (attrs.contains('bg-rose-600') || attrs.contains('bg-red-600')) return const Color(0xFFE11D48);
    if (attrs.contains('bg-amber-500') || attrs.contains('bg-yellow-500')) return const Color(0xFFF59E0B);
    return null;
  }

  /// Two-way sync: write edited UI text back to original React .tsx / .jsx / .js source files
  static int saveChangesToReactFiles(PortfolioProject project) {
    int updatedCount = 0;
    final fileCache = <String, String>{};
    final dirtyFiles = <String>{};

    void inspectElement(DeckElement elem) {
      final path = elem.props['sourceFilePath'] as String?;
      final orig = elem.props['originalText'] as String?;
      final current = (elem.props['title'] ?? elem.props['text'] ?? '').toString();

      if (path != null &&
          orig != null &&
          orig.isNotEmpty &&
          current.isNotEmpty &&
          orig != current &&
          (path.endsWith('.tsx') || path.endsWith('.jsx') || path.endsWith('.js'))) {
        final f = File(path);
        if (f.existsSync()) {
          fileCache[path] ??= f.readAsStringSync();
          if (fileCache[path]!.contains(orig)) {
            fileCache[path] = fileCache[path]!.replaceFirst(orig, current);
            elem.props['originalText'] = current;
            dirtyFiles.add(path);
            updatedCount++;
          }
        }
      }
      for (final c in elem.children) {
        inspectElement(c);
      }
    }

    for (final slide in project.slides) {
      for (final elem in slide.elements) {
        inspectElement(elem);
      }
    }

    for (final path in dirtyFiles) {
      File(path).writeAsStringSync(fileCache[path]!);
    }
    return updatedCount;
  }
}
