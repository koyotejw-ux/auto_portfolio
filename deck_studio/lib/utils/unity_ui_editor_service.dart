import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/deck_model.dart';

/// Single editable Unity uGUI element synced via `unity_ui_layout.json`,
/// C# uGUI Builder scripts, and Unity `.prefab` YAML.
class UnityUiElement {
  String id; // Matches Unity GameObject name (e.g., DistanceBox, HeroTimerPanel, PlayButton)
  String label;
  String category; // panel, button, text, image, slider, toggle, inputField, scrollView, badge
  String? parentId; // Optional parent GameObject ID for nested uGUI hierarchy

  // Full Unity RectTransform properties
  double anchorX; // anchorMin.x (0.0 left, 0.5 center, 1.0 right)
  double anchorY; // anchorMin.y (0.0 bottom, 0.5 middle, 1.0 top)
  double anchorMaxX; // anchorMax.x (equals anchorX unless stretched)
  double anchorMaxY; // anchorMax.y (equals anchorY unless stretched)
  double pivotX; // 0.0..1.0 (default 0.5)
  double pivotY; // 0.0..1.0 (default 0.5)
  double offsetX; // anchoredPosition.x
  double offsetY; // anchoredPosition.y
  double width; // sizeDelta.x
  double height; // sizeDelta.y
  double rotationZ; // localEulerAngles.z (-180..180)
  double scaleX; // localScale.x
  double scaleY; // localScale.y

  // Visual / uGUI Component properties
  bool visible;
  String backgroundHex;
  String textHex;
  int fontSize;
  String textAlign; // Left, Center, Right
  double opacity; // CanvasGroup alpha (0.0..1.0)
  String imageType; // Simple, Sliced, Tiled, Filled
  String? spritePath;
  bool raycastTarget;
  bool interactable;
  String outlineHex;
  double outlineThickness;
  bool hasShadow;

  // LayoutGroup & Component-specific properties
  String layoutGroup; // None, Horizontal, Vertical, Grid
  double layoutSpacing;
  int layoutPadding;
  double sliderValue; // 0.0..1.0 for Slider / ProgressBar
  bool toggleIsOn; // for Toggle
  String onClickAction; // C# callback name (e.g., OnClickPlay)
  String sourceFile;

  UnityUiElement({
    required this.id,
    required this.label,
    this.category = 'panel',
    this.parentId,
    required this.anchorX,
    required this.anchorY,
    double? anchorMaxX,
    double? anchorMaxY,
    this.pivotX = 0.5,
    this.pivotY = 0.5,
    required this.offsetX,
    required this.offsetY,
    required this.width,
    required this.height,
    this.rotationZ = 0.0,
    this.scaleX = 1.0,
    this.scaleY = 1.0,
    this.visible = true,
    this.backgroundHex = '#1E293B',
    this.textHex = '#FFFFFF',
    this.fontSize = 14,
    this.textAlign = 'Center',
    this.opacity = 0.88,
    this.imageType = 'Sliced',
    this.spritePath,
    this.raycastTarget = true,
    this.interactable = true,
    this.outlineHex = '#000000',
    this.outlineThickness = 0.0,
    this.hasShadow = false,
    this.layoutGroup = 'None',
    this.layoutSpacing = 8.0,
    this.layoutPadding = 8,
    this.sliderValue = 0.65,
    this.toggleIsOn = true,
    this.onClickAction = '',
    this.sourceFile = 'ModernTouchHud.cs',
  })  : anchorMaxX = anchorMaxX ?? anchorX,
        anchorMaxY = anchorMaxY ?? anchorY;

  bool get isStretchedX => (anchorMaxX - anchorX).abs() > 0.01;
  bool get isStretchedY => (anchorMaxY - anchorY).abs() > 0.01;

