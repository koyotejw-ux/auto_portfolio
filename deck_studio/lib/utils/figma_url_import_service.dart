import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/deck_model.dart';

class FigmaUrlParts {
  final String fileKey;
  final String? nodeId;

  FigmaUrlParts({required this.fileKey, this.nodeId});
}

/// Official Figma REST API URL Importer + Local File Importer (.json / .svg / .fig) + Figma SVG/JSON Exporter.
/// Parses Figma design/file URLs or local files and converts Pages/Frames/Components/AutoLayout/
/// Constraints/Text/Shapes/Vectors/Gradients/Images into editable DeckStudio slides.
class FigmaUrlImportService {
  static String get _tokenConfigPath {
    final home = Platform.environment['USERPROFILE'] ?? Directory.current.path;
    return '${home.replaceAll(r'\', '/')}/.deck_studio_figma_token.json';
  }

  static String get _cacheRootPath {
    final home = Platform.environment['USERPROFILE'] ?? Directory.current.path;
    return '${home.replaceAll(r'\', '/')}/.deck_studio_figma_cache';
  }

  static String loadSavedToken() {
    final f = File(_tokenConfigPath);
    if (f.existsSync()) {
      try {
        final decoded = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
        final t = decoded['token'] as String? ?? '';
        if (t.isNotEmpty) return t;
      } catch (_) {}
    }
    return Platform.environment['FIGMA_ACCESS_TOKEN'] ?? Platform.environment['FIGMA_TOKEN'] ?? '';
  }

  static void saveToken(String token) {
    File(_tokenConfigPath).writeAsStringSync(jsonEncode({'token': token.trim()}));
  }

