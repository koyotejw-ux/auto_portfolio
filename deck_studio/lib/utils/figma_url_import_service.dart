import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/deck_model.dart';

class FigmaUrlParts {
  final String fileKey;
  final String? nodeId;

  FigmaUrlParts({required this.fileKey, this.nodeId});
}

/// Official Figma REST API URL Importer.
/// Parses any Figma design/file URL, fetches node trees via `X-Figma-Token`,
/// and converts Figma Pages/Frames/Components/AutoLayout/Constraints/Text/Shapes into editable DeckStudio slides.
class FigmaUrlImportService {
  static String get _tokenConfigPath {
    final home = Platform.environment['USERPROFILE'] ?? Directory.current.path;
    return '${home.replaceAll(r'\', '/')}/.deck_studio_figma_token.json';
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
    final keyMatch = RegExp(r'figma\.com/(?:file|design|proto)/([a-zA-Z0-9]+)').firstMatch(trimmed);
    if (keyMatch == null) return null;
    final fileKey = keyMatch.group(1)!;

    String? nodeId;
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.queryParameters.containsKey('node-id')) {
      nodeId = uri.queryParameters['node-id']?.replaceAll('-', ':');
    }
    return FigmaUrlParts(fileKey: fileKey, nodeId: nodeId);
  }

  /// Fetch Figma file/node JSON via official REST API and convert into a DeckStudio PortfolioProject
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
        ? Uri.parse('https://api.figma.com/v1/files/${parts.fileKey}/nodes?ids=${Uri.encodeComponent(parts.nodeId!)}')
        : Uri.parse('https://api.figma.com/v1/files/${parts.fileKey}?depth=5');

    onLog?.call('🌐 Figma REST API 연결 중... (FileKey: ${parts.fileKey})');
    final body = await _getJson(apiUri, accessToken.trim());
    final decoded = jsonDecode(body) as Map<String, dynamic>;

    onLog?.call('📐 Figma 레이어·프레임·텍스트·오토레이아웃 변환 중...');
    return parseFigmaApiResponse(decoded, fileKey: parts.fileKey);
  }

  /// Convert raw Figma REST API JSON response into editable DeckStudio PortfolioProject
  static PortfolioProject parseFigmaApiResponse(
    Map<String, dynamic> apiJson, {
    String fileKey = 'figma',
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
          slides.add(_convertRootNodeToSlide(doc, pageNum++));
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
        // Convert each top-level Frame/Component on the Figma page into an editable DeckSlide (up to 15)
        for (final f in topFrames.take(15)) {
          if (f is Map) {
            slides.add(_convertRootNodeToSlide(Map<String, dynamic>.from(f), pageNum++));
          }
        }
      }
    }

    if (slides.isEmpty) {
      throw Exception('Figma 파일에서 가져올 수 있는 프레임/레이어를 찾지 못했습니다.');
    }

    return PortfolioProject(
      title: projectTitle,
      author: 'Figma Direct URL Import',
      slides: slides,
    );
  }

  static DeckSlide _convertRootNodeToSlide(Map<String, dynamic> rootNode, int pageNum) {
    final name = rootNode['name']?.toString() ?? 'Figma Frame $pageNum';
    final rootBox = rootNode['absoluteBoundingBox'] as Map?;
    final originX = (rootBox?['x'] as num?)?.toDouble() ?? 0.0;
    final originY = (rootBox?['y'] as num?)?.toDouble() ?? 0.0;

    final elements = <DeckElement>[];
    final now = DateTime.now().microsecondsSinceEpoch;
    int seq = 0;

    void walk(Map<String, dynamic> node, {required bool isRoot}) {
      if (node['visible'] == false) return;
      if (elements.length >= 120) return;

      final type = (node['type'] ?? '').toString().toUpperCase();
      final nodeName = node['name']?.toString() ?? type;
      final bbox = node['absoluteBoundingBox'] as Map?;
      final nx = ((bbox?['x'] as num?)?.toDouble() ?? originX) - originX + 120.0;
      final ny = ((bbox?['y'] as num?)?.toDouble() ?? originY) - originY + 40.0;
      final nw = ((bbox?['width'] as num?)?.toDouble() ?? 390.0).clamp(16.0, 1800.0);
      final nh = ((bbox?['height'] as num?)?.toDouble() ?? 40.0).clamp(16.0, 1200.0);

      final fillColor = _extractFirstSolidColor(node['fills'] as List?) ??
          (isRoot ? const Color(0xFF1A212E) : Colors.transparent);
      final strokeColor = _extractFirstSolidColor(node['strokes'] as List?) ?? Colors.transparent;
      final strokeWeight = (node['strokeWeight'] as num?)?.toDouble() ?? 0.0;
      final radius = (node['cornerRadius'] as num?)?.toDouble() ?? 0.0;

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
        final textColor = _extractFirstSolidColor(node['fills'] as List?) ?? Colors.white;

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
            ),
            boxStyle: DeckBoxStyle(backgroundColor: Colors.transparent, borderWidth: 0),
            props: {
              'title': chars,
              'figmaNodeId': node['id']?.toString() ?? '',
            },
          ),
        );
      } else if (type == 'FRAME' ||
          type == 'COMPONENT' ||
          type == 'INSTANCE' ||
          type == 'RECTANGLE' ||
          type == 'ELLIPSE') {
        final isFrameRoot = isRoot;
        final isBtnLike = !isRoot &&
            (nodeName.toLowerCase().contains('btn') ||
                nodeName.toLowerCase().contains('button')) &&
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
            isComponent: type == 'COMPONENT' || isFrameRoot,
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
              hasShadow: isFrameRoot,
            ),
            props: {
              'title': '',
              if (isFrameRoot) 'isFlutterFrame': true,
              if (isBtnLike) 'isButton': true,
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

  static Color? _extractFirstSolidColor(List? paints) {
    if (paints == null) return null;
    for (final p in paints) {
      if (p is Map && p['visible'] != false && p['type'] == 'SOLID' && p['color'] is Map) {
        final c = p['color'] as Map;
        final r = (((c['r'] as num?)?.toDouble() ?? 0) * 255).round().clamp(0, 255);
        final g = (((c['g'] as num?)?.toDouble() ?? 0) * 255).round().clamp(0, 255);
        final b = (((c['b'] as num?)?.toDouble() ?? 0) * 255).round().clamp(0, 255);
        final a = (((p['opacity'] as num?)?.toDouble() ?? (c['a'] as num?)?.toDouble() ?? 1.0) * 255)
            .round()
            .clamp(0, 255);
        return Color.fromARGB(a, r, g, b);
      }
    }
    return null;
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
}
