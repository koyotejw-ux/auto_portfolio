import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/deck_model.dart';
import 'flutter_project_parser.dart';
import 'version_history_service.dart';

enum LayerNamingPreset {
  figmaSlash('Figma 표준 슬래시 (Button/Primary/01)', '/'),
  atomicDesign('Atomic Design (Atoms/Button/01)', '/'),
  bemDev('BEM 개발자 규격 (btn__primary--01)', '__'),
  custom('커스텀 레이어 규칙 (직접 지정)', '/');

  final String displayName;
  final String defaultSeparator;
  const LayerNamingPreset(this.displayName, this.defaultSeparator);
}

class LayerNamingRule {
  LayerNamingPreset preset;
  String customPrefix;
  String separator;

  LayerNamingRule({
    this.preset = LayerNamingPreset.figmaSlash,
    this.customPrefix = 'DS',
    this.separator = '/',
  });

  String formatLayerName(String roleCategory, String subRole, int index) {
    final idxStr = index.toString().padLeft(2, '0');
    final sep = preset == LayerNamingPreset.custom ? separator : preset.defaultSeparator;
    switch (preset) {
      case LayerNamingPreset.figmaSlash:
        return '$roleCategory/$subRole/$idxStr';
      case LayerNamingPreset.atomicDesign:
        final level = (roleCategory == 'Header' || roleCategory == 'BottomBar' || roleCategory == 'Group')
            ? 'Organisms'
            : (roleCategory == 'Card' ? 'Molecules' : 'Atoms');
        return '$level/$roleCategory/$subRole/$idxStr';
      case LayerNamingPreset.bemDev:
        return '${roleCategory.toLowerCase()}__${subRole.toLowerCase()}--$idxStr';
      case LayerNamingPreset.custom:
        final p = customPrefix.trim().isEmpty ? 'UI' : customPrefix.trim();
        return '$p$sep$roleCategory$sep$subRole$sep$idxStr';
    }
  }
}

enum TokenNamingPreset {
  figmaSemantic('Figma W3C 기본 (color/brand/primary)', '/', ''),
  material3('Google Material 3 (md.sys.color.primary)', '.', 'md.sys'),
  tossTds('Toss TDS 스타일 (tds.color.primary)', '.', 'tds'),
  appleHig('Apple HIG 스타일 (systemBlue)', '.', ''),
  custom('커스텀 회사 규칙 (직접 지정)', '/', 'company');

  final String displayName;
  final String defaultSeparator;
  final String defaultPrefix;
  const TokenNamingPreset(this.displayName, this.defaultSeparator, this.defaultPrefix);
}

class TokenNamingRule {
  TokenNamingPreset preset;
  String customPrefix;
  String separator; // '/', '.', '-'

  TokenNamingRule({
    this.preset = TokenNamingPreset.figmaSemantic,
    this.customPrefix = 'company',
    this.separator = '/',
  });

  String formatToken(String category, String role, String name) {
    final sep = preset == TokenNamingPreset.custom ? separator : preset.defaultSeparator;
    switch (preset) {
      case TokenNamingPreset.figmaSemantic:
        return '$category$sep$role$sep$name';
      case TokenNamingPreset.material3:
        if (category == 'color') return 'md.sys.color.$name';
        if (category == 'typography') return 'md.sys.typescale.$name';
        if (category == 'radius') return 'md.sys.shape.corner.$name';
        return 'md.sys.spacing.$name';
      case TokenNamingPreset.tossTds:
        if (category == 'color') return 'tds.color.$name';
        if (category == 'typography') return 'tds.typo.$name';
        if (category == 'radius') return 'tds.radius.$name';
        return 'tds.spacing.$name';
      case TokenNamingPreset.appleHig:
        if (category == 'color') {
          if (name == 'primary') return 'systemBlue';
          if (name == 'accent') return 'systemCyan';
          if (name == 'surface') return 'secondarySystemBackground';
          if (name == 'background') return 'systemBackground';
          return 'labelPrimary';
        }
        if (category == 'typography') return 'hig.textStyle.$name';
        if (category == 'radius') return 'hig.cornerRadius.$name';
        return 'hig.layoutMargin.$name';
      case TokenNamingPreset.custom:
        final p = customPrefix.trim().isEmpty ? 'ds' : customPrefix.trim();
        return '$p$sep$category$sep$name';
    }
  }

  Map<String, dynamic> toJson() => {
        'preset': preset.name,
        'customPrefix': customPrefix,
        'separator': separator,
      };

  factory TokenNamingRule.fromJson(Map<String, dynamic> json) {
    return TokenNamingRule(
      preset: TokenNamingPreset.values.firstWhere(
        (p) => p.name == json['preset'],
        orElse: () => TokenNamingPreset.figmaSemantic,
      ),
      customPrefix: json['customPrefix'] as String? ?? 'company',
      separator: json['separator'] as String? ?? '/',
    );
  }
}

class CustomDesignToken {
  String id;
  String name;
  String type; // 'color' | 'dimension' | 'fontFamily' | 'string'
  String value;