  /// Extract `fileKey` and optional `node-id` from Figma URLs:
  /// e.g. `https://www.figma.com/design/AbCdEf123456/MyApp?node-id=1-2`
  /// or   `https://www.figma.com/file/AbCdEf123456/MyApp?node-id=1%3A2`
  static FigmaUrlParts? parseFigmaUrl(String url) {
    final trimmed = url.trim();
    final keyMatch = RegExp(r'figma\.com/(?:file|design|proto|board|slides)/([a-zA-Z0-9]+)').firstMatch(trimmed);
    if (keyMatch == null) return null;
    final fileKey = keyMatch.group(1)!;

    String? nodeId;
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.queryParameters.containsKey('node-id')) {
      nodeId = uri.queryParameters['node-id']?.replaceAll('-', ':');
    }
    return FigmaUrlParts(fileKey: fileKey, nodeId: nodeId);
  }

  /// Fetch Figma file/node JSON via official REST API (with vector geometry & image fills)
  /// and convert into an editable DeckStudio PortfolioProject.
  static Future<PortfolioProject> importFromFigmaUrl({
    required String url,
    required String accessToken,
    void Function(String msg)? onLog,
  }) async {
    final parts = parseFigmaUrl(url);
    if (parts == null) {
      throw const FormatException('유효한 Figma URL이 아닙니다. (예: https://www.figma.com/design/<FILE_KEY>/...)');
    }
    if (accessToken.trim().isEmpty) {
      throw Exception('Figma Personal Access Token (figd_...)을 입력해주세요.');
    }

    saveToken(accessToken);

    final Uri apiUri = (parts.nodeId != null && parts.nodeId!.isNotEmpty)
        ? Uri.parse(
            'https://api.figma.com/v1/files/${parts.fileKey}/nodes?ids=${Uri.encodeComponent(parts.nodeId!)}&geometry=paths',
          )
        : Uri.parse('https://api.figma.com/v1/files/${parts.fileKey}?depth=6&geometry=paths');

    onLog?.call('🌐 Figma REST API 연결 중... (FileKey: ${parts.fileKey})');
    final body = await _getJson(apiUri, accessToken.trim());
    final decoded = jsonDecode(body) as Map<String, dynamic>;

    // Fetch image fills if any IMAGE nodes exist
    final imageRefs = <String>{};
    _collectImageRefs(decoded, imageRefs);
    final imageRefToLocalPath = <String, String>{};
    if (imageRefs.isNotEmpty) {
      onLog?.call('🖼 Figma 이미지 리소스 ${imageRefs.length}개 다운로드 중...');
      try {
        final imgJson = await _getJson(
          Uri.parse('https://api.figma.com/v1/files/${parts.fileKey}/images'),
          accessToken.trim(),
        );
        final imgDecoded = jsonDecode(imgJson) as Map<String, dynamic>;
        final meta = imgDecoded['meta'];
        final imagesMap = (meta is Map ? meta['images'] : null) as Map?;
        if (imagesMap != null) {
          final cacheDir = Directory('$_cacheRootPath/${parts.fileKey}');
          if (!cacheDir.existsSync()) cacheDir.createSync(recursive: true);
          for (final ref in imageRefs.take(30)) {
            final imgUrl = imagesMap[ref]?.toString();
            if (imgUrl == null || imgUrl.isEmpty) continue;
            final safeRef = ref.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
            final localPath = '${cacheDir.path}/$safeRef.png';
            if (!File(localPath).existsSync()) {
              final ok = await _downloadBinary(Uri.parse(imgUrl), localPath);
              if (ok) imageRefToLocalPath[ref] = localPath;
            } else {
              imageRefToLocalPath[ref] = localPath;
            }
          }
        }
      } catch (_) {
        // Non-fatal: continue without downloaded images
      }
    }

    onLog?.call('📐 Figma 레이어·프레임·텍스트·벡터·이미지·오토레이아웃 변환 중...');
    return parseFigmaApiResponse(
      decoded,
      fileKey: parts.fileKey,
      imageRefToLocalPath: imageRefToLocalPath,
    );
  }

  /// Import a local Figma-exported file (`.json`, `.svg`, or `.fig` archive) into an editable DeckStudio project.
  static Future<PortfolioProject> importFromLocalFile(
    String filePath, {
    void Function(String msg)? onLog,
  }) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      throw Exception('파일을 찾을 수 없습니다: $filePath');
    }

    final lower = filePath.toLowerCase();
    final baseName = filePath.replaceAll(r'\', '/').split('/').last;

    if (lower.endsWith('.json')) {
      onLog?.call('📄 Figma JSON 파일 파싱 중: $baseName');
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        if (decoded['document'] is Map || decoded['nodes'] is Map) {
          return parseFigmaApiResponse(decoded, fileKey: baseName);
        }
        return _parseDesignTokensJson(decoded, title: baseName);
      }
      throw const FormatException('지원되는 Figma JSON 형식이 아닙니다.');
    }

    if (lower.endsWith('.svg')) {
      onLog?.call('🎨 Figma SVG 벡터/레이어 파싱 중: $baseName');
      final svgText = await file.readAsString();
      return parseFigmaSvg(svgText, title: baseName.replaceAll(RegExp(r'\.svg$', caseSensitive: false), ''));
    }

    if (lower.endsWith('.fig')) {
      onLog?.call('📦 로컬 .fig 아카이브 분석 및 리소스 추출 중: $baseName');
      final bytes = await file.readAsBytes();
      return _importFigArchiveBytes(bytes, baseName: baseName);
    }

    throw const FormatException('지원되는 파일 형식은 .json, .svg, .fig 입니다.');
  }

  /// Convert raw Figma REST API JSON response into editable DeckStudio PortfolioProject
  static PortfolioProject parseFigmaApiResponse(
    Map<String, dynamic> apiJson, {
    String fileKey = 'figma',
    Map<String, String> imageRefToLocalPath = const {},
  }) {
    final projectTitle = (apiJson['name'] as String?)?.trim().isNotEmpty == true
        ? 'Figma: ${apiJson['name']}'
        : 'Figma Import ($fileKey)';

    final slides = <DeckSlide>[];

    // Case 1: `/nodes?ids=...` response
    if (apiJson['nodes'] is Map) {
      final nodesMap = apiJson['nodes'] as Map;
      int pageNum = 1;
      nodesMap.forEach((id, nodeWrapper) {
        if (nodeWrapper is Map && nodeWrapper['document'] is Map) {
          final doc = Map<String, dynamic>.from(nodeWrapper['document'] as Map);
          slides.add(_convertRootNodeToSlide(doc, pageNum++, imageRefToLocalPath: imageRefToLocalPath));
        }
      });
    } else if (apiJson['document'] is Map) {
      // Case 2: `/files/:key` response
      final doc = Map<String, dynamic>.from(apiJson['document'] as Map);
      final pages = (doc['children'] as List? ?? []);
      int pageNum = 1;
      for (final p in pages) {
        if (p is! Map) continue;
        final pageMap = Map<String, dynamic>.from(p);
        final topFrames = (pageMap['children'] as List? ?? []);
        if (topFrames.isEmpty) continue;
        // Convert each top-level Frame/Component/Section on the Figma page into an editable DeckSlide (up to 50)
        for (final f in topFrames.take(50)) {
          if (f is Map) {
            slides.add(
              _convertRootNodeToSlide(
                Map<String, dynamic>.from(f),
                pageNum++,
                imageRefToLocalPath: imageRefToLocalPath,
              ),
            );
          }
        }
      }
    }

    if (slides.isEmpty) {
      throw Exception('Figma 파일에서 가져올 수 있는 프레임/레이어를 찾지 못했습니다.');
    }

    return PortfolioProject(
      title: projectTitle,
      author: 'Figma Direct Import',
      slides: slides,
    );
  }

  static DeckSlide _convertRootNodeToSlide(
    Map<String, dynamic> rootNode,
    int pageNum, {
    Map<String, String> imageRefToLocalPath = const {},
  }) {
    final name = rootNode['name']?.toString() ?? 'Figma Frame $pageNum';
    final rootBox = rootNode['absoluteBoundingBox'] as Map?;
    final originX = (rootBox?['x'] as num?)?.toDouble() ?? 0.0;
    final originY = (rootBox?['y'] as num?)?.toDouble() ?? 0.0;

    final elements = <DeckElement>[];
    final now = DateTime.now().microsecondsSinceEpoch;
    int seq = 0;

    void walk(Map<String, dynamic> node, {required bool isRoot}) {
      if (node['visible'] == false) return;
      if (elements.length >= 300) return;

      final type = (node['type'] ?? '').toString().toUpperCase();
      final nodeName = node['name']?.toString() ?? type;
      final bbox = node['absoluteBoundingBox'] as Map?;
      final nx = ((bbox?['x'] as num?)?.toDouble() ?? originX) - originX + 120.0;
      final ny = ((bbox?['y'] as num?)?.toDouble() ?? originY) - originY + 40.0;
      final nw = ((bbox?['width'] as num?)?.toDouble() ?? 390.0).clamp(8.0, 2400.0);
      final nh = ((bbox?['height'] as num?)?.toDouble() ?? 40.0).clamp(8.0, 1600.0);

      final fills = node['fills'] as List?;
      final strokes = node['strokes'] as List?;
      final gradientColors = _extractGradientColors(fills);
      final solidColor = _extractFirstSolidColor(fills);
      final imageRef = _extractFirstImageRef(fills);
      final fillColor = solidColor ??
          (gradientColors.isNotEmpty ? gradientColors.first : null) ??
          (isRoot ? const Color(0xFF1A212E) : Colors.transparent);
      final strokeColor = _extractFirstSolidColor(strokes) ?? Colors.transparent;
      final strokeWeight = (node['strokeWeight'] as num?)?.toDouble() ?? 0.0;
      final radius = (node['cornerRadius'] as num?)?.toDouble() ?? 0.0;
      final hasDropShadow = _hasShadowEffect(node['effects'] as List?);

      // Parse Figma Constraints -> DeckStudio Anchors
      final constraints = node['constraints'] as Map?;
      final hAnchor = _parseHAnchor(constraints?['horizontal']?.toString());
      final vAnchor = _parseVAnchor(constraints?['vertical']?.toString());

      // Parse Figma Auto Layout
      final layoutMode = node['layoutMode']?.toString().toUpperCase() ?? 'NONE';
      final autoDir = layoutMode == 'HORIZONTAL'
          ? AutoLayoutDirection.horizontal
          : (layoutMode == 'VERTICAL' ? AutoLayoutDirection.vertical : AutoLayoutDirection.none);
      final itemSpacing = (node['itemSpacing'] as num?)?.toDouble() ?? 12.0;
      final padLeft = (node['paddingLeft'] as num?)?.toDouble() ?? 12.0;

      if (type == 'TEXT') {
        final chars = (node['characters'] ?? nodeName).toString();
        final style = node['style'] as Map?;
        final fontSize = (style?['fontSize'] as num?)?.toDouble() ?? 14.0;
        final fontFamily = style?['fontFamily']?.toString() ?? 'Pretendard';
        final fwNum = (style?['fontWeight'] as num?)?.toInt() ?? 400;
        final letterSpacing = (style?['letterSpacing'] as num?)?.toDouble() ?? 0.0;
        final lineHeightPx = (style?['lineHeightPx'] as num?)?.toDouble();
        final textHeight = (lineHeightPx != null && fontSize > 0) ? (lineHeightPx / fontSize).clamp(0.8, 3.0) : 1.4;
        final textColor = solidColor ?? (gradientColors.isNotEmpty ? gradientColors.first : Colors.white);

        elements.add(
          DeckElement(
            id: 'figma_txt_${now}_${seq++}',
            type: ElementType.text,
            name: nodeName,
            x: nx,
            y: ny,
            width: nw + 8,
            height: nh + 4,
            horizontalAnchor: hAnchor,
            verticalAnchor: vAnchor,
            textStyle: DeckTextStyle(
              fontFamily: fontFamily,
              fontSize: fontSize,
              fontWeight: _toFontWeight(fwNum),
              color: textColor,
              letterSpacing: letterSpacing,
              height: textHeight,
              textAlign: _parseTextAlign(style?['textAlignHorizontal']?.toString()),
              verticalAlign: _parseTextVAlign(style?['textAlignVertical']?.toString()),
            ),
            boxStyle: DeckBoxStyle(backgroundColor: Colors.transparent, borderWidth: 0, hasShadow: false),
            props: {
              'title': chars,
              'figmaNodeId': node['id']?.toString() ?? '',
            },
          ),
        );
      } else if (imageRef != null && !isRoot) {
        final localImgPath = imageRefToLocalPath[imageRef];
        elements.add(
          DeckElement(
            id: 'figma_img_${now}_${seq++}',
            type: ElementType.image,
            name: nodeName,
            x: nx,
            y: ny,
            width: nw,
            height: nh,
            horizontalAnchor: hAnchor,
            verticalAnchor: vAnchor,
            boxStyle: DeckBoxStyle(
              backgroundColor: fillColor,
              borderColor: strokeColor,
              borderWidth: strokeColor != Colors.transparent ? strokeWeight : 0,
              borderRadius: type == 'ELLIPSE' ? (nw / 2) : radius,
              padding: 0,
              hasShadow: hasDropShadow,
            ),
            props: {
              'imagePath': ?localImgPath,
              'figmaImageRef': imageRef,
              'figmaNodeId': node['id']?.toString() ?? '',
              'figmaType': type,
            },
          ),
        );
      } else if (type == 'VECTOR' ||
          type == 'STAR' ||
          type == 'REGULAR_POLYGON' ||
          type == 'LINE' ||
          type == 'BOOLEAN_OPERATION') {
        final strokes24 = _extractGeometryStrokes(node, nw, nh);
        if (strokes24.isNotEmpty) {
          final isFilled = solidColor != null || gradientColors.isNotEmpty;
          final effectiveColor = isFilled ? fillColor : (strokeColor != Colors.transparent ? strokeColor : Colors.white);
          elements.add(
            DeckElement(
              id: 'figma_vec_${now}_${seq++}',
              type: ElementType.vectorIcon,
              name: nodeName,
              x: nx,
              y: ny,
              width: nw,
              height: nh,
              horizontalAnchor: hAnchor,
              verticalAnchor: vAnchor,
              boxStyle: DeckBoxStyle(backgroundColor: Colors.transparent, borderWidth: 0, hasShadow: hasDropShadow),
              props: {
                'iconStrokes': strokes24,
                'strokeColor': effectiveColor.toARGB32(),
                'strokeWidth': strokeWeight > 0 ? strokeWeight : 2.0,
                'isFilled': isFilled,
                'fillColor': fillColor.toARGB32(),
                'figmaNodeId': node['id']?.toString() ?? '',
                'figmaType': type,
              },
            ),
          );
        } else {
          elements.add(
            DeckElement(
              id: 'figma_vecbox_${now}_${seq++}',
              type: ElementType.shape,
              name: nodeName,
              x: nx,
              y: ny,
              width: nw,
              height: type == 'LINE' ? math.max(2.0, strokeWeight) : nh,
              horizontalAnchor: hAnchor,
              verticalAnchor: vAnchor,
              boxStyle: DeckBoxStyle(
                backgroundColor: type == 'LINE'
                    ? (strokeColor != Colors.transparent ? strokeColor : fillColor)
                    : fillColor,
                borderColor: strokeColor,
                borderWidth: type == 'LINE' ? 0 : (strokeColor != Colors.transparent ? strokeWeight : 0),
                borderRadius: radius,
                padding: 0,
                hasShadow: hasDropShadow,
              ),
              props: {
                'title': '',
                'figmaNodeId': node['id']?.toString() ?? '',
                'figmaType': type,
                if (gradientColors.isNotEmpty) 'gradientColors': gradientColors.map((c) => c.toARGB32()).toList(),
              },
            ),
          );
        }
      } else if (type == 'FRAME' ||
          type == 'COMPONENT' ||
          type == 'COMPONENT_SET' ||
          type == 'INSTANCE' ||
          type == 'RECTANGLE' ||
          type == 'ELLIPSE') {
        final isFrameRoot = isRoot;
        final isBtnLike = !isRoot &&
            (nodeName.toLowerCase().contains('btn') || nodeName.toLowerCase().contains('button')) &&
            nh <= 72;

        elements.add(
          DeckElement(
            id: 'figma_box_${now}_${seq++}',
            type: ElementType.shape,
            name: nodeName,
            x: nx,
            y: ny,
            width: nw,
            height: nh,
            isComponent: type == 'COMPONENT' || type == 'COMPONENT_SET' || isFrameRoot,
            autoLayoutDirection: autoDir,
            autoLayoutSpacing: itemSpacing,
            autoLayoutPadding: padLeft,
            horizontalAnchor: hAnchor,
            verticalAnchor: vAnchor,
            boxStyle: DeckBoxStyle(
              backgroundColor: fillColor,
              borderColor: strokeColor,
              borderWidth: strokeColor != Colors.transparent ? strokeWeight : 0,
              borderRadius: type == 'ELLIPSE' ? (nw / 2) : radius,
              padding: padLeft,
              hasShadow: isFrameRoot || hasDropShadow,
            ),
            props: {
              'title': '',
              if (isFrameRoot) 'isFlutterFrame': true,
              if (isBtnLike) 'isButton': true,
              if (gradientColors.isNotEmpty) 'gradientColors': gradientColors.map((c) => c.toARGB32()).toList(),
              'figmaNodeId': node['id']?.toString() ?? '',
              'figmaType': type,
            },
          ),
        );
      }

      final children = (node['children'] as List? ?? []);
      for (final c in children) {
        if (c is Map) {
          walk(Map<String, dynamic>.from(c), isRoot: false);
        }
      }
    }

    walk(rootNode, isRoot: true);

    return DeckSlide(
      id: 'figma_slide_${now}_$pageNum',
      title: '[Figma] $name',
      pageNumber: pageNum,
      backgroundColor: const Color(0xFF141414),
      elements: elements,
    );
  }

  /// Parse a Figma-exported `.svg` document into an editable DeckStudio PortfolioProject.
  static PortfolioProject parseFigmaSvg(String svgText, {String title = 'Figma SVG'}) {
    final now = DateTime.now().microsecondsSinceEpoch;
    int seq = 0;
    final elements = <DeckElement>[];

    double vbW = 1280, vbH = 720;
    final vbMatch = RegExp(r'viewBox="([^"]+)"', caseSensitive: false).firstMatch(svgText);
    if (vbMatch != null) {
      final nums = vbMatch
          .group(1)!
          .trim()
          .split(RegExp(r'[\s,]+'))
          .map(double.tryParse)
          .whereType<double>()
          .toList();
      if (nums.length >= 4 && nums[2] > 0 && nums[3] > 0) {
        vbW = nums[2];
        vbH = nums[3];
      }
    }

    String? attr(String tag, String name) {
      final m = RegExp('$name="([^"]*)"', caseSensitive: false).firstMatch(tag);
      return m?.group(1);
    }

    double numAttr(String tag, String name, [double fallback = 0.0]) {
      final v = attr(tag, name);
      if (v == null) return fallback;
      return double.tryParse(v.replaceAll(RegExp(r'[^0-9.\-]'), '')) ?? fallback;
    }

    // 1. <rect ... />
    for (final m in RegExp(r'<rect\b[^>]*>', caseSensitive: false).allMatches(svgText)) {
      final tag = m.group(0)!;
      final x = numAttr(tag, 'x') + 120;
      final y = numAttr(tag, 'y') + 40;
      final w = numAttr(tag, 'width', 120).clamp(8.0, 2400.0);
      final h = numAttr(tag, 'height', 48).clamp(8.0, 1600.0);
      final rx = numAttr(tag, 'rx');
      final fill = _parseCssColor(attr(tag, 'fill')) ?? const Color(0xFF334155);
      final stroke = _parseCssColor(attr(tag, 'stroke')) ?? Colors.transparent;
      final strokeW = numAttr(tag, 'stroke-width');
      final idName = attr(tag, 'id') ?? 'SVG Rect ${seq + 1}';

      elements.add(
        DeckElement(
          id: 'svg_rect_${now}_${seq++}',
          type: ElementType.shape,
          name: idName,
          x: x,
          y: y,
          width: w,
          height: h,
          boxStyle: DeckBoxStyle(
            backgroundColor: fill,
            borderColor: stroke,
            borderWidth: stroke != Colors.transparent ? (strokeW > 0 ? strokeW : 1.0) : 0,
            borderRadius: rx,
            padding: 0,
            hasShadow: false,
          ),
          props: {'title': '', 'figmaType': 'RECTANGLE'},
        ),
      );
    }

    // 2. <circle ... /> and <ellipse ... />
    for (final m in RegExp(r'<(?:circle|ellipse)\b[^>]*>', caseSensitive: false).allMatches(svgText)) {
      final tag = m.group(0)!;
      final isCircle = tag.toLowerCase().startsWith('<circle');
      final cx = numAttr(tag, 'cx');
      final cy = numAttr(tag, 'cy');
      final rx = isCircle ? numAttr(tag, 'r', 24) : numAttr(tag, 'rx', 24);
      final ry = isCircle ? rx : numAttr(tag, 'ry', 24);
      final fill = _parseCssColor(attr(tag, 'fill')) ?? const Color(0xFF38BDF8);
      final stroke = _parseCssColor(attr(tag, 'stroke')) ?? Colors.transparent;
      final strokeW = numAttr(tag, 'stroke-width');

      elements.add(
        DeckElement(
          id: 'svg_ell_${now}_${seq++}',
          type: ElementType.shape,
          name: attr(tag, 'id') ?? 'SVG Ellipse ${seq + 1}',
          x: (cx - rx) + 120,
          y: (cy - ry) + 40,
          width: (rx * 2).clamp(8.0, 2400.0),
          height: (ry * 2).clamp(8.0, 1600.0),
          boxStyle: DeckBoxStyle(
            backgroundColor: fill,
            borderColor: stroke,
            borderWidth: stroke != Colors.transparent ? (strokeW > 0 ? strokeW : 1.0) : 0,
            borderRadius: rx,
            padding: 0,
            hasShadow: false,
          ),
          props: {'title': '', 'figmaType': 'ELLIPSE'},
        ),
      );
    }

    // 3. <text ...>content</text>
    for (final m in RegExp(r'<text\b([^>]*)>([\s\S]*?)</text>', caseSensitive: false).allMatches(svgText)) {
      final attrs = m.group(1) ?? '';
      final inner = (m.group(2) ?? '').replaceAll(RegExp(r'<[^>]+>'), '').trim();
      if (inner.isEmpty) continue;
      final x = numAttr(attrs, 'x') + 120;
      final y = numAttr(attrs, 'y') + 40;
      final fontSize = numAttr(attrs, 'font-size', 16).clamp(8.0, 120.0);
      final fill = _parseCssColor(attr(attrs, 'fill')) ?? Colors.white;
      final fontFamily = attr(attrs, 'font-family') ?? 'Pretendard';

      elements.add(
        DeckElement(
          id: 'svg_txt_${now}_${seq++}',
          type: ElementType.text,
          name: attr(attrs, 'id') ?? inner.substring(0, math.min(inner.length, 24)),
          x: x,
          y: math.max(0.0, y - fontSize),
          width: math.max(80.0, inner.length * fontSize * 0.68),
          height: fontSize * 1.6,
          textStyle: DeckTextStyle(
            fontFamily: fontFamily,
            fontSize: fontSize,
            color: fill,
          ),
          boxStyle: DeckBoxStyle(backgroundColor: Colors.transparent, borderWidth: 0, hasShadow: false),
          props: {'title': inner, 'figmaType': 'TEXT'},
        ),
      );
    }

    // 4. <path d="..." />
    for (final m in RegExp(r'<path\b[^>]*>', caseSensitive: false).allMatches(svgText)) {
      if (elements.length >= 250) break;
      final tag = m.group(0)!;
      final d = attr(tag, 'd');
      if (d == null || d.trim().isEmpty) continue;
      final parsed = _parseSvgPathWithBounds(d);
      if (parsed == null || parsed.strokes.isEmpty) continue;

      final fill = _parseCssColor(attr(tag, 'fill'));
      final stroke = _parseCssColor(attr(tag, 'stroke'));
      final isFilled = fill != null && fill.a > 0;
      final effectiveColor = isFilled ? fill : (stroke ?? Colors.white);
      final strokeW = numAttr(tag, 'stroke-width', 2.0);

      elements.add(
        DeckElement(
          id: 'svg_path_${now}_${seq++}',
          type: ElementType.vectorIcon,
          name: attr(tag, 'id') ?? 'SVG Vector ${seq + 1}',
          x: parsed.minX + 120,
          y: parsed.minY + 40,
          width: parsed.width.clamp(12.0, vbW),
          height: parsed.height.clamp(12.0, vbH),
          boxStyle: DeckBoxStyle(backgroundColor: Colors.transparent, borderWidth: 0, hasShadow: false),
          props: {
            'iconStrokes': parsed.strokes,
            'strokeColor': effectiveColor.toARGB32(),
            'strokeWidth': strokeW,
            'isFilled': isFilled,
            'fillColor': (fill ?? Colors.transparent).toARGB32(),
            'figmaType': 'VECTOR',
          },
        ),
      );
    }

    if (elements.isEmpty) {
      throw const FormatException('SVG 파일에서 가져올 수 있는 도형·텍스트·패스를 찾지 못했습니다.');
    }

    return PortfolioProject(
      title: 'Figma SVG: $title',
      author: 'Figma SVG Local Import',
      slides: [
        DeckSlide(
          id: 'figma_svg_${now}_1',
          title: '[SVG] $title',
          pageNumber: 1,
          backgroundColor: const Color(0xFF141414),
          elements: elements,
        ),
      ],
    );
  }

  /// Export a DeckSlide to clean Figma-compatible SVG (drag & drop directly into Figma for editable layers).
  static String exportSlideToSvg(DeckSlide slide, {double width = 1440, double height = 900}) {
    final buf = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" width="${width.toInt()}" height="${height.toInt()}" viewBox="0 0 ${width.toInt()} ${height.toInt()}">',
      )
      ..writeln(
        '  <rect id="SlideBackground" x="0" y="0" width="${width.toInt()}" height="${height.toInt()}" fill="${_toHexCss(slide.backgroundColor)}" />',
      );

    for (final el in slide.elements) {
      if (!el.isVisible) continue;
      final safeId = _xmlEscape(el.name.replaceAll(RegExp(r'\s+'), '_'));
      final bs = el.boxStyle;
      if (el.type == ElementType.text || el.type == ElementType.header) {
        final text = _xmlEscape(el.props['title']?.toString() ?? el.name);
        final ts = el.textStyle;
        final colorHex = _toHexCss(ts.color);
        buf.writeln(
          '  <text id="$safeId" x="${el.x.toStringAsFixed(1)}" y="${(el.y + ts.fontSize).toStringAsFixed(1)}" font-family="${_xmlEscape(ts.fontFamily)}" font-size="${ts.fontSize.toStringAsFixed(1)}" fill="$colorHex">$text</text>',
        );
      } else if (el.type == ElementType.vectorIcon) {
        final rawStrokes = el.props['iconStrokes'] as List? ?? [];
        final strokeColor = Color(el.props['strokeColor'] as int? ?? 0xFFFFFFFF);
        final isFilled = el.props['isFilled'] == true;
        final sx = el.width / 24.0;
        final sy = el.height / 24.0;
        final dBuf = StringBuffer();
        for (final stroke in rawStrokes) {
          if (stroke is! List || stroke.isEmpty) continue;
          for (int i = 0; i < stroke.length; i++) {
            final pt = stroke[i] as Map;
            final px = el.x + (pt['x'] as num).toDouble() * sx;
            final py = el.y + (pt['y'] as num).toDouble() * sy;
            dBuf.write('${i == 0 ? "M" : "L"}${px.toStringAsFixed(1)} ${py.toStringAsFixed(1)} ');
          }
        }
        if (dBuf.isNotEmpty) {
          buf.writeln(
            '  <path id="$safeId" d="${dBuf.toString().trim()}" fill="${isFilled ? _toHexCss(strokeColor) : "none"}" stroke="${_toHexCss(strokeColor)}" stroke-width="${(el.props['strokeWidth'] as num?)?.toDouble() ?? 2.0}" />',
          );
        }
      } else {
        final fillHex = _toHexCss(bs.backgroundColor);
        final strokeAttr = bs.borderWidth > 0
            ? ' stroke="${_toHexCss(bs.borderColor)}" stroke-width="${bs.borderWidth.toStringAsFixed(1)}"'
            : '';
        buf.writeln(
          '  <rect id="$safeId" x="${el.x.toStringAsFixed(1)}" y="${el.y.toStringAsFixed(1)}" width="${el.width.toStringAsFixed(1)}" height="${el.height.toStringAsFixed(1)}" rx="${bs.borderRadius.toStringAsFixed(1)}" fill="$fillHex"$strokeAttr />',
        );
      }
    }

    buf.writeln('</svg>');
    return buf.toString();
  }

  /// Export a PortfolioProject as a Figma REST-compatible JSON tree (can be re-imported or consumed by Figma plugins).
  static String exportProjectToFigmaJson(PortfolioProject project) {
    final frames = <Map<String, dynamic>>[];
    int nodeSeq = 1;

    for (final slide in project.slides) {
      final children = <Map<String, dynamic>>[];
      for (final el in slide.elements) {
        if (!el.isVisible) continue;
        final baseBox = {
          'x': el.x,
          'y': el.y,
          'width': el.width,
          'height': el.height,
        };
        if (el.type == ElementType.text || el.type == ElementType.header) {
          children.add({
            'id': '1:${nodeSeq++}',
            'name': el.name,
            'type': 'TEXT',
            'characters': el.props['title']?.toString() ?? el.name,
            'absoluteBoundingBox': baseBox,
            'style': {
              'fontFamily': el.textStyle.fontFamily,
              'fontSize': el.textStyle.fontSize,
              'fontWeight': el.textStyle.fontWeight.value,
            },
            'fills': [_colorToFigmaPaint(el.textStyle.color)],
          });
        } else {
          children.add({
            'id': '1:${nodeSeq++}',
            'name': el.name,
            'type': el.isComponent ? 'COMPONENT' : 'RECTANGLE',
            'cornerRadius': el.boxStyle.borderRadius,
            'absoluteBoundingBox': baseBox,
            'fills': [_colorToFigmaPaint(el.boxStyle.backgroundColor)],
            if (el.boxStyle.borderWidth > 0) ...{
              'strokeWeight': el.boxStyle.borderWidth,
              'strokes': [_colorToFigmaPaint(el.boxStyle.borderColor)],
            },
          });
        }
      }

      frames.add({
        'id': '1:${nodeSeq++}',
        'name': slide.title,
        'type': 'FRAME',
        'absoluteBoundingBox': {'x': 0, 'y': 0, 'width': 1440, 'height': 900},
        'fills': [_colorToFigmaPaint(slide.backgroundColor)],
        'children': children,
      });
    }

    return const JsonEncoder.withIndent('  ').convert({
      'name': project.title,
      'schemaVersion': 0,
      'document': {
        'id': '0:0',
        'name': 'Document',
        'type': 'DOCUMENT',
        'children': [
          {
            'id': '0:1',
            'name': 'Page 1',
            'type': 'CANVAS',
            'children': frames,
          },
        ],
      },
    });
  }

  /// Parse local `.fig` ZIP archive (extracts `meta.json`, `thumbnail.png`, and embedded `images/*` assets).
  static PortfolioProject _importFigArchiveBytes(Uint8List bytes, {required String baseName}) {
    final entries = _readZipEntries(bytes);
    if (entries.isEmpty) {
      throw const FormatException(
        '이 .fig 파일은 표준 ZIP 컨테이너가 아닙니다. Figma에서 SVG 또는 JSON으로 내보내거나 Figma URL 임포트를 사용해주세요.',
      );
    }

    final safeKey = baseName.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    final outDir = Directory('$_cacheRootPath/fig_$safeKey');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);

    String docTitle = baseName.replaceAll(RegExp(r'\.fig$', caseSensitive: false), '');
    final elements = <DeckElement>[];
    final now = DateTime.now().microsecondsSinceEpoch;
    int seq = 0;

    // 1. Read meta.json if present
    final metaBytes = entries['meta.json'];
    if (metaBytes != null) {
      try {
        final meta = jsonDecode(utf8.decode(metaBytes)) as Map<String, dynamic>;
        final fn = meta['file_name']?.toString();
        if (fn != null && fn.trim().isNotEmpty) docTitle = fn.trim();
      } catch (_) {}
    }

    // Header label
    elements.add(
      DeckElement(
        id: 'fig_hdr_${now}_${seq++}',
        type: ElementType.text,
        name: 'Figma File Title',
        x: 120,
        y: 40,
        width: 720,
        height: 44,
        textStyle: DeckTextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white),
        boxStyle: DeckBoxStyle(backgroundColor: Colors.transparent, borderWidth: 0, hasShadow: false),
        props: {'title': docTitle, 'figmaType': 'TEXT'},
      ),
    );

    // 2. Extract thumbnail.png
    final thumbBytes = entries['thumbnail.png'];
    if (thumbBytes != null && thumbBytes.isNotEmpty) {
      final thumbPath = '${outDir.path}/thumbnail.png';
      File(thumbPath).writeAsBytesSync(thumbBytes);
      elements.add(
        DeckElement(
          id: 'fig_thumb_${now}_${seq++}',
          type: ElementType.image,
          name: 'Figma Canvas Preview',
          x: 120,
          y: 100,
          width: 760,
          height: 460,
          boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF1E293B), borderRadius: 14, hasShadow: true),
          props: {'imagePath': thumbPath, 'figmaType': 'IMAGE'},
        ),
      );
    }

    // 3. Extract embedded images/*
    int imgIdx = 0;
    for (final entry in entries.entries) {
      if (!entry.key.startsWith('images/') || entry.value.isEmpty) continue;
      if (imgIdx >= 12) break;
      final imgName = entry.key.split('/').last;
      final outPath = '${outDir.path}/${imgName.contains('.') ? imgName : "$imgName.png"}';
      File(outPath).writeAsBytesSync(entry.value);
      elements.add(
        DeckElement(
          id: 'fig_img_${now}_${seq++}',
          type: ElementType.image,
          name: 'Asset ${imgIdx + 1}',
          x: 120 + (imgIdx % 4) * 200.0,
          y: 590 + (imgIdx ~/ 4) * 150.0,
          width: 180,
          height: 130,
          boxStyle: DeckBoxStyle(backgroundColor: const Color(0xFF0F172A), borderRadius: 10),
          props: {'imagePath': outPath, 'figmaType': 'IMAGE'},
        ),
      );
      imgIdx++;
    }

    return PortfolioProject(
      title: 'Figma (.fig): $docTitle',
      author: 'Local .fig Archive Import',
      slides: [
        DeckSlide(
          id: 'fig_slide_${now}_1',
          title: '[.fig] $docTitle',
          pageNumber: 1,
          backgroundColor: const Color(0xFF141414),
          elements: elements,
        ),
      ],
    );
  }

  /// Minimal pure-Dart ZIP reader (supports Stored=0 and Deflate=8 local file headers).
  static Map<String, Uint8List> _readZipEntries(Uint8List bytes) {
    final result = <String, Uint8List>{};
    final bd = ByteData.sublistView(bytes);
    int offset = 0;
    while (offset + 30 <= bytes.length) {
      final sig = bd.getUint32(offset, Endian.little);
      if (sig != 0x04034b50) break; // PK\x03\x04
      final method = bd.getUint16(offset + 8, Endian.little);
      final compSize = bd.getUint32(offset + 18, Endian.little);
      final nameLen = bd.getUint16(offset + 26, Endian.little);
      final extraLen = bd.getUint16(offset + 28, Endian.little);
      final dataStart = offset + 30 + nameLen + extraLen;
      if (dataStart + compSize > bytes.length) break;

      final name = utf8.decode(bytes.sublist(offset + 30, offset + 30 + nameLen), allowMalformed: true);
      final compressed = bytes.sublist(dataStart, dataStart + compSize);
      if (!name.endsWith('/') && compSize > 0) {
        try {
          if (method == 0) {
            result[name] = compressed;
          } else if (method == 8) {
            final inflated = ZLibDecoder(raw: true).convert(compressed);
            result[name] = Uint8List.fromList(inflated);
          }
        } catch (_) {}
      }
      offset = dataStart + compSize;
    }
    return result;
  }

  /// Convert generic Figma Variables / Design Tokens JSON into an editable swatch board slide.
  static PortfolioProject _parseDesignTokensJson(Map<String, dynamic> json, {required String title}) {
    final now = DateTime.now().microsecondsSinceEpoch;
    int seq = 0;
    final elements = <DeckElement>[];

    void scan(dynamic node, String prefix) {
      if (elements.length >= 120) return;
      if (node is Map) {
        final val = node['\$value'] ?? node['value'];
        if (val is String && val.startsWith('#')) {
          final color = _parseCssColor(val);
          if (color != null) {
            final col = seq % 5;
            final row = seq ~/ 5;
            elements.add(
              DeckElement(
                id: 'tok_${now}_${seq++}',
                type: ElementType.shape,
                name: prefix.isEmpty ? 'Token $seq' : prefix,
                x: 120 + col * 210.0,
                y: 80 + row * 120.0,
                width: 190,
                height: 96,
                boxStyle: DeckBoxStyle(backgroundColor: color, borderRadius: 12, hasShadow: true),
                props: {'title': '$prefix ($val)'},
              ),
            );
            return;
          }
        }
        node.forEach((k, v) {
          final nextKey = prefix.isEmpty ? k.toString() : '$prefix.$k';
          scan(v, nextKey);
        });
      }
    }

    scan(json, '');
    if (elements.isEmpty) {
      throw const FormatException('Figma JSON에서 레이어 또는 디자인 토큰을 찾지 못했습니다.');
    }

    return PortfolioProject(
      title: 'Figma Tokens: $title',
      author: 'Figma Tokens JSON Import',
      slides: [
        DeckSlide(
          id: 'fig_tok_${now}_1',
          title: '[Tokens] $title',
          pageNumber: 1,
          backgroundColor: const Color(0xFF141414),
          elements: elements,
        ),
      ],
    );
  }

  static void _collectImageRefs(dynamic node, Set<String> refs) {
    if (node is Map) {
      final fills = node['fills'];
      if (fills is List) {
        for (final f in fills) {
          if (f is Map && f['visible'] != false && f['type'] == 'IMAGE' && f['imageRef'] != null) {
            refs.add(f['imageRef'].toString());
          }
        }
      }
      for (final v in node.values) {
        if (v is Map || v is List) _collectImageRefs(v, refs);
      }
    } else if (node is List) {
      for (final item in node) {
        if (item is Map || item is List) _collectImageRefs(item, refs);
      }
    }
  }

  static String? _extractFirstImageRef(List? paints) {
    if (paints == null) return null;
    for (final p in paints) {
      if (p is Map && p['visible'] != false && p['type'] == 'IMAGE' && p['imageRef'] != null) {
        return p['imageRef'].toString();
      }
    }
    return null;
  }

  static List<Color> _extractGradientColors(List? paints) {
    final result = <Color>[];
    if (paints == null) return result;
    for (final p in paints) {
      if (p is Map && p['visible'] != false && (p['type']?.toString().startsWith('GRADIENT_') ?? false)) {
        final stops = p['gradientStops'] as List? ?? [];
        for (final s in stops) {
          if (s is Map && s['color'] is Map) {
            final c = _rgbaMapToColor(s['color'] as Map, opacityOverride: (p['opacity'] as num?)?.toDouble());
            result.add(c);
          }
        }
        if (result.isNotEmpty) return result;
      }
    }
    return result;
  }

  static bool _hasShadowEffect(List? effects) {
    if (effects == null) return false;
    for (final e in effects) {
      if (e is Map && e['visible'] != false) {
        final t = e['type']?.toString().toUpperCase() ?? '';
        if (t == 'DROP_SHADOW' || t == 'INNER_SHADOW') return true;
      }
    }
    return false;
  }

  static List<List<Map<String, double>>> _extractGeometryStrokes(Map<String, dynamic> node, double w, double h) {
    final strokes = <List<Map<String, double>>>[];
    final geomList = (node['fillGeometry'] as List?) ?? (node['strokeGeometry'] as List?) ?? [];
    for (final g in geomList) {
      if (g is Map && g['path'] is String) {
        final parsed = _parseSvgPathWithBounds(g['path'] as String, forceWidth: w, forceHeight: h);
        if (parsed != null) strokes.addAll(parsed.strokes);
      }
    }
    return strokes;
  }

  static ({List<List<Map<String, double>>> strokes, double minX, double minY, double width, double height})?
      _parseSvgPathWithBounds(String d, {double? forceWidth, double? forceHeight}) {
    final tokens = RegExp(r'[a-zA-Z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?')
        .allMatches(d)
        .map((m) => m.group(0)!)
        .toList();
    if (tokens.isEmpty) return null;

    final rawStrokes = <List<List<double>>>[];
    List<List<double>> current = [];
    double cx = 0, cy = 0, startX = 0, startY = 0;
    String cmd = '';
    int i = 0;

    double? nextNum() {
      if (i >= tokens.length) return null;
      final v = double.tryParse(tokens[i]);
      if (v != null) i++;
      return v;
    }

    while (i < tokens.length) {
      final t = tokens[i];
      if (RegExp(r'^[a-zA-Z]$').hasMatch(t)) {
        cmd = t;
        i++;
      }
      switch (cmd) {
        case 'M':
        case 'm':
          final x = nextNum();
          final y = nextNum();
          if (x == null || y == null) break;
          if (current.length >= 2) rawStrokes.add(current);
          cx = cmd == 'M' ? x : cx + x;
          cy = cmd == 'M' ? y : cy + y;
          startX = cx;
          startY = cy;
          current = [
            [cx, cy]
          ];
          cmd = cmd == 'M' ? 'L' : 'l';
          break;
        case 'L':
        case 'l':
          final x = nextNum();
          final y = nextNum();
          if (x == null || y == null) break;
          cx = cmd == 'L' ? x : cx + x;
          cy = cmd == 'L' ? y : cy + y;
          current.add([cx, cy]);
          break;
        case 'H':
        case 'h':
          final x = nextNum();
          if (x == null) break;
          cx = cmd == 'H' ? x : cx + x;
          current.add([cx, cy]);
          break;
        case 'V':
        case 'v':
          final y = nextNum();
          if (y == null) break;
          cy = cmd == 'V' ? y : cy + y;
          current.add([cx, cy]);
          break;
        case 'C':
        case 'c':
          final x1 = nextNum(), y1 = nextNum(), x2 = nextNum(), y2 = nextNum(), x = nextNum(), y = nextNum();
          if (x1 == null || y1 == null || x2 == null || y2 == null || x == null || y == null) break;
          final ex = cmd == 'C' ? x : cx + x;
          final ey = cmd == 'C' ? y : cy + y;
          final mx = (cx + ex) * 0.5;
          final my = (cy + ey) * 0.5;
          current.add([mx, my]);
          cx = ex;
          cy = ey;
          current.add([cx, cy]);
          break;
        case 'Q':
        case 'q':
          final x1 = nextNum(), y1 = nextNum(), x = nextNum(), y = nextNum();
          if (x1 == null || y1 == null || x == null || y == null) break;
          cx = cmd == 'Q' ? x : cx + x;
          cy = cmd == 'Q' ? y : cy + y;
          current.add([cx, cy]);
          break;
        case 'Z':
        case 'z':
          if (current.isNotEmpty) {
            current.add([startX, startY]);
            rawStrokes.add(current);
            current = [];
          }
          cx = startX;
          cy = startY;
          cmd = '';
          break;
        default:
          i++;
          break;
      }
    }
    if (current.length >= 2) rawStrokes.add(current);
    if (rawStrokes.isEmpty) return null;

    double minX = double.infinity, maxX = -double.infinity;
    double minY = double.infinity, maxY = -double.infinity;
    for (final s in rawStrokes) {
      for (final p in s) {
        if (p[0] < minX) minX = p[0];
        if (p[0] > maxX) maxX = p[0];
        if (p[1] < minY) minY = p[1];
        if (p[1] > maxY) maxY = p[1];
      }
    }

    final spanX = (forceWidth != null && forceWidth > 0) ? forceWidth : math.max(1.0, maxX - minX);
    final spanY = (forceHeight != null && forceHeight > 0) ? forceHeight : math.max(1.0, maxY - minY);
    final ox = forceWidth != null ? 0.0 : minX;
    final oy = forceHeight != null ? 0.0 : minY;

    final normalized = rawStrokes
        .map(
          (s) => s
              .map(
                (p) => {
                  'x': (((p[0] - ox) / spanX) * 24.0).clamp(0.0, 24.0),
                  'y': (((p[1] - oy) / spanY) * 24.0).clamp(0.0, 24.0),
                },
              )
              .toList(),
        )
        .toList();

    return (
      strokes: normalized,
      minX: minX.isFinite ? minX : 0.0,
      minY: minY.isFinite ? minY : 0.0,
      width: (maxX - minX).clamp(8.0, 2400.0),
      height: (maxY - minY).clamp(8.0, 1600.0),
    );
  }

  static Color? _extractFirstSolidColor(List? paints) {
    if (paints == null) return null;
    for (final p in paints) {
      if (p is Map && p['visible'] != false && p['type'] == 'SOLID' && p['color'] is Map) {
        return _rgbaMapToColor(p['color'] as Map, opacityOverride: (p['opacity'] as num?)?.toDouble());
      }
    }
    return null;
  }

  static Color _rgbaMapToColor(Map c, {double? opacityOverride}) {
    final r = (((c['r'] as num?)?.toDouble() ?? 0) * 255).round().clamp(0, 255);
    final g = (((c['g'] as num?)?.toDouble() ?? 0) * 255).round().clamp(0, 255);
    final b = (((c['b'] as num?)?.toDouble() ?? 0) * 255).round().clamp(0, 255);
    final a = ((opacityOverride ?? (c['a'] as num?)?.toDouble() ?? 1.0) * 255).round().clamp(0, 255);
    return Color.fromARGB(a, r, g, b);
  }

  static Map<String, dynamic> _colorToFigmaPaint(Color c) {
    return {
      'type': 'SOLID',
      'opacity': c.a,
      'color': {'r': c.r, 'g': c.g, 'b': c.b, 'a': c.a},
    };
  }

  static Color? _parseCssColor(String? raw) {
    if (raw == null) return null;
    final s = raw.trim().toLowerCase();
    if (s.isEmpty || s == 'none' || s == 'transparent') return null;
    if (s.startsWith('#')) {
      final hex = s.substring(1);
      if (hex.length == 3) {
        final r = int.tryParse('${hex[0]}${hex[0]}', radix: 16);
        final g = int.tryParse('${hex[1]}${hex[1]}', radix: 16);
        final b = int.tryParse('${hex[2]}${hex[2]}', radix: 16);
        if (r != null && g != null && b != null) return Color.fromARGB(255, r, g, b);
      } else if (hex.length == 6) {
        final val = int.tryParse(hex, radix: 16);
        if (val != null) return Color(0xFF000000 | val);
      } else if (hex.length == 8) {
        final val = int.tryParse(hex, radix: 16);
        if (val != null) return Color(val);
      }
    }
    if (s == 'white') return Colors.white;
    if (s == 'black') return Colors.black;
    return null;
  }

  static String _toHexCss(Color c) {
    final argb = c.toARGB32();
    final rgb = (argb & 0x00FFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();
    return '#$rgb';
  }

  static String _xmlEscape(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  static TextAlignOption _parseTextAlign(String? val) {
    switch (val?.toUpperCase()) {
      case 'CENTER':
        return TextAlignOption.center;
      case 'RIGHT':
        return TextAlignOption.right;
      default:
        return TextAlignOption.left;
    }
  }

  static TextVerticalAlign _parseTextVAlign(String? val) {
    switch (val?.toUpperCase()) {
      case 'TOP':
        return TextVerticalAlign.top;
      case 'BOTTOM':
        return TextVerticalAlign.bottom;
      default:
        return TextVerticalAlign.middle;
    }
  }

  static HorizontalAnchor _parseHAnchor(String? val) {
    switch (val?.toUpperCase()) {
      case 'RIGHT':
        return HorizontalAnchor.right;
      case 'CENTER':
        return HorizontalAnchor.center;
      case 'LEFT_RIGHT':
        return HorizontalAnchor.leftAndRight;
      case 'SCALE':
        return HorizontalAnchor.scale;
      default:
        return HorizontalAnchor.left;
    }
  }

  static VerticalAnchor _parseVAnchor(String? val) {
    switch (val?.toUpperCase()) {
      case 'BOTTOM':
        return VerticalAnchor.bottom;
      case 'CENTER':
        return VerticalAnchor.center;
      case 'TOP_BOTTOM':
        return VerticalAnchor.topAndBottom;
      case 'SCALE':
        return VerticalAnchor.scale;
      default:
        return VerticalAnchor.top;
    }
  }

  static FontWeight _toFontWeight(int w) {
    if (w >= 900) return FontWeight.w900;
    if (w >= 800) return FontWeight.w800;
    if (w >= 700) return FontWeight.w700;
    if (w >= 600) return FontWeight.w600;
    if (w >= 500) return FontWeight.w500;
    return FontWeight.w400;
  }

  static Future<String> _getJson(Uri uri, String token) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.getUrl(uri);
      req.headers.set('X-Figma-Token', token);
      final resp = await req.close().timeout(const Duration(seconds: 60));
      final body = await resp.transform(utf8.decoder).join();
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception('Figma API 오류 (HTTP ${resp.statusCode}): $body');
      }
      return body;
    } finally {
      client.close(force: true);
    }
  }

  static Future<bool> _downloadBinary(Uri uri, String outPath) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(uri);
      final resp = await req.close().timeout(const Duration(seconds: 30));
      if (resp.statusCode < 200 || resp.statusCode >= 300) return false;
      final bytes = await resp.fold<List<int>>(<int>[], (acc, chunk) => acc..addAll(chunk));
      await File(outPath).writeAsBytes(bytes);
      return true;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }
}