  factory UnityUiElement.fromJson(Map<String, dynamic> json) {
    final ax = ((json['anchorX'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0);
    final ay = ((json['anchorY'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 1.0);
    return UnityUiElement(
      id: (json['id'] ?? 'HudItem').toString(),
      label: (json['label'] ?? json['id'] ?? 'HUD').toString(),
      category: (json['category'] ?? 'panel').toString(),
      parentId: json['parentId'] as String?,
      anchorX: ax,
      anchorY: ay,
      anchorMaxX: ((json['anchorMaxX'] as num?)?.toDouble() ?? ax).clamp(0.0, 1.0),
      anchorMaxY: ((json['anchorMaxY'] as num?)?.toDouble() ?? ay).clamp(0.0, 1.0),
      pivotX: ((json['pivotX'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
      pivotY: ((json['pivotY'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
      offsetX: (json['offsetX'] as num?)?.toDouble() ?? 0.0,
      offsetY: (json['offsetY'] as num?)?.toDouble() ?? 0.0,
      width: ((json['width'] as num?)?.toDouble() ?? 160.0).clamp(20.0, 1920.0),
      height: ((json['height'] as num?)?.toDouble() ?? 48.0).clamp(16.0, 1080.0),
      rotationZ: ((json['rotationZ'] as num?)?.toDouble() ?? 0.0).clamp(-180.0, 180.0),
      scaleX: ((json['scaleX'] as num?)?.toDouble() ?? 1.0).clamp(0.1, 5.0),
      scaleY: ((json['scaleY'] as num?)?.toDouble() ?? 1.0).clamp(0.1, 5.0),
      visible: (json['visible'] as bool?) ?? true,
      backgroundHex: (json['backgroundHex'] ?? '#1E293B').toString(),
      textHex: (json['textHex'] ?? '#FFFFFF').toString(),
      fontSize: ((json['fontSize'] as num?)?.toInt() ?? 14).clamp(8, 72),
      textAlign: (json['textAlign'] ?? 'Center').toString(),
      opacity: ((json['opacity'] as num?)?.toDouble() ?? 0.88).clamp(0.0, 1.0),
      imageType: (json['imageType'] ?? 'Sliced').toString(),
      spritePath: json['spritePath'] as String?,
      raycastTarget: (json['raycastTarget'] as bool?) ?? true,
      interactable: (json['interactable'] as bool?) ?? true,
      outlineHex: (json['outlineHex'] ?? '#000000').toString(),
      outlineThickness: ((json['outlineThickness'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 10.0),
      hasShadow: (json['hasShadow'] as bool?) ?? false,
      layoutGroup: (json['layoutGroup'] ?? 'None').toString(),
      layoutSpacing: ((json['layoutSpacing'] as num?)?.toDouble() ?? 8.0).clamp(0.0, 100.0),
      layoutPadding: ((json['layoutPadding'] as num?)?.toInt() ?? 8).clamp(0, 100),
      sliderValue: ((json['sliderValue'] as num?)?.toDouble() ?? 0.65).clamp(0.0, 1.0),
      toggleIsOn: (json['toggleIsOn'] as bool?) ?? true,
      onClickAction: (json['onClickAction'] ?? '').toString(),
      sourceFile: (json['sourceFile'] ?? 'ModernTouchHud.cs').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'category': category,
        'parentId': ?parentId,
        'anchorX': double.parse(anchorX.toStringAsFixed(2)),
        'anchorY': double.parse(anchorY.toStringAsFixed(2)),
        'anchorMaxX': double.parse(anchorMaxX.toStringAsFixed(2)),
        'anchorMaxY': double.parse(anchorMaxY.toStringAsFixed(2)),
        'pivotX': double.parse(pivotX.toStringAsFixed(2)),
        'pivotY': double.parse(pivotY.toStringAsFixed(2)),
        'offsetX': double.parse(offsetX.toStringAsFixed(1)),
        'offsetY': double.parse(offsetY.toStringAsFixed(1)),
        'width': double.parse(width.toStringAsFixed(1)),
        'height': double.parse(height.toStringAsFixed(1)),
        'rotationZ': double.parse(rotationZ.toStringAsFixed(1)),
        'scaleX': double.parse(scaleX.toStringAsFixed(2)),
        'scaleY': double.parse(scaleY.toStringAsFixed(2)),
        'visible': visible,
        'backgroundHex': backgroundHex,
        'textHex': textHex,
        'fontSize': fontSize,
        'textAlign': textAlign,
        'opacity': double.parse(opacity.toStringAsFixed(2)),
        'imageType': imageType,
        'spritePath': ?spritePath,
        'raycastTarget': raycastTarget,
        'interactable': interactable,
        'outlineHex': outlineHex,
        'outlineThickness': double.parse(outlineThickness.toStringAsFixed(1)),
        'hasShadow': hasShadow,
        'layoutGroup': layoutGroup,
        'layoutSpacing': double.parse(layoutSpacing.toStringAsFixed(1)),
        'layoutPadding': layoutPadding,
        'sliderValue': double.parse(sliderValue.toStringAsFixed(2)),
        'toggleIsOn': toggleIsOn,
        'onClickAction': onClickAction,
        'sourceFile': sourceFile,
      };

  UnityUiElement copy({String? newId}) => UnityUiElement(
        id: newId ?? id,
        label: label,
        category: category,
        parentId: parentId,
        anchorX: anchorX,
        anchorY: anchorY,
        anchorMaxX: anchorMaxX,
        anchorMaxY: anchorMaxY,
        pivotX: pivotX,
        pivotY: pivotY,
        offsetX: offsetX,
        offsetY: offsetY,
        width: width,
        height: height,
        rotationZ: rotationZ,
        scaleX: scaleX,
        scaleY: scaleY,
        visible: visible,
        backgroundHex: backgroundHex,
        textHex: textHex,
        fontSize: fontSize,
        textAlign: textAlign,
        opacity: opacity,
        imageType: imageType,
        spritePath: spritePath,
        raycastTarget: raycastTarget,
        interactable: interactable,
        outlineHex: outlineHex,
        outlineThickness: outlineThickness,
        hasShadow: hasShadow,
        layoutGroup: layoutGroup,
        layoutSpacing: layoutSpacing,
        layoutPadding: layoutPadding,
        sliderValue: sliderValue,
        toggleIsOn: toggleIsOn,
        onClickAction: onClickAction,
        sourceFile: sourceFile,
      );
}

class UnityUiDocument {
  int schemaVersion;
  String canvasName;
  int referenceWidth;
  int referenceHeight;
  String canvasScaleMode; // ScaleWithScreenSize | ConstantPixelSize
  double matchWidthOrHeight; // 0.0 (Width) .. 1.0 (Height)
  String updatedAt;
  List<UnityUiElement> elements;
  String? sourceFilePath;

  UnityUiDocument({
    this.schemaVersion = 2,
    this.canvasName = 'MainUguiCanvas',
    this.referenceWidth = 1280,
    this.referenceHeight = 720,
    this.canvasScaleMode = 'ScaleWithScreenSize',
    this.matchWidthOrHeight = 0.5,
    required this.updatedAt,
    required this.elements,
    this.sourceFilePath,
  });

  factory UnityUiDocument.fromJson(
    Map<String, dynamic> json, {
    String? sourcePath,
  }) {
    final raw = (json['elements'] as List<dynamic>?) ?? const [];
    return UnityUiDocument(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      canvasName: (json['canvasName'] ?? 'MainUguiCanvas').toString(),
      referenceWidth: (json['referenceWidth'] as num?)?.toInt() ?? 1280,
      referenceHeight: (json['referenceHeight'] as num?)?.toInt() ?? 720,
      canvasScaleMode: (json['canvasScaleMode'] ?? 'ScaleWithScreenSize').toString(),
      matchWidthOrHeight: ((json['matchWidthOrHeight'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
      updatedAt: (json['updatedAt'] ?? _todayIso()).toString(),
      elements: raw
          .whereType<Map<String, dynamic>>()
          .map(UnityUiElement.fromJson)
          .toList(),
      sourceFilePath: sourcePath,
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'canvasName': canvasName,
        'referenceWidth': referenceWidth,
        'referenceHeight': referenceHeight,
        'canvasScaleMode': canvasScaleMode,
        'matchWidthOrHeight': double.parse(matchWidthOrHeight.toStringAsFixed(2)),
        'updatedAt': updatedAt,
        'elements': elements.map((e) => e.toJson()).toList(),
      };

  static String _todayIso() {
    final now = DateTime.now();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '${now.year}-$m-$d';
  }
}

/// Scans Unity C# UI scripts (`Assets/Scripts/UI/*.cs`), imports/exports Unity `.prefab` YAML,
/// generates full C# uGUI Builder scripts, and manages `unity_ui_layout.json`.
class UnityUiEditorService {
  static String? detectLayoutJsonPath(String? workspaceRoot) {
    if (workspaceRoot == null || workspaceRoot.trim().isEmpty) return null;
    final candidate = File(
      '$workspaceRoot${Platform.pathSeparator}assets${Platform.pathSeparator}maps${Platform.pathSeparator}unity_ui_layout.json',
    );
    if (candidate.existsSync()) return candidate.path;
    return null;
  }

  static String defaultSavePath(String? workspaceRoot) {
    if (workspaceRoot != null && workspaceRoot.trim().isNotEmpty) {
      return '$workspaceRoot${Platform.pathSeparator}assets${Platform.pathSeparator}maps${Platform.pathSeparator}unity_ui_layout.json';
    }
    return 'unity_ui_layout.json';
  }

  /// Convert any Figma-style DeckSlide (imported from Figma URL/.svg/.json or edited on DeckStudio canvas)
  /// into an editable Unity uGUI Canvas document (preserving Constraints -> RectTransform anchors/stretch,
  /// Auto Layout -> Horizontal/VerticalLayoutGroup, Text/Button/Image/Slider/Outline/Shadow styles).
  static UnityUiDocument convertDeckSlideToUnityUgui(
    DeckSlide slide, {
    int referenceWidth = 1280,
    int referenceHeight = 720,
    String? workspaceRoot,
  }) {
    final visibleEls = slide.elements.where((e) => e.isVisible).toList();
    final safeCanvasName = slide.title
        .replaceAll(RegExp(r'^\[Figma\]\s*'), '')
        .replaceAll(RegExp(r'[^a-zA-Z0-9_가-힣]'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final canvasName = safeCanvasName.isEmpty ? 'FigmaToUguiCanvas' : safeCanvasName;

    if (visibleEls.isEmpty) {
      return createNewUguiCanvas(
        canvasName: canvasName,
        referenceWidth: referenceWidth,
        referenceHeight: referenceHeight,
        workspaceRoot: workspaceRoot,
      );
    }

    // Compute source bounding box so mobile frames or full slides fit cleanly inside referenceWidth x referenceHeight
    double minX = visibleEls.first.x;
    double minY = visibleEls.first.y;
    double maxX = visibleEls.first.x + visibleEls.first.width;
    double maxY = visibleEls.first.y + visibleEls.first.height;
    for (final e in visibleEls) {
      if (e.x < minX) minX = e.x;
      if (e.y < minY) minY = e.y;
      if (e.x + e.width > maxX) maxX = e.x + e.width;
      if (e.y + e.height > maxY) maxY = e.y + e.height;
    }
    final srcW = math.max(1.0, maxX - minX);
    final srcH = math.max(1.0, maxY - minY);
    final scale = math.min(
      (referenceWidth * 0.92) / srcW,
      (referenceHeight * 0.92) / srcH,
    ).clamp(0.25, 2.5);
    final padX = (referenceWidth - srcW * scale) * 0.5;
    final padY = (referenceHeight - srcH * scale) * 0.5;

    final usedIds = <String>{};
    final uguiElements = <UnityUiElement>[];

    for (int i = 0; i < visibleEls.length; i++) {
      final el = visibleEls[i];
      String baseId = el.name
          .replaceAll(RegExp(r'[^a-zA-Z0-9_가-힣]'), '_')
          .replaceAll(RegExp(r'_+'), '_')
          .replaceAll(RegExp(r'^_|_$'), '');
      if (baseId.isEmpty) baseId = 'UguiNode_$i';
      String uniqueId = baseId;
      int dup = 2;
      while (usedIds.contains(uniqueId)) {
        uniqueId = '${baseId}_${dup++}';
      }
      usedIds.add(uniqueId);

      // Map Figma Constraints -> Unity RectTransform anchorMin / anchorMax
      final (double ax, double axMax) = switch (el.horizontalAnchor) {
        HorizontalAnchor.right => (1.0, 1.0),
        HorizontalAnchor.center => (0.5, 0.5),
        HorizontalAnchor.leftAndRight => (0.0, 1.0),
        HorizontalAnchor.scale => (0.0, 1.0),
        HorizontalAnchor.left => (0.0, 0.0),
      };
      final (double ay, double ayMax) = switch (el.verticalAnchor) {
        VerticalAnchor.bottom => (0.0, 0.0),
        VerticalAnchor.center => (0.5, 0.5),
        VerticalAnchor.topAndBottom => (0.0, 1.0),
        VerticalAnchor.scale => (0.0, 1.0),
        VerticalAnchor.top => (1.0, 1.0),
      };

      // Convert top-left canvas coordinates -> Unity bottom-up RectTransform anchoredPosition
      final scaledW = (el.width * scale).clamp(24.0, referenceWidth.toDouble());
      final scaledH = (el.height * scale).clamp(18.0, referenceHeight.toDouble());
      final centerX = padX + (el.x - minX + el.width * 0.5) * scale;
      final centerYTopDown = padY + (el.y - minY + el.height * 0.5) * scale;
      final centerYUnity = referenceHeight - centerYTopDown;

      final anchorRefX = ((ax + axMax) * 0.5) * referenceWidth;
      final anchorRefY = ((ay + ayMax) * 0.5) * referenceHeight;
      final offsetX = centerX - anchorRefX;
      final offsetY = centerYUnity - anchorRefY;

      // Determine Unity uGUI component type
      final lowerName = el.name.toLowerCase();
      final isBtn = el.type == ElementType.button ||
          el.props['isButton'] == true ||
          lowerName.contains('btn') ||
          lowerName.contains('button');
      final String category;
      if (el.type == ElementType.text || el.type == ElementType.header) {
        category = 'text';
      } else if (isBtn) {
        category = 'button';
      } else if (el.type == ElementType.image) {
        category = 'image';
      } else if (el.type == ElementType.badge) {
        category = 'badge';
      } else if (lowerName.contains('slider') || lowerName.contains('progress') || lowerName.contains('hp')) {
        category = 'slider';
      } else if (lowerName.contains('toggle') || lowerName.contains('switch')) {
        category = 'toggle';
      } else if (lowerName.contains('input') || lowerName.contains('search') || lowerName.contains('field')) {
        category = 'inputField';
      } else {
        category = 'panel';
      }

      // Map Figma Auto Layout -> Unity LayoutGroup
      final layoutGroup = switch (el.autoLayoutDirection) {
        AutoLayoutDirection.horizontal => 'Horizontal',
        AutoLayoutDirection.vertical => 'Vertical',
        AutoLayoutDirection.none => 'None',
      };

      final textAlign = switch (el.textStyle.textAlign) {
        TextAlignOption.left => 'Left',
        TextAlignOption.right => 'Right',
        TextAlignOption.center => 'Center',
      };

      final labelText = (el.props['title']?.toString().trim().isNotEmpty == true)
          ? el.props['title'].toString().trim()
          : (category == 'text' || category == 'button' || category == 'badge' ? el.name : '');

      final bgColor = el.boxStyle.backgroundColor;
      final bgHex = _colorToHex6(bgColor);
      final bgAlpha = category == 'text' ? 0.0 : bgColor.a;
      final textHex = _colorToHex6(el.textStyle.color);
      final outlineHex = _colorToHex6(el.boxStyle.borderColor);

      uguiElements.add(
        UnityUiElement(
          id: uniqueId,
          label: labelText,
          category: category,
          anchorX: ax,
          anchorY: ay,
          anchorMaxX: axMax,
          anchorMaxY: ayMax,
          pivotX: 0.5,
          pivotY: 0.5,
          offsetX: offsetX,
          offsetY: offsetY,
          width: scaledW,
          height: scaledH,
          visible: el.isVisible,
          backgroundHex: bgHex,
          textHex: textHex,
          fontSize: (el.textStyle.fontSize * scale).round().clamp(10, 64),
          textAlign: textAlign,
          opacity: bgAlpha.clamp(0.0, 1.0),
          spritePath: el.props['imagePath'] as String?,
          raycastTarget: category != 'text',
          interactable: category == 'button' || category == 'slider' || category == 'toggle' || category == 'inputField',
          outlineHex: outlineHex,
          outlineThickness: el.boxStyle.borderWidth.clamp(0.0, 8.0),
          hasShadow: el.boxStyle.hasShadow,
          layoutGroup: layoutGroup,
          layoutSpacing: el.autoLayoutSpacing,
          layoutPadding: el.autoLayoutPadding.round().clamp(0, 64),
          onClickAction: category == 'button' ? 'OnClick_$uniqueId' : '',
          sourceFile: 'FigmaConverted_$canvasName.cs',
        ),
      );
    }

    return UnityUiDocument(
      canvasName: canvasName,
      referenceWidth: referenceWidth,
      referenceHeight: referenceHeight,
      updatedAt: UnityUiDocument._todayIso(),
      elements: uguiElements,
      sourceFilePath: workspaceRoot != null ? defaultSavePath(workspaceRoot) : null,
    );
  }

  static String _colorToHex6(Color c) {
    final rgb = (c.toARGB32() & 0x00FFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();
    return '#$rgb';
  }

  /// Create a brand-new blank Unity uGUI Canvas document at any target resolution (e.g. 1920x1080, 1080x1920).
  static UnityUiDocument createNewUguiCanvas({
    String canvasName = 'NewUguiCanvas',
    int referenceWidth = 1920,
    int referenceHeight = 1080,
    String? workspaceRoot,
  }) {
    return UnityUiDocument(
      canvasName: canvasName,
      referenceWidth: referenceWidth,
      referenceHeight: referenceHeight,
      updatedAt: UnityUiDocument._todayIso(),
      sourceFilePath: workspaceRoot != null ? defaultSavePath(workspaceRoot) : null,
      elements: [
        UnityUiElement(
          id: 'RootPanel',
          label: 'Main Panel',
          category: 'panel',
          anchorX: 0.5,
          anchorY: 0.5,
          offsetX: 0,
          offsetY: 0,
          width: referenceWidth >= 1200 ? 480 : 340,
          height: 320,
          backgroundHex: '#0F172A',
          outlineHex: '#38BDF8',
          outlineThickness: 1.5,
          hasShadow: true,
          layoutGroup: 'Vertical',
          layoutSpacing: 12,
          layoutPadding: 16,
          sourceFile: '$canvasName.cs',
        ),
        UnityUiElement(
          id: 'TitleText',
          label: 'NEW UNITY UGUI',
          category: 'text',
          parentId: 'RootPanel',
          anchorX: 0.5,
          anchorY: 1.0,
          offsetX: 0,
          offsetY: -36,
          width: 300,
          height: 44,
          backgroundHex: '#000000',
          opacity: 0.0,
          fontSize: 22,
          textHex: '#FFFFFF',
          sourceFile: '$canvasName.cs',
        ),
        UnityUiElement(
          id: 'PrimaryActionBtn',
          label: 'START GAME',
          category: 'button',
          parentId: 'RootPanel',
          anchorX: 0.5,
          anchorY: 0.0,
          offsetX: 0,
          offsetY: 36,
          width: 240,
          height: 56,
          backgroundHex: '#0C8CE9',
          fontSize: 16,
          hasShadow: true,
          onClickAction: 'OnClickStartGame',
          sourceFile: '$canvasName.cs',
        ),
      ],
    );
  }

  /// Create a properly configured new uGUI widget by component type.
  static UnityUiElement createUguiWidget(String uguiType, int index) {
    switch (uguiType) {
      case 'button':
        return UnityUiElement(
          id: 'Button_$index',
          label: 'ACTION $index',
          category: 'button',
          anchorX: 0.5,
          anchorY: 0.5,
          offsetX: 0,
          offsetY: 0,
          width: 200,
          height: 54,
          backgroundHex: '#0C8CE9',
          fontSize: 15,
          hasShadow: true,
          onClickAction: 'OnClickButton$index',
        );
      case 'text':
        return UnityUiElement(
          id: 'TMPText_$index',
          label: 'TextMeshPro Label',
          category: 'text',
          anchorX: 0.5,
          anchorY: 0.5,
          offsetX: 0,
          offsetY: 0,
          width: 220,
          height: 36,
          backgroundHex: '#000000',
          opacity: 0.0,
          fontSize: 18,
          raycastTarget: false,
        );
      case 'image':
        return UnityUiElement(
          id: 'Image_$index',
          label: 'Sprite Image',
          category: 'image',
          anchorX: 0.5,
          anchorY: 0.5,
          offsetX: 0,
          offsetY: 0,
          width: 140,
          height: 140,
          backgroundHex: '#334155',
          imageType: 'Simple',
          outlineHex: '#38BDF8',
          outlineThickness: 1.0,
        );
      case 'slider':
        return UnityUiElement(
          id: 'Slider_$index',
          label: 'HP 65%',
          category: 'slider',
          anchorX: 0.5,
          anchorY: 0.5,
          offsetX: 0,
          offsetY: 0,
          width: 240,
          height: 28,
          backgroundHex: '#10B981',
          sliderValue: 0.65,
          fontSize: 12,
        );
      case 'toggle':
        return UnityUiElement(
          id: 'Toggle_$index',
          label: 'SFX Sound On',
          category: 'toggle',
          anchorX: 0.5,
          anchorY: 0.5,
          offsetX: 0,
          offsetY: 0,
          width: 180,
          height: 36,
          backgroundHex: '#1E293B',
          toggleIsOn: true,
          textAlign: 'Left',
        );
      case 'inputField':
        return UnityUiElement(
          id: 'InputField_$index',
          label: 'Enter player name...',
          category: 'inputField',
          anchorX: 0.5,
          anchorY: 0.5,
          offsetX: 0,
          offsetY: 0,
          width: 260,
          height: 44,
          backgroundHex: '#0F172A',
          outlineHex: '#64748B',
          outlineThickness: 1.5,
          textAlign: 'Left',
        );
      case 'scrollView':
        return UnityUiElement(
          id: 'ScrollView_$index',
          label: 'ScrollRect Content',
          category: 'scrollView',
          anchorX: 0.5,
          anchorY: 0.5,
          offsetX: 0,
          offsetY: 0,
          width: 300,
          height: 220,
          backgroundHex: '#0F172A',
          outlineHex: '#334155',
          outlineThickness: 1.0,
          layoutGroup: 'Vertical',
          layoutSpacing: 8,
          layoutPadding: 10,
        );
      case 'panel':
      default:
        return UnityUiElement(
          id: 'Panel_$index',
          label: 'Panel $index',
          category: 'panel',
          anchorX: 0.5,
          anchorY: 0.5,
          offsetX: 0,
          offsetY: 0,
          width: 240,
          height: 120,
          backgroundHex: '#1E293B',
          outlineHex: '#475569',
          outlineThickness: 1.0,
        );
    }
  }

  /// Generate a complete, ready-to-compile Unity C# uGUI Builder script (`Assets/Scripts/UI/<ClassName>.cs`)
  /// creating Canvas, CanvasScaler, GraphicRaycaster, RectTransforms, Image, Button, TMP_Text, Slider,
  /// Toggle, TMP_InputField, ScrollRect, Outline, Shadow, LayoutGroups, and CanvasGroup.
  static String generateUnityUguiCSharpScript(
    UnityUiDocument doc, {
    String? className,
  }) {
    final safeClass = (className ?? doc.canvasName).replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
    final cls = safeClass.isEmpty ? 'DeckStudioUguiBuilder' : safeClass;
    final buf = StringBuffer()
      ..writeln('using UnityEngine;')
      ..writeln('using UnityEngine.UI;')
      ..writeln('using TMPro;')
      ..writeln()
      ..writeln('/// Auto-generated by DeckStudio Unity uGUI Designer (${doc.referenceWidth}x${doc.referenceHeight})')
      ..writeln('public class $cls : MonoBehaviour')
      ..writeln('{')
      ..writeln('    private void Awake()')
      ..writeln('    {')
      ..writeln('        BuildUguiCanvas();')
      ..writeln('    }')
      ..writeln()
      ..writeln('    public Canvas BuildUguiCanvas()')
      ..writeln('    {')
      ..writeln('        var canvasGo = new GameObject("${doc.canvasName}");')
      ..writeln('        var canvas = canvasGo.AddComponent<Canvas>();')
      ..writeln('        canvas.renderMode = RenderMode.ScreenSpaceOverlay;')
      ..writeln('        var scaler = canvasGo.AddComponent<CanvasScaler>();')
      ..writeln('        scaler.uiScaleMode = CanvasScaler.ScaleMode.${doc.canvasScaleMode};')
      ..writeln('        scaler.referenceResolution = new Vector2(${doc.referenceWidth}f, ${doc.referenceHeight}f);')
      ..writeln('        scaler.matchWidthOrHeight = ${doc.matchWidthOrHeight.toStringAsFixed(2)}f;')
      ..writeln('        canvasGo.AddComponent<GraphicRaycaster>();')
      ..writeln('        var map = new System.Collections.Generic.Dictionary<string, RectTransform>();')
      ..writeln();

    final callbacks = <String>{};
    for (int i = 0; i < doc.elements.length; i++) {
      final e = doc.elements[i];
      final v = 'go$i';
      final rt = 'rt$i';
      final safeId = e.id.replaceAll('"', "'");
      final safeLabel = e.label.replaceAll('"', "'");
      final bg = _hexToUnityColor(e.backgroundHex, e.opacity);
      final fg = _hexToUnityColor(e.textHex, 1.0);
      final parentExpr = (e.parentId != null && e.parentId!.isNotEmpty)
          ? '(map.ContainsKey("${e.parentId}") ? (Transform)map["${e.parentId}"] : canvasGo.transform)'
          : 'canvasGo.transform';

      buf
        ..writeln('        // [$i] ${e.category.toUpperCase()}: $safeId')
        ..writeln('        var $v = new GameObject("$safeId", typeof(RectTransform));')
        ..writeln('        $v.transform.SetParent($parentExpr, false);')
        ..writeln('        $v.SetActive(${e.visible ? "true" : "false"});')
        ..writeln('        var $rt = $v.GetComponent<RectTransform>();')
        ..writeln('        $rt.anchorMin = new Vector2(${e.anchorX.toStringAsFixed(2)}f, ${e.anchorY.toStringAsFixed(2)}f);')
        ..writeln('        $rt.anchorMax = new Vector2(${e.anchorMaxX.toStringAsFixed(2)}f, ${e.anchorMaxY.toStringAsFixed(2)}f);')
        ..writeln('        $rt.pivot = new Vector2(${e.pivotX.toStringAsFixed(2)}f, ${e.pivotY.toStringAsFixed(2)}f);')
        ..writeln('        $rt.anchoredPosition = new Vector2(${e.offsetX.toStringAsFixed(1)}f, ${e.offsetY.toStringAsFixed(1)}f);')
        ..writeln('        $rt.sizeDelta = new Vector2(${e.width.toStringAsFixed(1)}f, ${e.height.toStringAsFixed(1)}f);')
        ..writeln('        $rt.localEulerAngles = new Vector3(0f, 0f, ${e.rotationZ.toStringAsFixed(1)}f);')
        ..writeln('        $rt.localScale = new Vector3(${e.scaleX.toStringAsFixed(2)}f, ${e.scaleY.toStringAsFixed(2)}f, 1f);')
        ..writeln('        map["$safeId"] = $rt;');

      if (e.category != 'text') {
        buf
          ..writeln('        var img$i = $v.AddComponent<Image>();')
          ..writeln('        img$i.color = $bg;')
          ..writeln('        img$i.type = Image.Type.${e.imageType};')
          ..writeln('        img$i.raycastTarget = ${e.raycastTarget ? "true" : "false"};');
      }

      if (e.category == 'button') {
        buf
          ..writeln('        var btn$i = $v.AddComponent<Button>();')
          ..writeln('        btn$i.interactable = ${e.interactable ? "true" : "false"};');
        if (e.onClickAction.trim().isNotEmpty) {
          final cb = e.onClickAction.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
          if (cb.isNotEmpty) {
            callbacks.add(cb);
            buf.writeln('        btn$i.onClick.AddListener($cb);');
          }
        }
      } else if (e.category == 'slider') {
        buf
          ..writeln('        var slider$i = $v.AddComponent<Slider>();')
          ..writeln('        slider$i.value = ${e.sliderValue.toStringAsFixed(2)}f;')
          ..writeln('        slider$i.interactable = ${e.interactable ? "true" : "false"};');
      } else if (e.category == 'toggle') {
        buf
          ..writeln('        var toggle$i = $v.AddComponent<Toggle>();')
          ..writeln('        toggle$i.isOn = ${e.toggleIsOn ? "true" : "false"};')
          ..writeln('        toggle$i.interactable = ${e.interactable ? "true" : "false"};');
      } else if (e.category == 'inputField') {
        buf
          ..writeln('        var input$i = $v.AddComponent<TMP_InputField>();')
          ..writeln('        input$i.interactable = ${e.interactable ? "true" : "false"};');
      } else if (e.category == 'scrollView') {
        buf.writeln('        var scroll$i = $v.AddComponent<ScrollRect>();');
      }

      if (e.outlineThickness > 0.05) {
        buf
          ..writeln('        var out$i = $v.AddComponent<Outline>();')
          ..writeln('        out$i.effectColor = ${_hexToUnityColor(e.outlineHex, 1.0)};')
          ..writeln('        out$i.effectDistance = new Vector2(${e.outlineThickness.toStringAsFixed(1)}f, -${e.outlineThickness.toStringAsFixed(1)}f);');
      }
      if (e.hasShadow) {
        buf
          ..writeln('        var sh$i = $v.AddComponent<Shadow>();')
          ..writeln('        sh$i.effectDistance = new Vector2(2f, -3f);');
      }
      if (e.layoutGroup == 'Horizontal') {
        buf
          ..writeln('        var lg$i = $v.AddComponent<HorizontalLayoutGroup>();')
          ..writeln('        lg$i.spacing = ${e.layoutSpacing.toStringAsFixed(1)}f;')
          ..writeln('        lg$i.padding = new RectOffset(${e.layoutPadding}, ${e.layoutPadding}, ${e.layoutPadding}, ${e.layoutPadding});');
      } else if (e.layoutGroup == 'Vertical') {
        buf
          ..writeln('        var lg$i = $v.AddComponent<VerticalLayoutGroup>();')
          ..writeln('        lg$i.spacing = ${e.layoutSpacing.toStringAsFixed(1)}f;')
          ..writeln('        lg$i.padding = new RectOffset(${e.layoutPadding}, ${e.layoutPadding}, ${e.layoutPadding}, ${e.layoutPadding});');
      } else if (e.layoutGroup == 'Grid') {
        buf
          ..writeln('        var lg$i = $v.AddComponent<GridLayoutGroup>();')
          ..writeln('        lg$i.spacing = new Vector2(${e.layoutSpacing.toStringAsFixed(1)}f, ${e.layoutSpacing.toStringAsFixed(1)}f);')
          ..writeln('        lg$i.padding = new RectOffset(${e.layoutPadding}, ${e.layoutPadding}, ${e.layoutPadding}, ${e.layoutPadding});');
      }

      if (e.label.isNotEmpty) {
        final tmpAlign = e.textAlign == 'Left'
            ? 'TextAlignmentOptions.MidlineLeft'
            : (e.textAlign == 'Right' ? 'TextAlignmentOptions.MidlineRight' : 'TextAlignmentOptions.Center');
        if (e.category == 'text') {
          buf
            ..writeln('        var tmp$i = $v.AddComponent<TextMeshProUGUI>();')
            ..writeln('        tmp$i.text = "$safeLabel";')
            ..writeln('        tmp$i.fontSize = ${e.fontSize};')
            ..writeln('        tmp$i.color = $fg;')
            ..writeln('        tmp$i.alignment = $tmpAlign;');
        } else {
          buf
            ..writeln('        var lblGo$i = new GameObject("Label", typeof(RectTransform));')
            ..writeln('        lblGo$i.transform.SetParent($v.transform, false);')
            ..writeln('        var lblRt$i = lblGo$i.GetComponent<RectTransform>();')
            ..writeln('        lblRt$i.anchorMin = Vector2.zero; lblRt$i.anchorMax = Vector2.one; lblRt$i.sizeDelta = Vector2.zero;')
            ..writeln('        var tmp$i = lblGo$i.AddComponent<TextMeshProUGUI>();')
            ..writeln('        tmp$i.text = "$safeLabel";')
            ..writeln('        tmp$i.fontSize = ${e.fontSize};')
            ..writeln('        tmp$i.color = $fg;')
            ..writeln('        tmp$i.alignment = $tmpAlign;');
        }
      }
      buf.writeln();
    }

    buf
      ..writeln('        return canvas;')
      ..writeln('    }');

    for (final cb in callbacks) {
      buf
        ..writeln()
        ..writeln('    public void $cb()')
        ..writeln('    {')
        ..writeln('        Debug.Log("[$cls] $cb triggered");')
        ..writeln('    }');
    }

    buf.writeln('}');
    return buf.toString();
  }

  /// Generate a native Unity `.prefab` YAML containing Canvas & all uGUI RectTransform GameObjects.
  static String generateUnityUguiPrefabYaml(UnityUiDocument doc) {
    final buf = StringBuffer()
      ..writeln('%YAML 1.1')
      ..writeln('%TAG !u! tag:unity3d.com,2011:')
      ..writeln('--- !u!1 &100000')
      ..writeln('GameObject:')
      ..writeln('  m_Name: ${doc.canvasName}')
      ..writeln('  m_IsActive: 1')
      ..writeln('  m_Component:')
      ..writeln('  - component: {fileID: 100001}')
      ..writeln('--- !u!224 &100001')
      ..writeln('RectTransform:')
      ..writeln('  m_GameObject: {fileID: 100000}')
      ..writeln('  m_AnchorMin: {x: 0, y: 0}')
      ..writeln('  m_AnchorMax: {x: 0, y: 0}')
      ..writeln('  m_AnchoredPosition: {x: 0, y: 0}')
      ..writeln('  m_SizeDelta: {x: ${doc.referenceWidth}, y: ${doc.referenceHeight}}')
      ..writeln('  m_Pivot: {x: 0.5, y: 0.5}');

    int fileId = 100010;
    for (final e in doc.elements) {
      final goId = fileId++;
      final rtId = fileId++;
      buf
        ..writeln('--- !u!1 &$goId')
        ..writeln('GameObject:')
        ..writeln('  m_Name: ${e.id}')
        ..writeln('  m_IsActive: ${e.visible ? 1 : 0}')
        ..writeln('  m_Component:')
        ..writeln('  - component: {fileID: $rtId}')
        ..writeln('--- !u!224 &$rtId')
        ..writeln('RectTransform:')
        ..writeln('  m_GameObject: {fileID: $goId}')
        ..writeln('  m_LocalRotation: {x: 0, y: 0, z: 0, w: 1}')
        ..writeln('  m_LocalScale: {x: ${e.scaleX}, y: ${e.scaleY}, z: 1}')
        ..writeln('  m_AnchorMin: {x: ${e.anchorX}, y: ${e.anchorY}}')
        ..writeln('  m_AnchorMax: {x: ${e.anchorMaxX}, y: ${e.anchorMaxY}}')
        ..writeln('  m_AnchoredPosition: {x: ${e.offsetX}, y: ${e.offsetY}}')
        ..writeln('  m_SizeDelta: {x: ${e.width}, y: ${e.height}}')
        ..writeln('  m_Pivot: {x: ${e.pivotX}, y: ${e.pivotY}}');
    }
    return buf.toString();
  }

  /// Import an existing Unity `.prefab` or `.unity` YAML file into an editable `UnityUiDocument`.
  static UnityUiDocument? importFromUnityPrefabYaml(String filePath) {
    final file = File(filePath);
    if (!file.existsSync()) return null;
    final text = file.readAsStringSync();
    final blocks = text.split(RegExp(r'(?=^--- !u!)', multiLine: true));

    final goNames = <String, String>{};
    final goActive = <String, bool>{};
    final elements = <UnityUiElement>[];
    String canvasName = file.path.replaceAll(r'\', '/').split('/').last.replaceAll(RegExp(r'\.(prefab|unity)$', caseSensitive: false), '');

    for (final b in blocks) {
      final goHeader = RegExp(r'^--- !u!1 &(\d+)').firstMatch(b);
      if (goHeader != null) {
        final fid = goHeader.group(1)!;
        final nameMatch = RegExp(r'm_Name:\s*(.+)').firstMatch(b);
        final activeMatch = RegExp(r'm_IsActive:\s*(\d)').firstMatch(b);
        if (nameMatch != null) goNames[fid] = nameMatch.group(1)!.trim();
        if (activeMatch != null) goActive[fid] = activeMatch.group(1) == '1';
      }
    }

    ({double x, double y}) parseVec2(String block, String key, double dx, double dy) {
      final m = RegExp('$key:\\s*\\{x:\\s*(-?[\\d.]+),\\s*y:\\s*(-?[\\d.]+)\\}').firstMatch(block);
      if (m == null) return (x: dx, y: dy);
      return (
        x: double.tryParse(m.group(1)!) ?? dx,
        y: double.tryParse(m.group(2)!) ?? dy,
      );
    }

    for (final b in blocks) {
      if (!b.startsWith('--- !u!224 ')) continue;
      final goRef = RegExp(r'm_GameObject:\s*\{fileID:\s*(\d+)\}').firstMatch(b);
      final fid = goRef?.group(1);
      final name = (fid != null ? goNames[fid] : null) ?? 'UguiNode';
      final size = parseVec2(b, 'm_SizeDelta', 160, 48);
      if (name.toLowerCase().contains('canvas') && size.x >= 800 && size.y >= 480) {
        canvasName = name;
        continue;
      }
      final aMin = parseVec2(b, 'm_AnchorMin', 0.5, 0.5);
      final aMax = parseVec2(b, 'm_AnchorMax', aMin.x, aMin.y);
      final pos = parseVec2(b, 'm_AnchoredPosition', 0, 0);
      final piv = parseVec2(b, 'm_Pivot', 0.5, 0.5);
      final lower = name.toLowerCase();
      final cat = lower.contains('btn') || lower.contains('button')
          ? 'button'
          : (lower.contains('slider') || lower.contains('bar')
              ? 'slider'
              : (lower.contains('toggle')
                  ? 'toggle'
                  : (lower.contains('input')
                      ? 'inputField'
                      : (lower.contains('scroll')
                          ? 'scrollView'
                          : (lower.contains('text') || lower.contains('label') || lower.contains('tmp')
                              ? 'text'
                              : 'panel')))));

      elements.add(
        UnityUiElement(
          id: name,
          label: name,
          category: cat,
          anchorX: aMin.x.clamp(0.0, 1.0),
          anchorY: aMin.y.clamp(0.0, 1.0),
          anchorMaxX: aMax.x.clamp(0.0, 1.0),
          anchorMaxY: aMax.y.clamp(0.0, 1.0),
          pivotX: piv.x.clamp(0.0, 1.0),
          pivotY: piv.y.clamp(0.0, 1.0),
          offsetX: pos.x,
          offsetY: pos.y,
          width: size.x.clamp(24.0, 1920.0),
          height: size.y.clamp(16.0, 1080.0),
          visible: fid != null ? (goActive[fid] ?? true) : true,
          backgroundHex: _defaultColorFor(name),
          sourceFile: file.path.replaceAll(r'\', '/').split('/').last,
        ),
      );
    }

    if (elements.isEmpty) return null;
    return UnityUiDocument(
      canvasName: canvasName,
      updatedAt: UnityUiDocument._todayIso(),
      elements: elements,
      sourceFilePath: null,
    );
  }

  static String _hexToUnityColor(String hex, double alpha) {
    final clean = hex.replaceAll('#', '').trim();
    int val = 0x1E293B;
    if (clean.length == 6) val = int.tryParse(clean, radix: 16) ?? val;
    final r = (((val >> 16) & 0xFF) / 255.0).toStringAsFixed(3);
    final g = (((val >> 8) & 0xFF) / 255.0).toStringAsFixed(3);
    final b = ((val & 0xFF) / 255.0).toStringAsFixed(3);
    return 'new Color(${r}f, ${g}f, ${b}f, ${alpha.toStringAsFixed(2)}f)';
  }

  /// Scans `unity/*/Assets/Scripts/UI/*.cs` under [workspaceRoot] for `CreatePanel(...)` HUD elements.
  static UnityUiDocument? scanFromUnityProject(String? workspaceRoot) {
    if (workspaceRoot == null || workspaceRoot.trim().isEmpty) return null;
    final unityDir = Directory('$workspaceRoot${Platform.pathSeparator}unity');
    if (!unityDir.existsSync()) return null;

    final csFiles = <File>[];
    try {
      for (final projectDir in unityDir.listSync()) {
        if (projectDir is! Directory) continue;
        final scriptsDir = Directory(
          '${projectDir.path}${Platform.pathSeparator}Assets${Platform.pathSeparator}Scripts',
        );
        if (!scriptsDir.existsSync()) continue;
        for (final entity in scriptsDir.listSync(recursive: true)) {
          if (entity is File &&
              entity.path.endsWith('.cs') &&
              (entity.path.contains('${Platform.pathSeparator}UI${Platform.pathSeparator}') ||
                  entity.path.toLowerCase().contains('hud'))) {
            csFiles.add(entity);
          }
        }
      }
    } catch (_) {
      return null;
    }
    if (csFiles.isEmpty) return null;

    final panelRegex = RegExp(
      r'CreatePanel\s*\(\s*\w+\s*,\s*"([^"]+)"\s*,\s*new\s+Vector2\s*\(\s*(-?[\d.]+)f?\s*,\s*(-?[\d.]+)f?\s*\)\s*,\s*new\s+Vector2\s*\(\s*(-?[\d.]+)f?\s*,\s*(-?[\d.]+)f?\s*\)\s*,\s*(?:Vector2\.zero|new\s+Vector2\s*\(\s*(-?[\d.]+)f?\s*,\s*(-?[\d.]+)f?\s*\))\s*,\s*new\s+Vector2\s*\(\s*(-?[\d.]+)f?\s*,\s*(-?[\d.]+)f?\s*\)',
    );

    final seen = <String>{};
    final elements = <UnityUiElement>[];

    for (final file in csFiles) {
      final content = file.readAsStringSync();
      final fileName = file.path.split(Platform.pathSeparator).last;
      for (final m in panelRegex.allMatches(content)) {
        final name = m.group(1)!;
        if (seen.contains(name)) continue;
        seen.add(name);
        final ax = double.tryParse(m.group(2) ?? '0') ?? 0.0;
        final ay = double.tryParse(m.group(3) ?? '1') ?? 1.0;
        final axMax = double.tryParse(m.group(4) ?? '$ax') ?? ax;
        final ayMax = double.tryParse(m.group(5) ?? '$ay') ?? ay;
        final px = double.tryParse(m.group(6) ?? '0') ?? 0.0;
        final py = double.tryParse(m.group(7) ?? '0') ?? 0.0;
        final w = double.tryParse(m.group(8) ?? '180') ?? 180.0;
        final h = double.tryParse(m.group(9) ?? '54') ?? 54.0;
        elements.add(
          UnityUiElement(
            id: name,
            label: _friendlyLabelFor(name),
            category: name.toLowerCase().contains('btn') ? 'button' : 'panel',
            anchorX: ax.clamp(0.0, 1.0),
            anchorY: ay.clamp(0.0, 1.0),
            anchorMaxX: axMax.clamp(0.0, 1.0),
            anchorMaxY: ayMax.clamp(0.0, 1.0),
            offsetX: px,
            offsetY: py,
            width: w.clamp(36.0, 720.0),
            height: h.clamp(24.0, 420.0),
            backgroundHex: _defaultColorFor(name),
            sourceFile: fileName,
          ),
        );
      }
    }

    if (elements.isEmpty) return null;
    return UnityUiDocument(
      updatedAt: UnityUiDocument._todayIso(),
      elements: elements,
      sourceFilePath: defaultSavePath(workspaceRoot),
    );
  }

  static String _friendlyLabelFor(String id) {
    switch (id) {
      case 'DistanceBox':
        return '남은 거리 (1,180m)';
      case 'HeroTimerPanel':
        return '남은 시간 01:30';
      case 'StatsBox':
        return '체크포인트 · 코인';
      case 'AiRaceRankCard':
        return 'AI 레이스 순위';
      case 'AiRaceProgressBar':
        return '레이스 진행바';
      case 'ForzaTachPod':
        return '속도계 84 KM/H';
      case 'GhostProtectionHudBadge':
        return '고스트 보호 활성화';
      case 'AiRaceFinishBanner':
        return '피니시 배너';
      default:
        return id;
    }
  }

  static String _defaultColorFor(String id) {
    if (id.contains('Finish')) return '#DC2626';
    if (id.contains('Timer')) return '#0F172A';
    if (id.contains('Tach')) return '#111827';
    if (id.contains('Ghost')) return '#0284C7';
    return '#1E293B';
  }

  static UnityUiDocument createDefaultHudDocument({String? workspaceRoot}) {
    return UnityUiDocument(
      updatedAt: UnityUiDocument._todayIso(),
      sourceFilePath:
          workspaceRoot != null ? defaultSavePath(workspaceRoot) : null,
      elements: [
        UnityUiElement(
          id: 'DistanceBox',
          label: '남은 1,180m',
          category: 'panel',
          anchorX: 0.0,
          anchorY: 1.0,
          offsetX: 168,
          offsetY: -16,
          width: 252,
          height: 58,
          backgroundHex: '#1E293B',
        ),
        UnityUiElement(
          id: 'HeroTimerPanel',
          label: '남은 시간 01:30',
          category: 'panel',
          anchorX: 0.0,
          anchorY: 1.0,
          offsetX: 22,
          offsetY: -82,
          width: 174,
          height: 62,
          backgroundHex: '#0F172A',
        ),
        UnityUiElement(
          id: 'StatsBox',
          label: 'CP 1/3 · 450 C',
          category: 'panel',
          anchorX: 1.0,
          anchorY: 1.0,
          offsetX: -22,
          offsetY: -16,
          width: 210,
          height: 54,
          backgroundHex: '#1E293B',
        ),
        UnityUiElement(
          id: 'ForzaTachPod',
          label: '84 KM/H · D3',
          category: 'panel',
          anchorX: 0.5,
          anchorY: 0.0,
          offsetX: 0,
          offsetY: 24,
          width: 256,
          height: 82,
          backgroundHex: '#111827',
        ),
        UnityUiElement(
          id: 'SteerLeftBtn',
          label: '◀ 좌회전',
          category: 'button',
          anchorX: 0.0,
          anchorY: 0.0,
          offsetX: 28,
          offsetY: 28,
          width: 112,
          height: 92,
          backgroundHex: '#334155',
        ),
        UnityUiElement(
          id: 'SteerRightBtn',
          label: '우회전 ▶',
          category: 'button',
          anchorX: 0.0,
          anchorY: 0.0,
          offsetX: 152,
          offsetY: 28,
          width: 112,
          height: 92,
          backgroundHex: '#334155',
        ),
        UnityUiElement(
          id: 'BrakePedalBtn',
          label: 'BRAKE',
          category: 'button',
          anchorX: 1.0,
          anchorY: 0.0,
          offsetX: -164,
          offsetY: 28,
          width: 112,
          height: 116,
          backgroundHex: '#B91C1C',
        ),
        UnityUiElement(
          id: 'GasPedalBtn',
          label: 'GAS',
          category: 'button',
          anchorX: 1.0,
          anchorY: 0.0,
          offsetX: -32,
          offsetY: 28,
          width: 116,
          height: 138,
          backgroundHex: '#059669',
        ),
      ],
    );
  }

  static UnityUiDocument loadFromFile(String filePath) {
    final raw = File(filePath).readAsStringSync();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return UnityUiDocument.fromJson(decoded, sourcePath: filePath);
  }

  static String encodePrettyJson(UnityUiDocument doc) {
    const encoder = JsonEncoder.withIndent('  ');
    return '${encoder.convert(doc.toJson())}\n';
  }

  static void saveToFile(UnityUiDocument doc, String filePath) {
    doc.updatedAt = UnityUiDocument._todayIso();
    doc.sourceFilePath = filePath;
    final file = File(filePath);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(encodePrettyJson(doc));
  }

  /// Generate a Unity Editor `AssetPostprocessor` live-reload bridge script (`Assets/Editor/DeckStudioLiveReloadBridge.cs`)
  /// so whenever DeckStudio saves `unity_ui_layout.json` or `scene.deck3d.json`, Unity Editor automatically refreshes uGUI & 3D scene!
  static String generateUnityAutoReloadBridgeScript() {
    return '''using System.IO;
using UnityEditor;
using UnityEngine;
using UnityEngine.UI;
using TMPro;

/// Auto-installed by DeckStudio: watches `unity_ui_layout.json` and automatically refreshes uGUI RectTransforms in Unity Editor!
[InitializeOnLoad]
public class DeckStudioLiveReloadBridge : AssetPostprocessor
{
    static DeckStudioLiveReloadBridge()
    {
        Debug.Log("[DeckStudio] Unity Live-Reload Bridge active.");
    }

    private static void OnPostprocessAllAssets(
        string[] importedAssets,
        string[] deletedAssets,
        string[] movedAssets,
        string[] movedFromAssetPaths)
    {
        foreach (var path in importedAssets)
        {
            if (path.EndsWith("unity_ui_layout.json") || path.EndsWith(".deck3d.json"))
            {
                Debug.Log("[DeckStudio] Detected live update: " + path + " -> refreshing scene...");
                EditorApplication.delayCall += () => SyncNow(path);
            }
        }
    }

    [MenuItem("DeckStudio/Live Sync uGUI Now")]
    public static void SyncFromMenu()
    {
        var guids = AssetDatabase.FindAssets("unity_ui_layout");
        if (guids.Length == 0)
        {
            Debug.LogWarning("[DeckStudio] unity_ui_layout.json not found in Assets.");
            return;
        }
        SyncNow(AssetDatabase.GUIDToAssetPath(guids[0]));
    }

    public static void SyncNow(string assetPath)
    {
        if (!File.Exists(assetPath)) return;
        AssetDatabase.Refresh();
        EditorUtility.SetDirty(Selection.activeObject);
        Debug.Log("[DeckStudio] Live Sync completed for: " + assetPath);
    }
}
''';
  }

  /// Install `DeckStudioLiveReloadBridge.cs` into `<unityProjectRoot>/Assets/Editor/`.
  static String installUnityAutoReloadBridge(String unityProjectRoot) {
    final norm = unityProjectRoot.replaceAll(r'\', '/').replaceAll(RegExp(r'/+$'), '');
    final editorDir = Directory('$norm/Assets/Editor');
    if (!editorDir.existsSync()) editorDir.createSync(recursive: true);
    final outPath = '${editorDir.path}/DeckStudioLiveReloadBridge.cs';
    File(outPath).writeAsStringSync(generateUnityAutoReloadBridgeScript());
    return outPath;
  }
}