  CustomDesignToken({
    required this.id,
    required this.name,
    required this.type,
    required this.value,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'value': value,
      };

  factory CustomDesignToken.fromJson(Map<String, dynamic> json) => CustomDesignToken(
        id: json['id'] as String? ?? 'tok_${DateTime.now().microsecondsSinceEpoch}',
        name: json['name'] as String? ?? 'custom/token',
        type: json['type'] as String? ?? 'string',
        value: json['value']?.toString() ?? '',
      );
}

class DesignTokenSet {
  Color primaryColor;
  Color accentColor;
  Color surfaceColor;
  Color backgroundColor;
  Color textPrimaryColor;
  String fontFamily;
  double headingFontSize;
  double bodyFontSize;
  double cardBorderRadius;
  double buttonBorderRadius;
  double basePadding;
  double autoLayoutSpacing;
  TokenNamingRule namingRule;
  List<CustomDesignToken> customTokens;

  DesignTokenSet({
    this.primaryColor = const Color(0xFF0051FF),
    this.accentColor = const Color(0xFF00D2FF),
    this.surfaceColor = const Color(0xFF1A212E),
    this.backgroundColor = const Color(0xFF0F141C),
    this.textPrimaryColor = const Color(0xFFF8FAFC),
    this.fontFamily = 'Pretendard',
    this.headingFontSize = 18.0,
    this.bodyFontSize = 13.5,
    this.cardBorderRadius = 18.0,
    this.buttonBorderRadius = 14.0,
    this.basePadding = 14.0,
    this.autoLayoutSpacing = 12.0,
    TokenNamingRule? namingRule,
    List<CustomDesignToken>? customTokens,
  })  : namingRule = namingRule ?? TokenNamingRule(),
        customTokens = customTokens ?? [];

  Map<String, dynamic> toJson() => {
        'primaryColor': primaryColor.value,
        'accentColor': accentColor.value,
        'surfaceColor': surfaceColor.value,
        'backgroundColor': backgroundColor.value,
        'textPrimaryColor': textPrimaryColor.value,
        'fontFamily': fontFamily,
        'headingFontSize': headingFontSize,
        'bodyFontSize': bodyFontSize,
        'cardBorderRadius': cardBorderRadius,
        'buttonBorderRadius': buttonBorderRadius,
        'basePadding': basePadding,
        'autoLayoutSpacing': autoLayoutSpacing,
        'namingRule': namingRule.toJson(),
        'customTokens': customTokens.map((t) => t.toJson()).toList(),
      };

  factory DesignTokenSet.fromJson(Map<String, dynamic> json) {
    return DesignTokenSet(
      primaryColor: Color(json['primaryColor'] as int? ?? 0xFF0051FF),
      accentColor: Color(json['accentColor'] as int? ?? 0xFF00D2FF),
      surfaceColor: Color(json['surfaceColor'] as int? ?? 0xFF1A212E),
      backgroundColor: Color(json['backgroundColor'] as int? ?? 0xFF0F141C),
      textPrimaryColor: Color(json['textPrimaryColor'] as int? ?? 0xFFF8FAFC),
      fontFamily: json['fontFamily'] as String? ?? 'Pretendard',
      headingFontSize: (json['headingFontSize'] as num?)?.toDouble() ?? 18.0,
      bodyFontSize: (json['bodyFontSize'] as num?)?.toDouble() ?? 13.5,
      cardBorderRadius: (json['cardBorderRadius'] as num?)?.toDouble() ?? 18.0,
      buttonBorderRadius: (json['buttonBorderRadius'] as num?)?.toDouble() ?? 14.0,
      basePadding: (json['basePadding'] as num?)?.toDouble() ?? 14.0,
      autoLayoutSpacing: (json['autoLayoutSpacing'] as num?)?.toDouble() ?? 12.0,
      namingRule: json['namingRule'] != null
          ? TokenNamingRule.fromJson(Map<String, dynamic>.from(json['namingRule'] as Map))
          : TokenNamingRule(),
      customTokens: (json['customTokens'] as List? ?? [])
          .map((e) => CustomDesignToken.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

class DesignSystemExtractResult {
  final DesignTokenSet tokens;
  final int masterComponentsCount;
  final int linkedInstancesCount;
  final Map<String, int> categoryCounts;

  DesignSystemExtractResult({
    required this.tokens,
    required this.masterComponentsCount,
    required this.linkedInstancesCount,
    required this.categoryCounts,
  });
}

class DesignSystemApplyResult {
  final int updatedElementsCount;
  final int skippedOverridesCount;
  final int syncedSourceFilesCount;

  DesignSystemApplyResult({
    required this.updatedElementsCount,
    required this.skippedOverridesCount,
    required this.syncedSourceFilesCount,
  });
}

/// Manages one-click Auto Design System Extraction, Component Auto-Linking,
/// Global Token Propagation (respecting per-element overrides),
/// and Independent Local Design System Version History.
class DesignSystemSyncService {
  /// Globally active DesignTokenSet so AI Agent & Inspector share the current company naming rules
  static DesignTokenSet activeTokens = DesignTokenSet();

  /// Globally active Layer & Component Naming Rule
  static LayerNamingRule activeLayerRule = LayerNamingRule();

  static (String, String) _classifyLayerRole(DeckElement el) {
    if (el.props['isFlutterFrame'] == true) return ('Frame', 'Screen');
    if (el.props['isButton'] == true || el.type == ElementType.button) return ('Button', 'Primary');
    if (el.props['isCard'] == true || el.type == ElementType.statCard) return ('Card', 'Surface');
    if (el.props['isHeaderBar'] == true || el.type == ElementType.header) return ('Header', 'AppBar');
    if (el.props['isBottomBar'] == true) return ('BottomBar', 'Navigation');
    if (el.type == ElementType.badge) return ('Badge', 'Status');
    if (el.type == ElementType.group) return ('Group', 'AutoLayout');
    if (el.type == ElementType.text) {
      final fs = el.textStyle.fontSize;
      if (fs >= 24) return ('Text', 'Display');
      if (fs >= 18) return ('Text', 'Headline');
      if (fs >= 15) return ('Text', 'Title');
      if (fs >= 12) return ('Text', 'Body');
      return ('Text', 'Caption');
    }
    return ('Layer', 'Item');
  }

  /// Apply selected Layer Naming Rule across all layers & components in the project
  static int applyLayerNamingRuleToProject(PortfolioProject project, LayerNamingRule rule) {
    activeLayerRule = rule;
    int renamed = 0;

    for (final slide in project.slides) {
      final roleCounters = <String, int>{};
      for (final el in slide.elements) {
        if (el.type == ElementType.designTokens) continue;
        final (cat, sub) = _classifyLayerRole(el);
        final key = '${cat}_$sub';
        final nextIdx = (roleCounters[key] ?? 0) + 1;
        roleCounters[key] = nextIdx;
        el.name = rule.formatLayerName(cat, sub, nextIdx);
        renamed++;
      }
    }
    return renamed;
  }

  /// Export an individual Master Component as Figma Paste-Ready SVG!
  /// Pasting this SVG directly into Figma (Ctrl+V) creates real editable frames, shapes, radius, colors, and text layers.
  static String exportComponentToFigmaSvg(DeckElement master, {LayerNamingRule? rule}) {
    final activeRule = rule ?? activeLayerRule;
    final (cat, sub) = _classifyLayerRole(master);
    final compName = activeRule.formatLayerName(cat, sub, 1).replaceAll('"', '');

    final w = master.width.clamp(40.0, 1200.0).toStringAsFixed(1);
    final h = master.height.clamp(24.0, 1200.0).toStringAsFixed(1);
    final rx = master.boxStyle.borderRadius.toStringAsFixed(1);
    final bgHex = master.boxStyle.backgroundColor == Colors.transparent
        ? 'none'
        : _hex6(master.boxStyle.backgroundColor);
    final borderHex = master.boxStyle.borderWidth > 0 ? _hex6(master.boxStyle.borderColor) : 'none';
    final borderW = master.boxStyle.borderWidth.toStringAsFixed(1);
    final textHex = _hex6(master.textStyle.color);
    final fontSize = master.textStyle.fontSize.toStringAsFixed(1);
    final fontFam = master.textStyle.fontFamily;
    final label = (master.props['title'] ?? master.props['badge'] ?? master.name)
        .toString()
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');
    final cx = (master.width / 2).toStringAsFixed(1);
    final cy = (master.height / 2 + master.textStyle.fontSize * 0.35).toStringAsFixed(1);

    return '''<svg width="$w" height="$h" viewBox="0 0 $w $h" fill="none" xmlns="http://www.w3.org/2000/svg">
  <g id="$compName">
    <rect id="$compName/Background" width="$w" height="$h" rx="$rx" fill="$bgHex" stroke="$borderHex" stroke-width="$borderW"/>
    ${label.isNotEmpty ? '<text id="$compName/Label" x="$cx" y="$cy" fill="$textHex" font-family="$fontFam, sans-serif" font-size="$fontSize" font-weight="700" text-anchor="middle">$label</text>' : ''}
  </g>
</svg>''';
  }

  /// Export an individual Master Component as Figma Plugin API JS snippet (creates true Figma ComponentNode + AutoLayout)
  static String exportComponentToFigmaPluginScript(DeckElement master, {LayerNamingRule? rule}) {
    final activeRule = rule ?? activeLayerRule;
    final (cat, sub) = _classifyLayerRole(master);
    final compName = activeRule.formatLayerName(cat, sub, 1);
    final r = (master.boxStyle.backgroundColor.red / 255.0).toStringAsFixed(3);
    final g = (master.boxStyle.backgroundColor.green / 255.0).toStringAsFixed(3);
    final b = (master.boxStyle.backgroundColor.blue / 255.0).toStringAsFixed(3);
    final label = (master.props['title'] ?? master.name).toString().replaceAll("'", "\\'");

    return '''// Paste into Figma Console / Scripter Plugin to create native ComponentNode
(async () => {
  const comp = figma.createComponent();
  comp.name = '$compName';
  comp.resize(${master.width.toStringAsFixed(1)}, ${master.height.toStringAsFixed(1)});
  comp.cornerRadius = ${master.boxStyle.borderRadius.toStringAsFixed(1)};
  comp.layoutMode = 'HORIZONTAL';
  comp.primaryAxisAlignItems = 'CENTER';
  comp.counterAxisAlignItems = 'CENTER';
  comp.paddingLeft = comp.paddingRight = ${master.boxStyle.padding.toStringAsFixed(1)};
  comp.fills = [{ type: 'SOLID', color: { r: $r, g: $g, b: $b } }];
  await figma.loadFontAsync({ family: 'Inter', style: 'Bold' });
  const txt = figma.createText();
  txt.characters = '$label';
  txt.fontSize = ${master.textStyle.fontSize.toStringAsFixed(1)};
  comp.appendChild(txt);
  figma.currentPage.appendChild(comp);
  figma.viewport.scrollAndZoomIntoView([comp]);
})();''';
  }

  static String _hex6(Color c) =>
      '#${c.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  /// Build flat map of formatted token names -> values according to active company naming rule (including custom tokens)
  static Map<String, String> buildNamedTokensMap(DesignTokenSet tokens) {
    final r = tokens.namingRule;
    final map = <String, String>{
      r.formatToken('color', 'brand', 'primary'): _hex6(tokens.primaryColor),
      r.formatToken('color', 'brand', 'accent'): _hex6(tokens.accentColor),
      r.formatToken('color', 'surface', 'card'): _hex6(tokens.surfaceColor),
      r.formatToken('color', 'bg', 'background'): _hex6(tokens.backgroundColor),
      r.formatToken('color', 'text', 'primary'): _hex6(tokens.textPrimaryColor),
      r.formatToken('typography', 'font', 'family'): tokens.fontFamily,
      r.formatToken('typography', 'size', 'headline'): '${tokens.headingFontSize.toStringAsFixed(0)}px',
      r.formatToken('typography', 'size', 'body'): '${tokens.bodyFontSize.toStringAsFixed(0)}px',
      r.formatToken('radius', 'shape', 'card'): '${tokens.cardBorderRadius.toStringAsFixed(0)}px',
      r.formatToken('radius', 'shape', 'button'): '${tokens.buttonBorderRadius.toStringAsFixed(0)}px',
      r.formatToken('spacing', 'padding', 'md'): '${tokens.basePadding.toStringAsFixed(0)}px',
      r.formatToken('spacing', 'gap', 'md'): '${tokens.autoLayoutSpacing.toStringAsFixed(0)}px',
    };
    for (final ct in tokens.customTokens) {
      map[ct.name] = ct.value;
    }
    return map;
  }

  /// Import Figma Design System JSON (supports W3C DTCG `$value/$type`, Tokens Studio `value/type`, and flat JSON).
  /// Maps known semantic slots into [targetTokens] and stores all additional Figma tokens in `customTokens`.
  static int importFromFigmaJson(String jsonText, DesignTokenSet targetTokens) {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map) {
      throw const FormatException('유효한 Figma JSON 객체가 아닙니다.');
    }

    int importedCount = 0;

    Color? parseHex(String raw) {
      final cleaned = raw.trim().replaceFirst('#', '');
      if (RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(cleaned)) {
        return Color(int.parse('FF$cleaned', radix: 16));
      }
      if (RegExp(r'^[0-9a-fA-F]{8}$').hasMatch(cleaned)) {
        return Color(int.parse(cleaned, radix: 16));
      }
      return null;
    }

    double? parsePx(String raw) {
      final m = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(raw);
      return m != null ? double.tryParse(m.group(1)!) : null;
    }

    void registerToken(String path, String type, String value) {
      importedCount++;
      final low = path.toLowerCase();
      final col = parseHex(value);
      final px = parsePx(value);
      bool mappedToCore = false;

      if (col != null || type == 'color') {
        if (col != null) {
          if (low.contains('primary') && !low.contains('text')) {
            targetTokens.primaryColor = col;
            mappedToCore = true;
          } else if (low.contains('accent') || low.contains('secondary')) {
            targetTokens.accentColor = col;
            mappedToCore = true;
          } else if (low.contains('surface') || low.contains('card')) {
            targetTokens.surfaceColor = col;
            mappedToCore = true;
          } else if (low.contains('background') || low.endsWith('/bg') || low.endsWith('.bg')) {
            targetTokens.backgroundColor = col;
            mappedToCore = true;
          } else if (low.contains('text') && low.contains('primary')) {
            targetTokens.textPrimaryColor = col;
            mappedToCore = true;
          }
        }
      } else if (type == 'fontFamily' || low.contains('font') && low.contains('family')) {
        targetTokens.fontFamily = value;
        mappedToCore = true;
      } else if (px != null) {
        if (low.contains('headline') || low.contains('heading')) {
          targetTokens.headingFontSize = px;
          mappedToCore = true;
        } else if (low.contains('body') && low.contains('size')) {
          targetTokens.bodyFontSize = px;
          mappedToCore = true;
        } else if (low.contains('radius') && low.contains('card')) {
          targetTokens.cardBorderRadius = px;
          mappedToCore = true;
        } else if (low.contains('radius') && low.contains('button')) {
          targetTokens.buttonBorderRadius = px;
          mappedToCore = true;
        } else if (low.contains('padding')) {
          targetTokens.basePadding = px;
          mappedToCore = true;
        } else if (low.contains('gap') || low.contains('spacing')) {
          targetTokens.autoLayoutSpacing = px;
          mappedToCore = true;
        }
      }

      if (!mappedToCore) {
        final inferredType = col != null ? 'color' : (px != null ? 'dimension' : type);
        final existingIdx = targetTokens.customTokens.indexWhere((t) => t.name == path);
        if (existingIdx >= 0) {
          targetTokens.customTokens[existingIdx].value = value;
          targetTokens.customTokens[existingIdx].type = inferredType;
        } else {
          targetTokens.customTokens.add(
            CustomDesignToken(
              id: 'figma_${DateTime.now().microsecondsSinceEpoch}_$importedCount',
              name: path,
              type: inferredType,
              value: value,
            ),
          );
        }
      }
    }

    void walk(Map node, String prefix) {
      node.forEach((k, v) {
        final keyStr = k.toString();
        if (keyStr.startsWith(r'$')) return;
        final fullPath = prefix.isEmpty ? keyStr : '$prefix/$keyStr';
        if (v is Map) {
          if (v.containsKey(r'$value') || v.containsKey('value')) {
            final rawVal = (v[r'$value'] ?? v['value']).toString();
            final rawType = (v[r'$type'] ?? v['type'] ?? 'string').toString();
            registerToken(fullPath, rawType, rawVal);
          } else {
            walk(v, fullPath);
          }
        } else if (v != null) {
          registerToken(fullPath, 'string', v.toString());
        }
      });
    }

    walk(decoded, '');
    activeTokens = targetTokens;
    return importedCount;
  }

  /// Export W3C Design Tokens / Figma Tokens Studio compatible JSON (including custom tokens)
  static String exportW3cTokensJson(DesignTokenSet tokens) {
    final r = tokens.namingRule;
    final map = <String, dynamic>{
      r.formatToken('color', 'brand', 'primary'): {r'$value': _hex6(tokens.primaryColor), r'$type': 'color'},
      r.formatToken('color', 'brand', 'accent'): {r'$value': _hex6(tokens.accentColor), r'$type': 'color'},
      r.formatToken('color', 'surface', 'card'): {r'$value': _hex6(tokens.surfaceColor), r'$type': 'color'},
      r.formatToken('color', 'bg', 'background'): {r'$value': _hex6(tokens.backgroundColor), r'$type': 'color'},
      r.formatToken('color', 'text', 'primary'): {r'$value': _hex6(tokens.textPrimaryColor), r'$type': 'color'},
      r.formatToken('typography', 'font', 'family'): {r'$value': tokens.fontFamily, r'$type': 'fontFamily'},
      r.formatToken('typography', 'size', 'headline'): {r'$value': '${tokens.headingFontSize.toStringAsFixed(0)}px', r'$type': 'dimension'},
      r.formatToken('typography', 'size', 'body'): {r'$value': '${tokens.bodyFontSize.toStringAsFixed(0)}px', r'$type': 'dimension'},
      r.formatToken('radius', 'shape', 'card'): {r'$value': '${tokens.cardBorderRadius.toStringAsFixed(0)}px', r'$type': 'dimension'},
      r.formatToken('radius', 'shape', 'button'): {r'$value': '${tokens.buttonBorderRadius.toStringAsFixed(0)}px', r'$type': 'dimension'},
      r.formatToken('spacing', 'padding', 'md'): {r'$value': '${tokens.basePadding.toStringAsFixed(0)}px', r'$type': 'dimension'},
      r.formatToken('spacing', 'gap', 'md'): {r'$value': '${tokens.autoLayoutSpacing.toStringAsFixed(0)}px', r'$type': 'dimension'},
    };
    for (final ct in tokens.customTokens) {
      map[ct.name] = {r'$value': ct.value, r'$type': ct.type};
    }
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  /// Export Flutter Dart Design Tokens class following the selected company naming convention
  static String exportFlutterTokensDart(DesignTokenSet tokens) {
    final named = buildNamedTokensMap(tokens);
    final buf = StringBuffer();
    buf.writeln("import 'package:flutter/material.dart';");
    buf.writeln('');
    buf.writeln('/// Generated by DeckStudio · Naming Rule: ${tokens.namingRule.preset.displayName}');
    buf.writeln('class AppDesignTokens {');
    buf.writeln("  // Color Tokens");
    buf.writeln("  static const Color primary = Color(0x${tokens.primaryColor.value.toRadixString(16).padLeft(8, '0').toUpperCase()}); // ${tokens.namingRule.formatToken('color', 'brand', 'primary')}");
    buf.writeln("  static const Color accent = Color(0x${tokens.accentColor.value.toRadixString(16).padLeft(8, '0').toUpperCase()}); // ${tokens.namingRule.formatToken('color', 'brand', 'accent')}");
    buf.writeln("  static const Color surface = Color(0x${tokens.surfaceColor.value.toRadixString(16).padLeft(8, '0').toUpperCase()}); // ${tokens.namingRule.formatToken('color', 'surface', 'card')}");
    buf.writeln("  static const Color background = Color(0x${tokens.backgroundColor.value.toRadixString(16).padLeft(8, '0').toUpperCase()}); // ${tokens.namingRule.formatToken('color', 'bg', 'background')}");
    buf.writeln("  static const Color textPrimary = Color(0x${tokens.textPrimaryColor.value.toRadixString(16).padLeft(8, '0').toUpperCase()}); // ${tokens.namingRule.formatToken('color', 'text', 'primary')}");
    buf.writeln('');
    buf.writeln("  // Typography & Spacing Tokens");
    buf.writeln("  static const String fontFamily = '${tokens.fontFamily}'; // ${tokens.namingRule.formatToken('typography', 'font', 'family')}");
    buf.writeln("  static const double headlineSize = ${tokens.headingFontSize.toStringAsFixed(1)};");
    buf.writeln("  static const double bodySize = ${tokens.bodyFontSize.toStringAsFixed(1)};");
    buf.writeln("  static const double cardRadius = ${tokens.cardBorderRadius.toStringAsFixed(1)};");
    buf.writeln("  static const double buttonRadius = ${tokens.buttonBorderRadius.toStringAsFixed(1)};");
    buf.writeln("  static const double basePadding = ${tokens.basePadding.toStringAsFixed(1)};");
    buf.writeln("  static const double spacingMd = ${tokens.autoLayoutSpacing.toStringAsFixed(1)};");
    buf.writeln('');
    buf.writeln('  // Figma Token Lookup Table');
    buf.writeln('  static const Map<String, String> figmaTokens = {');
    named.forEach((k, v) => buf.writeln("    '$k': '$v',"));
    buf.writeln('  };');
    buf.writeln('}');
    return buf.toString();
  }

  /// Build concise prompt summary for AI Agent (Gemini/Claude/ChatGPT) so AI follows company Figma naming rules!
  static String buildAiTokenContextSummary() {
    final named = buildNamedTokensMap(activeTokens);
    final lines = named.entries.map((e) => '  - ${e.key}: ${e.value}').join('\n');
    return '[현재 적용된 회사 Figma 디자인 토큰 규칙: ${activeTokens.namingRule.preset.displayName}]\n$lines';
  }

  static String _getDsHistoryRoot(String? projectRoot) {
    final base = VersionHistoryService.getHistoryRoot(projectRoot);
    return '$base/design_system';
  }

  /// Classify an element into a fine-grained structural component pattern key
  /// preserving exact typography scale & box role so original design never distorts.
  static String? _detectPatternKey(DeckElement el) {
    if (el.props['isFlutterFrame'] == true || el.type == ElementType.designTokens) {
      return null;
    }
    if (el.props['isButton'] == true || el.type == ElementType.button) {
      return 'CTA 버튼 (Button)';
    }
    if (el.props['isCard'] == true || el.type == ElementType.statCard) {
      return '정보 카드 (Card)';
    }
    if (el.props['isHeaderBar'] == true || el.type == ElementType.header) {
      return '모바일 앱바 (Header)';
    }
    if (el.props['isBottomBar'] == true) {
      return '하단 탭바 (BottomBar)';
    }
    if (el.type == ElementType.badge) {
      return '상태 배지 (Badge)';
    }
    if (el.type == ElementType.text) {
      final fs = el.textStyle.fontSize;
      if (fs >= 24.0) return '디스플레이 텍스트 (Display ≥24px)';
      if (fs >= 18.0) return '헤딩 타이틀 (Headline 18~23px)';
      if (fs >= 15.0) return '서브 타이틀 (Title 15~17px)';
      if (fs >= 12.0) return '본문 텍스트 (Body 12~14px)';
      return '캡션 텍스트 (Caption <12px)';
    }
    if (el.type == ElementType.group) {
      return 'Auto Layout 그룹';
    }
    return null;
  }

  /// One-click scan across all slides:
  /// 1. Groups structurally identical UI elements into Master Components & Instances
  /// 2. Extracts current project's real Design Tokens (Colors, Typography, Radius, Spacing)
  static DesignSystemExtractResult autoExtractAndRegister(
    PortfolioProject project, {
    String? projectRoot,
  }) {
    final mastersByPattern = <String, DeckElement>{};
    final countsByPattern = <String, int>{};
    int linkedInstances = 0;

    // Extract project theme colors if Flutter project root is available
    final tokens = DesignTokenSet();
    if (projectRoot != null && Directory(projectRoot).existsSync()) {
      final ctx = FlutterProjectParser.getProjectContext(projectRoot);
      tokens.primaryColor = ctx.primaryColor;
      tokens.accentColor = ctx.accentColor;
      tokens.surfaceColor = ctx.darkSurface;
      tokens.backgroundColor = ctx.darkBg;
    }

    for (final slide in project.slides) {
      for (final el in slide.elements) {
        final pattern = _detectPatternKey(el);
        if (pattern == null) continue;

        countsByPattern[pattern] = (countsByPattern[pattern] ?? 0) + 1;

        if (!mastersByPattern.containsKey(pattern)) {
          // Promote first occurrence as Master Component
          el.isComponent = true;
          el.componentId = null;
          el.props['dsPattern'] = pattern;
          mastersByPattern[pattern] = el;

          // Seed token defaults from real discovered components
          if (pattern == 'CTA 버튼 (Button)') {
            if (el.boxStyle.backgroundColor != Colors.transparent) {
              tokens.primaryColor = el.boxStyle.backgroundColor;
            }
            if (el.boxStyle.borderRadius > 0) {
              tokens.buttonBorderRadius = el.boxStyle.borderRadius;
            }
          } else if (pattern == '정보 카드 (Card)') {
            if (el.boxStyle.backgroundColor != Colors.transparent) {
              tokens.surfaceColor = el.boxStyle.backgroundColor;
            }
            if (el.boxStyle.borderRadius > 0) {
              tokens.cardBorderRadius = el.boxStyle.borderRadius;
            }
            if (el.boxStyle.padding > 0) {
              tokens.basePadding = el.boxStyle.padding;
            }
          } else if (pattern == '헤딩 타이틀 (Heading)') {
            tokens.headingFontSize = el.textStyle.fontSize;
            tokens.fontFamily = el.textStyle.fontFamily;
          } else if (pattern == '본문 텍스트 (Body)') {
            tokens.bodyFontSize = el.textStyle.fontSize;
          }
        } else {
          // Link all structurally identical elements as instances of the master component
          final master = mastersByPattern[pattern]!;
          el.isComponent = false;
          el.componentId = master.id;
          el.props['dsPattern'] = pattern;
          linkedInstances++;
        }
      }
    }

    return DesignSystemExtractResult(
      tokens: tokens,
      masterComponentsCount: mastersByPattern.length,
      linkedInstancesCount: linkedInstances,
      categoryCounts: countsByPattern,
    );
  }

  /// Apply DesignTokenSet consistently across the entire project (respecting per-element overrides).
  /// When [baselineTokens] is provided, applies ONLY modified token fields (Delta-only)
  /// so untouched elements remain 100% pixel-identical to the original Flutter screen!
  static DesignSystemApplyResult applyTokensToProject({
    required PortfolioProject project,
    required DesignTokenSet tokens,
    DesignTokenSet? baselineTokens,
    String? projectRoot,
    bool syncToFlutterCode = false,
  }) {
    // 1. Auto-save independent Design System History snapshot before applying
    createDesignSystemSnapshot(
      project: project,
      tokens: tokens,
      projectRoot: projectRoot,
      label: '디자인 토큰 일괄 적용 전 백업',
      summary:
          '폰트:${tokens.fontFamily} · 헤딩:${tokens.headingFontSize.round()} · 카드R:${tokens.cardBorderRadius.round()} · 버튼R:${tokens.buttonBorderRadius.round()} · 패딩:${tokens.basePadding.round()}',
    );

    final b = baselineTokens;
    final primaryChanged = b == null || b.primaryColor.value != tokens.primaryColor.value;
    final accentChanged = b == null || b.accentColor.value != tokens.accentColor.value;
    final surfaceChanged = b == null || b.surfaceColor.value != tokens.surfaceColor.value;
    final textPrimaryChanged = b == null || b.textPrimaryColor.value != tokens.textPrimaryColor.value;
    final fontChanged = b == null || b.fontFamily != tokens.fontFamily;
    final headingSizeChanged = b == null || (b.headingFontSize - tokens.headingFontSize).abs() >= 0.5;
    final bodySizeChanged = b == null || (b.bodyFontSize - tokens.bodyFontSize).abs() >= 0.5;
    final cardRadChanged = b == null || (b.cardBorderRadius - tokens.cardBorderRadius).abs() >= 0.5;
    final btnRadChanged = b == null || (b.buttonBorderRadius - tokens.buttonBorderRadius).abs() >= 0.5;
    final padChanged = b == null || (b.basePadding - tokens.basePadding).abs() >= 0.5;
    final gapChanged = b == null || (b.autoLayoutSpacing - tokens.autoLayoutSpacing).abs() >= 0.5;

    int updated = 0;
    int skipped = 0;

    void applyToElement(DeckElement el) {
      if (el.props['isFlutterFrame'] == true || el.type == ElementType.designTokens) {
        return;
      }
      if (el.props['overrideToken'] == true) {
        skipped++;
        return;
      }

      final pattern = el.props['dsPattern'] as String? ?? _detectPatternKey(el);
      bool touched = false;

      if (pattern == 'CTA 버튼 (Button)') {
        if (primaryChanged) {
          el.boxStyle.backgroundColor = tokens.primaryColor;
          touched = true;
        }
        if (btnRadChanged) {
          el.boxStyle.borderRadius = tokens.buttonBorderRadius;
          touched = true;
        }
        if (padChanged) {
          el.boxStyle.padding = tokens.basePadding;
          touched = true;
        }
        if (fontChanged) {
          el.textStyle.fontFamily = tokens.fontFamily;
          touched = true;
        }
      } else if (pattern == '정보 카드 (Card)') {
        if (surfaceChanged) {
          el.boxStyle.backgroundColor = tokens.surfaceColor;
          touched = true;
        }
        if (cardRadChanged) {
          el.boxStyle.borderRadius = tokens.cardBorderRadius;
          touched = true;
        }
        if (padChanged) {
          el.boxStyle.padding = tokens.basePadding;
          touched = true;
        }
        if (fontChanged) {
          el.textStyle.fontFamily = tokens.fontFamily;
          touched = true;
        }
      } else if (pattern == '헤딩 타이틀 (Headline 18~23px)') {
        if (fontChanged) {
          el.textStyle.fontFamily = tokens.fontFamily;
          touched = true;
        }
        if (headingSizeChanged) {
          el.textStyle.fontSize = tokens.headingFontSize;
          touched = true;
        }
        if (textPrimaryChanged) {
          el.textStyle.color = tokens.textPrimaryColor;
          touched = true;
        }
      } else if (pattern == '본문 텍스트 (Body 12~14px)') {
        if (fontChanged) {
          el.textStyle.fontFamily = tokens.fontFamily;
          touched = true;
        }
        if (bodySizeChanged) {
          el.textStyle.fontSize = tokens.bodyFontSize;
          touched = true;
        }
      } else if (pattern == '상태 배지 (Badge)') {
        if (accentChanged) {
          el.boxStyle.backgroundColor = tokens.accentColor;
          touched = true;
        }
        if (fontChanged) {
          el.textStyle.fontFamily = tokens.fontFamily;
          touched = true;
        }
      } else if (el.type == ElementType.group) {
        if (gapChanged) {
          el.autoLayoutSpacing = tokens.autoLayoutSpacing;
          touched = true;
        }
        if (padChanged) {
          el.autoLayoutPadding = tokens.basePadding;
          touched = true;
        }
        if (cardRadChanged) {
          el.boxStyle.borderRadius = tokens.cardBorderRadius;
          touched = true;
        }
        if (touched) el.applyAutoLayout();
      }

      if (touched) updated++;

      for (final child in el.children) {
        applyToElement(child);
      }
    }

    for (final slide in project.slides) {
      for (final el in slide.elements) {
        applyToElement(el);
      }
    }

    int syncedFiles = 0;
    if (syncToFlutterCode) {
      syncedFiles = FlutterProjectParser.saveChangesToFlutterProject(project);
    }

    return DesignSystemApplyResult(
      updatedElementsCount: updated,
      skippedOverridesCount: skipped,
      syncedSourceFilesCount: syncedFiles,
    );
  }

  /// Create an independent Design System snapshot in `.deck_studio_history/design_system/`
  static VersionSnapshot createDesignSystemSnapshot({
    required PortfolioProject project,
    required DesignTokenSet tokens,
    String? projectRoot,
    required String label,
    String summary = '',
  }) {
    final now = DateTime.now();
    final id = 'ds_${now.millisecondsSinceEpoch}';
    final dsRoot = _getDsHistoryRoot(projectRoot);
    final dirPath = '$dsRoot/$id';
    Directory(dirPath).createSync(recursive: true);

    File('$dirPath/deck_state.json').writeAsStringSync(jsonEncode(project.toJson()));
    File('$dirPath/tokens.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(tokens.toJson()),
    );

    final snap = VersionSnapshot(
      id: id,
      timestamp: now,
      label: label,
      summary: summary,
      projectRoot: projectRoot,
      snapshotDirPath: dirPath,
      backedUpFiles: const {},
    );
    File('$dirPath/meta.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(snap.toJson()),
    );
    return snap;
  }

  /// List independent Design System history snapshots (newest first)
  static List<VersionSnapshot> listDesignSystemSnapshots({String? projectRoot}) {
    final rootDir = Directory(_getDsHistoryRoot(projectRoot));
    if (!rootDir.existsSync()) return [];

    final list = <VersionSnapshot>[];
    for (final entity in rootDir.listSync(followLinks: false)) {
      if (entity is Directory) {
        final metaFile = File('${entity.path}/meta.json');
        if (!metaFile.existsSync()) continue;
        try {
          final decoded = jsonDecode(metaFile.readAsStringSync()) as Map<String, dynamic>;
          list.add(VersionSnapshot.fromJson(decoded, entity.path.replaceAll(r'\', '/')));
        } catch (_) {}
      }
    }
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  /// Restore a previous Design System snapshot (restores both canvas state & tokens)
  static Map<String, dynamic> restoreDesignSystemSnapshot(VersionSnapshot snapshot) {
    PortfolioProject? restoredProject;
    DesignTokenSet? restoredTokens;

    final deckFile = File('${snapshot.snapshotDirPath}/deck_state.json');
    if (deckFile.existsSync()) {
      restoredProject = PortfolioProject.fromJson(
        jsonDecode(deckFile.readAsStringSync()) as Map<String, dynamic>,
      );
    }
    final tokFile = File('${snapshot.snapshotDirPath}/tokens.json');
    if (tokFile.existsSync()) {
      restoredTokens = DesignTokenSet.fromJson(
        jsonDecode(tokFile.readAsStringSync()) as Map<String, dynamic>,
      );
    }
    return {'project': restoredProject, 'tokens': restoredTokens};
  }
}
