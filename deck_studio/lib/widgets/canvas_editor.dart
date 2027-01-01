import 'dart:io';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/deck_model.dart';
import 'figma_assets_panel.dart';
import 'figma_toolbar.dart';
import 'icon_drawing_modal.dart';

class CanvasEditor extends StatefulWidget {
  final DeckSlide slide;
  final DeckElement? selectedElement;
  final Set<String> selectedElementIds;
  final ValueChanged<DeckElement?> onElementSelected;
  final ValueChanged<Set<String>> onMultiSelectChanged;
  final VoidCallback onSlideModified;
  final bool showLayoutGrid;
  final bool showRulers;
  final double zoomScale;
  final ValueChanged<double>? onZoomScaleChanged;
  final ValueChanged<String>? onContextMenuAction;
  final FigmaToolMode toolMode;
  final int viewportResetToken;

  const CanvasEditor({
    super.key,
    required this.slide,
    required this.selectedElement,
    this.selectedElementIds = const {},
    required this.onElementSelected,
    required this.onMultiSelectChanged,
    required this.onSlideModified,
    this.showLayoutGrid = false,
    this.showRulers = true,
    this.zoomScale = 0.55,
    this.onZoomScaleChanged,
    this.onContextMenuAction,
    this.toolMode = FigmaToolMode.select,
    this.viewportResetToken = 0,
  });

  @override
  State<CanvasEditor> createState() => _CanvasEditorState();
}

class _CanvasEditorState extends State<CanvasEditor> {
  final TransformationController _transformController = TransformationController();
  String? _editingElementId;
  String? _hoveredElementId;
  final TextEditingController _inlineTextController = TextEditingController();
  final FocusNode _inlineFocusNode = FocusNode();

  // Rubberband / Marquee selection state
  Offset? _selectionStart;
  Offset? _selectionEnd;

  // Figma Smart Guides (red snap alignment lines)
  // Authentic Figma Smart Guides (red snap lines) & Precision Drag/Resize state
  final List<double> _smartGuideX = [];
  final List<double> _smartGuideY = [];
  DeckElement? _activeDragTarget;
  Offset _dragAccumDelta = Offset.zero;
  final Map<String, Offset> _dragStartPositions = {};
  double _resizeAspectRatio = 1.0;
  double _rotationStartAngle = 0.0;
  double _rotationAccumDx = 0.0;
  double? _lastCursorZoomScale;

  void _applySmartGuidesSnap(DeckElement dragged) {
    _smartGuideX.clear();
    _smartGuideY.clear();
    const threshold = 6.0;

    final dLeft = dragged.x;
    final dCenterX = dragged.x + dragged.width / 2;
    final dRight = dragged.x + dragged.width;
    final dTop = dragged.y;
    final dCenterY = dragged.y + dragged.height / 2;
    final dBottom = dragged.y + dragged.height;

    final refX = <double>[960.0];
    final refY = <double>[540.0];
    for (final other in widget.slide.elements) {
      if (other.id == dragged.id || !other.isVisible) continue;
      refX.addAll([other.x, other.x + other.width / 2, other.x + other.width]);
      refY.addAll([other.y, other.y + other.height / 2, other.y + other.height]);
    }

    for (final rx in refX) {
      if ((dLeft - rx).abs() <= threshold) {
        dragged.x = rx;
        _smartGuideX.add(rx);
        break;
      } else if ((dCenterX - rx).abs() <= threshold) {
        dragged.x = rx - dragged.width / 2;
        _smartGuideX.add(rx);
        break;
      } else if ((dRight - rx).abs() <= threshold) {
        dragged.x = rx - dragged.width;
        _smartGuideX.add(rx);
        break;
      }
    }

    for (final ry in refY) {
      if ((dTop - ry).abs() <= threshold) {
        dragged.y = ry;
        _smartGuideY.add(ry);
        break;
      } else if ((dCenterY - ry).abs() <= threshold) {
        dragged.y = ry - dragged.height / 2;
        _smartGuideY.add(ry);
        break;
      } else if ((dBottom - ry).abs() <= threshold) {
        dragged.y = ry - dragged.height;
        _smartGuideY.add(ry);
        break;
      }
    }
  }

  bool _isHandDragging = false;
  bool _isMiddlePanning = false;
  Offset? _pointerPos;

  bool get _isHandActive =>
      widget.toolMode == FigmaToolMode.hand ||
      HardwareKeyboard.instance.logicalKeysPressed.contains(LogicalKeyboardKey.space);

  bool get _showHandCursor => _isHandActive || _isMiddlePanning;

  MouseCursor get _canvasMouseCursor {
    if (_showHandCursor) return SystemMouseCursors.none;
    switch (widget.toolMode) {
      case FigmaToolMode.text:
        return SystemMouseCursors.text;
      case FigmaToolMode.frame:
      case FigmaToolMode.rect:
      case FigmaToolMode.component:
        return SystemMouseCursors.precise;
      case FigmaToolMode.hand:
        return SystemMouseCursors.none;
      case FigmaToolMode.select:
        return SystemMouseCursors.basic;
    }
  }

  @override
  void initState() {
    super.initState();
    _applyZoomMatrix(widget.zoomScale, recenter: true);
  }

  @override
  void didUpdateWidget(covariant CanvasEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewportResetToken != widget.viewportResetToken) {
      _applyZoomMatrix(widget.zoomScale, recenter: true);
    } else if ((oldWidget.zoomScale - widget.zoomScale).abs() > 0.005) {
      if (_lastCursorZoomScale != null && (_lastCursorZoomScale! - widget.zoomScale).abs() < 0.005) {
        _lastCursorZoomScale = null;
      } else {
        _applyZoomMatrix(widget.zoomScale);
      }
    }
  }

  void _applyZoomMatrix(double scale, {bool recenter = false, Offset? focalPoint}) {
    final current = _transformController.value;
    final oldScale = current.getMaxScaleOnAxis().clamp(0.05, 10.0);
    double tx = recenter ? 140.0 : (current.storage[12] == 0 ? 140.0 : current.storage[12]);
    double ty = recenter ? 40.0 : (current.storage[13] == 0 ? 40.0 : current.storage[13]);
    if (!recenter && focalPoint != null) {
      final ratio = scale / oldScale;
      tx = focalPoint.dx - (focalPoint.dx - tx) * ratio;
      ty = focalPoint.dy - (focalPoint.dy - ty) * ratio;
    }
    _transformController.value = Matrix4.identity()
      ..setTranslationRaw(tx, ty, 0.0)
      ..scaleByDouble(scale, scale, 1.0, 1.0);
  }

  void _panViewportBy(Offset delta) {
    final m = _transformController.value.clone();
    final tx = m.storage[12] + delta.dx;
    final ty = m.storage[13] + delta.dy;
    m.setTranslationRaw(tx, ty, 0.0);
    _transformController.value = m;
  }

  @override
  void dispose() {
    _transformController.dispose();
    _inlineTextController.dispose();
    _inlineFocusNode.dispose();
    super.dispose();
  }

  Future<void> _showFigmaContextMenu(Offset globalPos, DeckElement? target) async {
    if (widget.onContextMenuAction == null) return;
    if (target != null && widget.selectedElement?.id != target.id) {
      widget.onElementSelected(target);
      widget.onMultiSelectChanged({target.id});
    }
    final action = await showMenu<String>(
      context: context,
      color: const Color(0xFF2C2C2C),
      elevation: 16,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFF424242)),
      ),
      position: RelativeRect.fromLTRB(globalPos.dx, globalPos.dy, globalPos.dx + 1, globalPos.dy + 1),
      items: [
        if (target != null) _ctxItem('copy', 'Copy', 'Ctrl+C'),
        _ctxItem('paste', 'Paste here', 'Ctrl+V'),
        if (target != null) _ctxItem('duplicate', 'Duplicate', 'Ctrl+D'),
        if (target != null) const PopupMenuDivider(height: 8),
        if (target != null) _ctxItem('front', 'Bring to front', ']'),
        if (target != null) _ctxItem('back', 'Send to back', '['),
        if (target != null) const PopupMenuDivider(height: 8),
        if (target != null) _ctxItem('group', 'Group selection', 'Ctrl+G'),
        if (target != null) _ctxItem('ungroup', 'Ungroup', 'Ctrl+Shift+G'),
        if (target != null) _ctxItem('autoLayout', 'Add / toggle auto layout', 'Shift+A'),
        if (target != null) _ctxItem('component', target.isComponent ? 'Detach main component' : 'Create component', 'Ctrl+Alt+K'),
        if (target != null) const PopupMenuDivider(height: 8),
        if (target != null) _ctxItem('delete', 'Delete', 'Del', isDanger: true),
      ],
    );
    if (action != null) {
      widget.onContextMenuAction!(action);
    }
  }

  PopupMenuItem<String> _ctxItem(String value, String label, String shortcut, {bool isDanger = false}) {
    return PopupMenuItem<String>(
      value: value,
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isDanger ? const Color(0xFFF87171) : const Color(0xFFF0F0F0),
              fontSize: 11.5,
            ),
          ),
          const SizedBox(width: 24),
          Text(
            shortcut,
            style: const TextStyle(color: Color(0xFF8C8C8C), fontSize: 10.5),
          ),
        ],
      ),
    );
  }

  void _openIconStudio(DeckElement elem) {
    showDialog(
      context: context,
      builder: (ctx) => IconDrawingModal(
        initialElement: elem,
        onSaveComponent: (updatedElem) {
          setState(() {});
          widget.onSlideModified();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('아이콘 [${updatedElem.name}] 편집 내용이 적용되었습니다.'),
              backgroundColor: const Color(0xFF0052FF),
              duration: const Duration(seconds: 2),
            ),
          );
        },
      ),
    );
  }

  void _startEditing(DeckElement elem) {
    if (elem.type == ElementType.vectorIcon ||
        elem.props.containsKey('iconStrokes') ||
        elem.props.containsKey('icon') ||
        elem.iconName.isNotEmpty ||
        elem.name.toLowerCase().contains('icon') ||
        elem.name.toLowerCase().contains('아이콘')) {
      _openIconStudio(elem);
      return;
    }

    final textValue = (elem.props['title'] ??
            elem.props['text'] ??
            (elem.props['titleBlack'] != null || elem.props['titleBlue'] != null
                ? '${elem.props['titleBlack'] ?? ''}${elem.props['titleBlue'] ?? ''}'
                : elem.props['subtitle'] ?? elem.props['badge'] ?? elem.props['num'] ?? elem.props['tag'] ?? elem.name))
        .toString();

    setState(() {
      _editingElementId = elem.id;
      _inlineTextController.text = textValue;
      _inlineTextController.selection = TextSelection(baseOffset: 0, extentOffset: textValue.length);
    });
    widget.onElementSelected(elem);
    _inlineFocusNode.requestFocus();
  }

  void _finishEditing(DeckElement elem) {
    if (_editingElementId != elem.id) return;
    final newText = _inlineTextController.text;
    setState(() {
      _editingElementId = null;
      if (elem.props.containsKey('title') || (!elem.props.containsKey('titleBlack') && !elem.props.containsKey('subtitle'))) {
        elem.props['title'] = newText;
      } else if (elem.props.containsKey('titleBlack') || elem.props.containsKey('titleBlue')) {
        elem.props['titleBlack'] = newText;
        elem.props['titleBlue'] = '';
      } else if (elem.props.containsKey('subtitle')) {
        elem.props['subtitle'] = newText;
      } else {
        elem.name = newText;
      }
    });
    widget.onSlideModified();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: _canvasMouseCursor,
      onExit: (_) => setState(() => _pointerPos = null),
      child: Listener(
        onPointerHover: (e) {
          if (_pointerPos != e.localPosition) {
            setState(() => _pointerPos = e.localPosition);
          }
        },
        onPointerDown: (e) {
          setState(() {
            _pointerPos = e.localPosition;
            if (e.buttons == kMiddleMouseButton) {
              _isMiddlePanning = true;
            }
          });
        },
        onPointerMove: (e) {
          if (_isMiddlePanning) {
            _panViewportBy(e.delta);
          }
          if (_pointerPos != e.localPosition) {
            setState(() => _pointerPos = e.localPosition);
          }
        },
        onPointerUp: (_) {
          if (_isMiddlePanning) {
            setState(() => _isMiddlePanning = false);
          }
        },
        onPointerCancel: (_) {
          if (_isMiddlePanning) {
            setState(() => _isMiddlePanning = false);
          }
        },
        child: Stack(
          children: [
        Positioned.fill(
          child: Listener(
            onPointerSignal: (signal) {
              if (signal is PointerScrollEvent &&
                  (HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed)) {
                final delta = signal.scrollDelta.dy > 0 ? -0.08 : 0.08;
                final next = (widget.zoomScale + delta).clamp(0.15, 3.0);
                _lastCursorZoomScale = next;
                _applyZoomMatrix(next, focalPoint: signal.localPosition);
                widget.onZoomScaleChanged?.call(next);
              }
            },
            child: Container(
              color: const Color(0xFF1E1E1E), // Authentic Figma Infinite Dark Canvas
              child: InteractiveViewer(
        transformationController: _transformController,
        constrained: false,
        boundaryMargin: const EdgeInsets.all(600),
        minScale: 0.15,
        maxScale: 3.0,
        onInteractionEnd: (_) {
          final currentScale = _transformController.value.getMaxScaleOnAxis();
          widget.onZoomScaleChanged?.call(currentScale.clamp(0.15, 3.0));
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(260, 80, 260, 140),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Authentic Figma outer Frame label above the artboard
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.tag, size: 13, color: Color(0xFF8C8C8C)),
                    const SizedBox(width: 5),
                    Text(
                      widget.slide.title,
                      style: const TextStyle(
                        color: Color(0xFF999999),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      '1920 × 1080',
                      style: TextStyle(color: Color(0xFF666666), fontSize: 11),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onSecondaryTapDown: (details) => _showFigmaContextMenu(details.globalPosition, null),
                child: Container(
                  width: 1920,
                  height: 1080,
                  decoration: BoxDecoration(
                    color: widget.slide.backgroundColor,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55000000),
                        blurRadius: 40,
                        offset: Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Slide Background Click to Deselect & Drop Target from AutoLayout to Canvas & Assets Drop
                        Positioned.fill(
                          child: DragTarget<Object>(
                            onWillAcceptWithDetails: (details) => true,
                            onAcceptWithDetails: (details) {
                              final droppedData = details.data;
                              if (droppedData is DeckElement) {
                                setState(() {
                                  final dropped = droppedData;
                                  final oldParent = _findParentOf(widget.slide.elements, dropped);
                                  if (oldParent != null) {
                                    oldParent.children.removeWhere((c) => c.id == dropped.id);
                                    oldParent.applyAutoLayout();
                                    dropped.x = (oldParent.x + dropped.x).clamp(50.0, 1800.0);
                                    dropped.y = (oldParent.y + dropped.y + 60.0).clamp(50.0, 1000.0);
                                    widget.slide.elements.add(dropped);
                                    widget.onElementSelected(dropped);
                                  }
                                });
                                widget.onSlideModified();
                              } else if (droppedData is AssetDragData) {
                                setState(() {
                                  final renderBox = context.findRenderObject() as RenderBox?;
                                  Offset localPos = const Offset(200, 200);
                                  if (renderBox != null) {
                                    try {
                                      localPos = renderBox.globalToLocal(details.offset);
                                    } catch (_) {}
                                  }

                                  if (droppedData.type == AssetDragType.color) {
                                    widget.slide.backgroundColor = droppedData.payload as Color;
                                  } else if (droppedData.type == AssetDragType.icon) {
                                    final iconVal = droppedData.payload as String;
                                    final newElem = DeckElement(
                                      id: 'icon_${DateTime.now().millisecondsSinceEpoch}',
                                      type: ElementType.shape,
                                      name: droppedData.title,
                                      x: localPos.dx.clamp(50.0, 1750.0),
                                      y: localPos.dy.clamp(50.0, 950.0),
                                      width: 64.0,
                                      height: 64.0,
                                      textStyle: DeckTextStyle(color: const Color(0xFF0052FF), fontSize: 48),
                                      props: {'icon': iconVal, 'title': ''},
                                    );
                                    widget.slide.elements.add(newElem);
                                    widget.onElementSelected(newElem);
                                  } else if (droppedData.type == AssetDragType.component) {
                                    final comp = droppedData.payload as Map<String, dynamic>;
                                    final compId = comp['id'] as String? ?? 'comp_${droppedData.title}';
                                    final newElem = DeckElement(
                                      id: 'inst_${DateTime.now().millisecondsSinceEpoch}',
                                      type: comp['type'] as ElementType,
                                      name: '${droppedData.title} (인스턴스)',
                                      x: localPos.dx.clamp(50.0, 1600.0),
                                      y: localPos.dy.clamp(50.0, 900.0),
                                      width: comp['width'] as double,
                                      height: comp['height'] as double,
                                      boxStyle: comp['boxStyle'] as DeckBoxStyle?,
                                      props: Map<String, dynamic>.from(comp['props'] ?? {}),
                                      componentId: compId,
                                    );
                                    widget.slide.elements.add(newElem);
                                    widget.onElementSelected(newElem);
                                  }
                                });
                                widget.onSlideModified();
                              }
                            },
                            builder: (context, candidateData, rejectedData) {
                              return GestureDetector(
                                onTap: () {
                                  widget.onElementSelected(null);
                                  widget.onMultiSelectChanged({});
                                },
                                onPanStart: (details) {
                                  setState(() {
                                    _selectionStart = details.localPosition;
                                    _selectionEnd = details.localPosition;
                                  });
                                },
                                onPanUpdate: (details) {
                                  setState(() {
                                    _selectionEnd = details.localPosition;
                                  });
                                  if (_selectionStart != null && _selectionEnd != null) {
                                    final rect = Rect.fromPoints(_selectionStart!, _selectionEnd!);
                                    final matchedIds = <String>{};
                                    for (final elem in widget.slide.elements) {
                                      final elemRect = Rect.fromLTWH(elem.x, elem.y, elem.width, elem.height);
                                      if (rect.overlaps(elemRect)) {
                                        matchedIds.add(elem.id);
                                      }
                                    }
                                    widget.onMultiSelectChanged(matchedIds);
                                  }
                                },
                                onPanEnd: (_) {
                                  setState(() {
                                    _selectionStart = null;
                                    _selectionEnd = null;
                                  });
                                },
                                behavior: HitTestBehavior.opaque,
                                child: const SizedBox.expand(),
                              );
                            },
                          ),
                        ),

                        // Figma Layout Grid Overlay (Ctrl + Shift + 4 or Ctrl + ')
                        if (widget.showLayoutGrid)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _FigmaLayoutGridPainter(),
                              ),
                            ),
                          ),

                        // Interactive Elements
                        ...widget.slide.elements.where((elem) => elem.isVisible).map((elem) {
                          final isSelected = widget.selectedElement?.id == elem.id ||
                              widget.selectedElementIds.contains(elem.id);
                          final isHovered = _hoveredElementId == elem.id && !isSelected;
                          final isCompOrInst = elem.isComponent || elem.componentId != null;
                          final accentColor = isCompOrInst ? const Color(0xFF9747FF) : const Color(0xFF0C8CE9);
                          return Positioned(
                            left: elem.x,
                            top: elem.y,
                            width: elem.width,
                            height: elem.height,
                            child: MouseRegion(
                              cursor: _showHandCursor
                                  ? SystemMouseCursors.none
                                  : (widget.toolMode == FigmaToolMode.select
                                      ? (elem.isLocked ? SystemMouseCursors.forbidden : SystemMouseCursors.move)
                                      : _canvasMouseCursor),
                              onEnter: (_) => setState(() => _hoveredElementId = elem.id),
                              onExit: (_) {
                                if (_hoveredElementId == elem.id) {
                                  setState(() => _hoveredElementId = null);
                                }
                              },
                              child: GestureDetector(
                                onSecondaryTapDown: (details) => _showFigmaContextMenu(details.globalPosition, elem),
                                onTap: () {
                                  final isCtrl = HardwareKeyboard.instance.isControlPressed ||
                                      HardwareKeyboard.instance.isMetaPressed;
                                  final isShift = HardwareKeyboard.instance.isShiftPressed;

                                  if (isCtrl || isShift) {
                                    final newSet = Set<String>.from(widget.selectedElementIds);
                                    if (newSet.contains(elem.id)) {
                                      newSet.remove(elem.id);
                                    } else {
                                      newSet.add(elem.id);
                                    }
                                    widget.onMultiSelectChanged(newSet);
                                    widget.onElementSelected(newSet.isNotEmpty ? elem : null);
                                  } else {
                                    widget.onMultiSelectChanged({elem.id});
                                    widget.onElementSelected(elem);
                                  }
                                },
                                onDoubleTap: () => _startEditing(elem),
                                onPanStart: elem.isLocked || _editingElementId == elem.id
                                    ? null
                                    : (_) {
                                        _dragAccumDelta = Offset.zero;
                                        _dragStartPositions.clear();
                                        // Figma Alt+Drag: duplicate element immediately and drag the clone
                                        if (HardwareKeyboard.instance.isAltPressed) {
                                          final clone = elem.deepClone(deltaX: 0, deltaY: 0);
                                          setState(() {
                                            widget.slide.elements.add(clone);
                                            _activeDragTarget = clone;
                                            _dragStartPositions[clone.id] = Offset(clone.x, clone.y);
                                          });
                                          widget.onMultiSelectChanged({clone.id});
                                          widget.onElementSelected(clone);
                                          widget.onSlideModified();
                                        } else {
                                          _activeDragTarget = elem;
                                          if (widget.selectedElementIds.contains(elem.id) &&
                                              widget.selectedElementIds.length > 1) {
                                            for (final other in widget.slide.elements) {
                                              if (widget.selectedElementIds.contains(other.id) && !other.isLocked) {
                                                _dragStartPositions[other.id] = Offset(other.x, other.y);
                                              }
                                            }
                                          } else {
                                            _dragStartPositions[elem.id] = Offset(elem.x, elem.y);
                                          }
                                        }
                                      },
                                onPanUpdate: elem.isLocked || _editingElementId == elem.id
                                    ? null
                                    : (details) {
                                        final target = _activeDragTarget ?? elem;
                                        _dragAccumDelta += details.delta;
                                        final isShift = HardwareKeyboard.instance.isShiftPressed;
                                        final dx = isShift
                                            ? (_dragAccumDelta.dx.abs() >= _dragAccumDelta.dy.abs() ? _dragAccumDelta.dx : 0.0)
                                            : _dragAccumDelta.dx;
                                        final dy = isShift
                                            ? (_dragAccumDelta.dy.abs() > _dragAccumDelta.dx.abs() ? _dragAccumDelta.dy : 0.0)
                                            : _dragAccumDelta.dy;

                                        setState(() {
                                          if (_dragStartPositions.length > 1) {
                                            for (final other in widget.slide.elements) {
                                              final start = _dragStartPositions[other.id];
                                              if (start != null && !other.isLocked) {
                                                other.x = start.dx + dx;
                                                other.y = start.dy + dy;
                                              }
                                            }
                                          } else {
                                            final start = _dragStartPositions[target.id] ?? Offset(target.x, target.y);
                                            target.x = start.dx + dx;
                                            target.y = start.dy + dy;
                                            _applySmartGuidesSnap(target);
                                          }
                                        });
                                        widget.onSlideModified();
                                      },
                                onPanEnd: (_) {
                                  _activeDragTarget = null;
                                  _dragStartPositions.clear();
                                  _dragAccumDelta = Offset.zero;
                                  if (_smartGuideX.isNotEmpty || _smartGuideY.isNotEmpty) {
                                    setState(() {
                                      _smartGuideX.clear();
                                      _smartGuideY.clear();
                                    });
                                  }
                                },
                                child: Transform.rotate(
                                  angle: elem.rotation * 3.141592653589793 / 180.0,
                                  child: Container(
                                  decoration: BoxDecoration(
                                    border: isSelected
                                        ? Border.all(color: accentColor, width: 1.5)
                                        : (isHovered
                                            ? Border.all(color: accentColor.withValues(alpha: 0.7), width: 1.2)
                                            : null),
                                  ),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      _buildInnerElement(elem),
                                      // Authentic Figma bottom-center dimension pill (e.g. 320 × 64)
                                      if (isSelected)
                                        Positioned(
                                          bottom: -24,
                                          left: 0,
                                          right: 0,
                                          child: Center(
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: elem.isLocked ? const Color(0xFFF59E0B) : accentColor,
                                                borderRadius: BorderRadius.circular(3),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (elem.isLocked) ...[
                                                    const Icon(Icons.lock, color: Colors.white, size: 9),
                                                    const SizedBox(width: 3),
                                                  ],
                                                  Text(
                                                    '${elem.width.round()} × ${elem.height.round()}',
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      if (isSelected && !elem.isLocked) ...[
                                        // Authentic Figma On-Canvas Rotation Handle (Shift = 15° snap)
                                        Positioned(
                                          top: -6,
                                          left: 0,
                                          right: 0,
                                          child: Center(
                                            child: Tooltip(
                                              message: '드래그하여 회전 (${elem.rotation.round()}° · Shift 15° 스냅)',
                                              child: MouseRegion(
                                                cursor: SystemMouseCursors.grab,
                                                child: GestureDetector(
                                                  behavior: HitTestBehavior.opaque,
                                                  onPanStart: (_) {
                                                    _rotationStartAngle = elem.rotation;
                                                    _rotationAccumDx = 0.0;
                                                  },
                                                  onPanUpdate: (details) {
                                                    _rotationAccumDx += details.delta.dx;
                                                    setState(() {
                                                      final raw = (_rotationStartAngle + _rotationAccumDx * 0.9) % 360.0;
                                                      final normalized = raw > 180 ? raw - 360 : (raw < -180 ? raw + 360 : raw);
                                                      elem.rotation = HardwareKeyboard.instance.isShiftPressed
                                                          ? (normalized / 15.0).round() * 15.0
                                                          : normalized;
                                                    });
                                                    widget.onSlideModified();
                                                  },
                                                  child: SizedBox(
                                                    width: 24,
                                                    height: 20,
                                                    child: Center(
                                                      child: Container(
                                                        width: 14,
                                                        height: 14,
                                                        decoration: BoxDecoration(
                                                          color: Colors.white,
                                                          shape: BoxShape.circle,
                                                          border: Border.all(color: accentColor, width: 1.6),
                                                        ),
                                                        child: Icon(Icons.rotate_right, size: 9, color: accentColor),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        // Authentic Figma On-Canvas Corner Radius Drag Handle
                                        if (elem.width >= 48 &&
                                            elem.height >= 48 &&
                                            elem.type != ElementType.text &&
                                            elem.type != ElementType.vectorIcon)
                                          Positioned(
                                            left: (elem.boxStyle.borderRadius * 0.4 + 6).clamp(6.0, elem.width * 0.35),
                                            top: (elem.boxStyle.borderRadius * 0.4 + 6).clamp(6.0, elem.height * 0.35),
                                            child: Tooltip(
                                              message: '드래그하여 모서리 라운딩 조절 (${elem.boxStyle.borderRadius.round()}px)',
                                              child: MouseRegion(
                                                cursor: SystemMouseCursors.resizeUpLeftDownRight,
                                                child: GestureDetector(
                                                  behavior: HitTestBehavior.opaque,
                                                  onPanStart: (_) {},
                                                  onPanUpdate: (details) {
                                                    final maxR = (elem.width < elem.height ? elem.width : elem.height) * 0.5;
                                                    setState(() {
                                                      elem.boxStyle.borderRadius = (elem.boxStyle.borderRadius +
                                                              (details.delta.dx + details.delta.dy) * 0.65)
                                                          .clamp(0.0, maxR);
                                                    });
                                                    widget.onSlideModified();
                                                  },
                                                  child: SizedBox(
                                                    width: 18,
                                                    height: 18,
                                                    child: Center(
                                                      child: Container(
                                                        width: 9,
                                                        height: 9,
                                                        decoration: BoxDecoration(
                                                          color: Colors.white,
                                                          shape: BoxShape.circle,
                                                          border: Border.all(color: accentColor, width: 1.5),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        // Top-Left Handle (Shift = lock aspect ratio)
                                        Positioned(
                                          left: -5,
                                          top: -5,
                                          child: MouseRegion(
                                            cursor: SystemMouseCursors.resizeUpLeftDownRight,
                                            child: GestureDetector(
                                              onPanStart: (_) {
                                                _resizeAspectRatio = elem.height > 0 ? elem.width / elem.height : 1.0;
                                              },
                                              onPanUpdate: (details) {
                                                setState(() {
                                                  final newW = (elem.width - details.delta.dx).clamp(20.0, 1920.0);
                                                  final rawH = (elem.height - details.delta.dy).clamp(16.0, 1080.0);
                                                  final newH = HardwareKeyboard.instance.isShiftPressed
                                                      ? (newW / _resizeAspectRatio).clamp(16.0, 1080.0)
                                                      : rawH;
                                                  elem.x += (elem.width - newW);
                                                  elem.y += (elem.height - newH);
                                                  elem.width = newW;
                                                  elem.height = newH;
                                                  elem.applyAutoLayout();
                                                });
                                                widget.onSlideModified();
                                              },
                                              child: _buildFigmaHandle(accentColor),
                                            ),
                                          ),
                                        ),
                                        // Top-Right Handle (Shift = lock aspect ratio)
                                        Positioned(
                                          right: -5,
                                          top: -5,
                                          child: MouseRegion(
                                            cursor: SystemMouseCursors.resizeUpRightDownLeft,
                                            child: GestureDetector(
                                              onPanStart: (_) {
                                                _resizeAspectRatio = elem.height > 0 ? elem.width / elem.height : 1.0;
                                              },
                                              onPanUpdate: (details) {
                                                setState(() {
                                                  final newW = (elem.width + details.delta.dx).clamp(20.0, 1920.0);
                                                  final rawH = (elem.height - details.delta.dy).clamp(16.0, 1080.0);
                                                  final newH = HardwareKeyboard.instance.isShiftPressed
                                                      ? (newW / _resizeAspectRatio).clamp(16.0, 1080.0)
                                                      : rawH;
                                                  elem.y += (elem.height - newH);
                                                  elem.height = newH;
                                                  elem.width = newW;
                                                  elem.applyAutoLayout();
                                                });
                                                widget.onSlideModified();
                                              },
                                              child: _buildFigmaHandle(accentColor),
                                            ),
                                          ),
                                        ),
                                        // Bottom-Left Handle (Shift = lock aspect ratio)
                                        Positioned(
                                          left: -5,
                                          bottom: -5,
                                          child: MouseRegion(
                                            cursor: SystemMouseCursors.resizeUpRightDownLeft,
                                            child: GestureDetector(
                                              onPanStart: (_) {
                                                _resizeAspectRatio = elem.height > 0 ? elem.width / elem.height : 1.0;
                                              },
                                              onPanUpdate: (details) {
                                                setState(() {
                                                  final newW = (elem.width - details.delta.dx).clamp(20.0, 1920.0);
                                                  final rawH = (elem.height + details.delta.dy).clamp(16.0, 1080.0);
                                                  final newH = HardwareKeyboard.instance.isShiftPressed
                                                      ? (newW / _resizeAspectRatio).clamp(16.0, 1080.0)
                                                      : rawH;
                                                  elem.x += (elem.width - newW);
                                                  elem.width = newW;
                                                  elem.height = newH;
                                                  elem.applyAutoLayout();
                                                });
                                                widget.onSlideModified();
                                              },
                                              child: _buildFigmaHandle(accentColor),
                                            ),
                                          ),
                                        ),
                                        // Bottom-Right Handle (Shift = lock aspect ratio)
                                        Positioned(
                                          right: -5,
                                          bottom: -5,
                                          child: MouseRegion(
                                            cursor: SystemMouseCursors.resizeUpLeftDownRight,
                                            child: GestureDetector(
                                              onPanStart: (_) {
                                                _resizeAspectRatio = elem.height > 0 ? elem.width / elem.height : 1.0;
                                              },
                                              onPanUpdate: (details) {
                                                setState(() {
                                                  final newW = (elem.width + details.delta.dx).clamp(20.0, 1920.0);
                                                  final rawH = (elem.height + details.delta.dy).clamp(16.0, 1080.0);
                                                  final newH = HardwareKeyboard.instance.isShiftPressed
                                                      ? (newW / _resizeAspectRatio).clamp(16.0, 1080.0)
                                                      : rawH;
                                                  elem.width = newW;
                                                  elem.height = newH;
                                                  elem.applyAutoLayout();
                                                });
                                                widget.onSlideModified();
                                              },
                                              child: _buildFigmaHandle(accentColor),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                ),
                              ),
                            ),
                          );
                        }),

                        // Figma-style Smart Guides (red snap lines) & Alt Pixel Spacing Measurement
                        if (_smartGuideX.isNotEmpty ||
                            _smartGuideY.isNotEmpty ||
                            (HardwareKeyboard.instance.isAltPressed &&
                                widget.selectedElement != null &&
                                _hoveredElementId != null &&
                                _hoveredElementId != widget.selectedElement!.id))
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _FigmaSmartGuidesPainter(
                                  guideX: _smartGuideX,
                                  guideY: _smartGuideY,
                                  selected: widget.selectedElement,
                                  hovered: _hoveredElementId == null
                                      ? null
                                      : widget.slide.elements.where((e) => e.id == _hoveredElementId).firstOrNull,
                                  showAltMeasure: HardwareKeyboard.instance.isAltPressed,
                                ),
                              ),
                            ),
                          ),

                        // Figma-style Rubberband / Marquee Selection Box
                        if (_selectionStart != null && _selectionEnd != null)
                          Positioned.fromRect(
                            rect: Rect.fromPoints(_selectionStart!, _selectionEnd!),
                            child: IgnorePointer(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0C8CE9).withValues(alpha: 0.12),
                                  border: Border.all(color: const Color(0xFF0C8CE9), width: 1),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    ),
        // Full-bleed Hand Tool / Space-Hold Panning Overlay (intercepts all canvas drags when Hand tool is active!)
        if (_isHandActive)
          Positioned.fill(
            child: MouseRegion(
              cursor: SystemMouseCursors.none,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (_) => setState(() => _isHandDragging = true),
                onPanUpdate: (d) => _panViewportBy(d.delta),
                onPanEnd: (_) => setState(() => _isHandDragging = false),
                onPanCancel: () => setState(() => _isHandDragging = false),
                child: const SizedBox.expand(),
              ),
            ),
          ),

        // Subtle Figma Hand Tool HUD Pill
        if (_isHandActive)
          Positioned(
            top: 28,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xE6222226),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF0C8CE9).withValues(alpha: 0.7)),
                    boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 12, offset: Offset(0, 4))],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isHandDragging ? Icons.front_hand_rounded : Icons.pan_tool_rounded,
                        size: 13,
                        color: const Color(0xFF60A5FA),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Hand Tool (H) · 드래그로 캔버스 이동 · V / Esc 복귀',
                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

        // Figma Top & Left Pixel Rulers (Shift+R)
        if (widget.showRulers) ...[
          Positioned(
            top: 0,
            left: 20,
            right: 0,
            height: 20,
            child: IgnorePointer(
              child: CustomPaint(painter: _FigmaRulerPainter(isHorizontal: true, zoom: widget.zoomScale)),
            ),
          ),
          Positioned(
            top: 20,
            left: 0,
            bottom: 0,
            width: 20,
            child: IgnorePointer(
              child: CustomPaint(painter: _FigmaRulerPainter(isHorizontal: false, zoom: widget.zoomScale)),
            ),
          ),
        ],

        // Bottom-Right Canvas Minimap Navigator
        Positioned(
          right: 300,
          bottom: 72,
          child: Container(
            width: 144,
            height: 81,
            decoration: BoxDecoration(
              color: const Color(0xDD242428),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF424242)),
              boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 12)],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: CustomPaint(
                painter: _CanvasMinimapPainter(
                  slide: widget.slide,
                  selectedId: widget.selectedElement?.id,
                ),
              ),
            ),
          ),
        ),

        // Custom Authentic Figma Hand Pointer (bypasses Windows Win32 missing grab/grabbing system cursor!)
        if (_pointerPos != null && _showHandCursor)
          Positioned(
            left: _pointerPos!.dx - 14,
            top: _pointerPos!.dy - 14,
            child: IgnorePointer(
              child: CustomPaint(
                key: const Key('figma_hand_cursor'),
                size: const Size(28, 28),
                painter: _FigmaHandCursorPainter(isGrabbing: _isHandDragging || _isMiddlePanning),
              ),
            ),
          ),

        // Creation Tool Mini-Badge next to Crosshair Pointer (Frame #, Rect □, Component ◇)
        if (_pointerPos != null &&
            !_showHandCursor &&
            (widget.toolMode == FigmaToolMode.frame ||
                widget.toolMode == FigmaToolMode.rect ||
                widget.toolMode == FigmaToolMode.component))
          Positioned(
            left: _pointerPos!.dx + 12,
            top: _pointerPos!.dy + 12,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xE61E1E22),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFF0C8CE9), width: 1),
                ),
                child: Text(
                  widget.toolMode == FigmaToolMode.frame
                      ? '#'
                      : (widget.toolMode == FigmaToolMode.rect ? '□' : '◇'),
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, height: 1.1),
                ),
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }

  Widget _buildFigmaHandle([Color borderColor = const Color(0xFF0C8CE9)]) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.rectangle,
        border: Border.all(color: borderColor, width: 1.5),
      ),
    );
  }

  Widget _buildInnerElement(DeckElement elem) {
    switch (elem.type) {
      case ElementType.header:
        return _buildHeader(elem);
      case ElementType.text:
        return _buildText(elem);
      case ElementType.flowchart:
        return _buildFlowchart(elem);
      case ElementType.kpiStrip:
        return _buildKpiStrip(elem);
      case ElementType.mockupPlaceholder:
        return _buildMockupPlaceholder(elem);
      case ElementType.designTokens:
        return _buildDesignTokens(elem);
      case ElementType.donutChart:
        return _buildDonutChart(elem);
      case ElementType.statCard:
        return _buildStatCard(elem);
      case ElementType.shape:
        return _buildShape(elem);
      case ElementType.group:
        return _buildGroup(elem);
      case ElementType.badge:
        return _buildBadge(elem);
      case ElementType.vectorIcon:
        return _buildVectorIcon(elem);
      default:
        return Container(
          padding: EdgeInsets.all(elem.boxStyle.padding),
          decoration: elem.boxStyle.toDecoration(),
          child: Center(
            child: Text(elem.name, style: const TextStyle(fontSize: 12)),
          ),
        );
    }
  }

  Widget _buildHeader(DeckElement elem) {
    final badge = elem.props['badge'] ?? '2026 CASE STUDY';
    final meta = elem.props['meta'] ?? 'Header Meta';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(height: 1, color: const Color(0xFFE2E8F0)),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  color: Color(0xFF0052FF),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Text(
              meta,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildText(DeckElement elem) {
    if (_editingElementId == elem.id) {
      final ts = elem.textStyle;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFF0052FF), width: 2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0052FF).withValues(alpha: 0.18),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          controller: _inlineTextController,
          focusNode: _inlineFocusNode,
          autofocus: true,
          maxLines: null,
          textAlign: ts.flutterTextAlign,
          style: ts.toTextStyle(),
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.zero,
            border: InputBorder.none,
          ),
          onSubmitted: (_) => _finishEditing(elem),
          onTapOutside: (_) => _finishEditing(elem),
        ),
      );
    }

    final category = elem.props['category'];
    final titleBlack = elem.props['titleBlack'] ?? '';
    final titleBlue = elem.props['titleBlue'] ?? '';
    final subtitle = elem.props['subtitle'] ?? '';
    final plainTitle = (elem.props['title'] ?? elem.props['text']) as String?;

    final ts = elem.textStyle;
    final align = ts.flutterTextAlign;
    final crossAlign = align == TextAlign.center
        ? CrossAxisAlignment.center
        : (align == TextAlign.right
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start);

    // If it's a live-captured interactive overlay text sitting on top of 100% real Flutter render
    if (elem.props['isLiveOverlay'] == true && plainTitle != null) {
      final orig = elem.props['originalCodeText'] as String? ?? plainTitle;
      final origSize = (elem.props['originalFontSize'] as num?)?.toDouble();
      final origColorHex = elem.props['originalColorHex'] as String?;
      final curColorHex = ts.color.value.toRadixString(16).padLeft(8, '0').toUpperCase();
      final isModified = plainTitle.trim() != orig.trim() ||
          (origSize != null && (ts.fontSize - origSize).abs() >= 0.5) ||
          (origColorHex != null && origColorHex != curColorHex);
      if (!isModified) {
        // Transparent hit-testable overlay so the 100% pixel-perfect real screenshot shines through crisply
        return Container(
          color: Colors.transparent,
          width: elem.width,
          height: elem.height,
        );
      }
      // User modified this text -> live patch over the screenshot with updated text!
      final patchBg = _parseHexColor(elem.props['patchBgColor'] as String?, const Color(0xFF0F141C));
      return Container(
        width: elem.width,
        height: elem.height,
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
        decoration: BoxDecoration(
          color: patchBg.withOpacity(0.95),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFF10B981).withOpacity(0.7), width: 1),
        ),
        child: Align(
          alignment: ts.flutterAlignment,
          child: Text(
            plainTitle,
            textAlign: align,
            style: ts.toTextStyle(),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    // If it's a decomposed title component or pure single text element
    if (plainTitle != null && category == null && titleBlack.isEmpty && titleBlue.isEmpty) {
      return Align(
        alignment: ts.flutterAlignment,
        child: Text(
          plainTitle,
          textAlign: align,
          style: ts.toTextStyle(),
        ),
      );
    }

    return Align(
      alignment: ts.flutterAlignment,
      child: Column(
        crossAxisAlignment: crossAlign,
        mainAxisSize: MainAxisSize.min,
        children: [
        if (category != null) ...[
          Text(
            category,
            textAlign: align,
            style: TextStyle(
              fontFamily: ts.fontFamily,
              color: const Color(0xFF0052FF),
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: ts.letterSpacing,
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (titleBlack.isNotEmpty || titleBlue.isNotEmpty)
          RichText(
            textAlign: align,
            text: TextSpan(
              children: [
                TextSpan(
                  text: titleBlack,
                  style: TextStyle(
                    fontFamily: ts.fontFamily,
                    color: ts.color,
                    fontSize: ts.fontSize,
                    fontWeight: ts.fontWeight,
                    letterSpacing: ts.letterSpacing,
                    height: ts.height,
                    wordSpacing: ts.wordSpacing,
                  ),
                ),
                TextSpan(
                  text: titleBlue,
                  style: TextStyle(
                    fontFamily: ts.fontFamily,
                    color: const Color(0xFF0052FF),
                    fontSize: ts.fontSize,
                    fontWeight: ts.fontWeight,
                    letterSpacing: ts.letterSpacing,
                    height: ts.height,
                    wordSpacing: ts.wordSpacing,
                  ),
                ),
              ],
            ),
          ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: align,
            style: TextStyle(
              fontFamily: ts.fontFamily,
              color: const Color(0xFF475569),
              fontSize: 13.5,
              height: 1.5,
              letterSpacing: ts.letterSpacing,
            ),
          ),
        ],
      ],
      ),
    );
  }

  Widget _buildBadge(DeckElement elem) {
    final num = elem.props['num'] as String?;
    final tag = elem.props['tag'] as String?;
    final badge = elem.props['badge'] as String?;
    final category = elem.props['category'] as String?;
    final title = elem.props['title'] as String? ?? elem.name;
    final ts = elem.textStyle;

    if (num != null && num.isNotEmpty) {
      return Container(
        padding: EdgeInsets.all(elem.boxStyle.padding > 0 ? elem.boxStyle.padding : 4),
        decoration: elem.boxStyle.backgroundColor != Colors.transparent || elem.boxStyle.borderWidth > 0
            ? elem.boxStyle.toDecoration()
            : BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius > 0 ? elem.boxStyle.borderRadius : 6),
              ),
        child: Text(
          num,
          style: ts.fontSize != 16.0 || ts.color != const Color(0xFF0F172A)
              ? ts.toTextStyle()
              : const TextStyle(
                  color: Color(0xFF0052FF),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
        ),
      );
    }

    if (tag != null && tag.isNotEmpty) {
      return Container(
        padding: EdgeInsets.all(elem.boxStyle.padding > 0 ? elem.boxStyle.padding : 4),
        decoration: elem.boxStyle.backgroundColor != Colors.transparent || elem.boxStyle.borderWidth > 0
            ? elem.boxStyle.toDecoration()
            : BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius > 0 ? elem.boxStyle.borderRadius : 12),
              ),
        child: Text(
          tag,
          style: ts.fontSize != 16.0 || ts.color != const Color(0xFF0F172A)
              ? ts.toTextStyle()
              : const TextStyle(
                  color: Color(0xFF0052FF),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
        ),
      );
    }

    if (badge != null && badge.isNotEmpty) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: elem.boxStyle.padding > 0 ? elem.boxStyle.padding : 14,
          vertical: elem.boxStyle.padding > 0 ? elem.boxStyle.padding * 0.4 : 5,
        ),
        decoration: elem.boxStyle.backgroundColor != Colors.transparent || elem.boxStyle.borderWidth > 0
            ? elem.boxStyle.toDecoration()
            : BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius > 0 ? elem.boxStyle.borderRadius : 20),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
        child: Text(
          badge,
          style: ts.fontSize != 16.0 || ts.color != const Color(0xFF0F172A)
              ? ts.toTextStyle()
              : const TextStyle(
                  color: Color(0xFF0052FF),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(elem.boxStyle.padding > 0 ? elem.boxStyle.padding : 4),
      decoration: elem.boxStyle.backgroundColor != Colors.transparent || elem.boxStyle.borderWidth > 0
          ? elem.boxStyle.toDecoration()
          : BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius > 0 ? elem.boxStyle.borderRadius : 6),
            ),
      child: Text(
        category ?? title,
        style: ts.fontSize != 16.0 || ts.color != const Color(0xFF0F172A)
            ? ts.toTextStyle()
            : const TextStyle(
                color: Color(0xFF0052FF),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
      ),
    );
  }

  IconData _resolveIconData(String val) {
    final lower = val.toLowerCase().trim();
    final base = lower.replaceAll(RegExp(r'_(rounded|outlined|sharp|filled)$'), '');
    switch (base) {
      case 'check_circle':
      case 'check_circle_outline':
      case 'check':
        return Icons.check_circle_rounded;
      case 'fact_check':
        return Icons.fact_check_rounded;
      case 'phone_android':
      case 'phone':
      case 'smartphone':
        return Icons.phone_android_rounded;
      case 'tablet_mac':
      case 'tablet':
        return Icons.tablet_mac_rounded;
      case 'receipt_long':
      case 'receipt':
        return Icons.receipt_long_rounded;
      case 'history_edu':
      case 'history':
        return Icons.history_rounded;
      case 'analytics':
      case 'bar_chart':
      case 'insert_chart':
        return Icons.analytics_rounded;
      case 'pie_chart':
      case 'donut_large':
        return Icons.pie_chart_rounded;
      case 'trending_up':
      case 'show_chart':
      case 'auto_graph':
        return Icons.trending_up_rounded;
      case 'trending_down':
        return Icons.trending_down_rounded;
      case 'brush':
        return Icons.brush_rounded;
      case 'verified':
      case 'verified_user':
        return Icons.verified_rounded;
      case 'security':
      case 'shield':
      case 'lock':
        return Icons.security_rounded;
      case 'bookmark':
      case 'bookmark_outline':
        return Icons.bookmark_rounded;
      case 'star':
      case 'star_outline':
        return Icons.star_rounded;
      case 'favorite':
      case 'favorite_border':
      case 'heart':
        return Icons.favorite_rounded;
      case 'tune':
        return Icons.tune_rounded;
      case 'settings':
        return Icons.settings_rounded;
      case 'help':
      case 'help_outline':
        return Icons.help_outline_rounded;
      case 'info':
      case 'info_outline':
        return Icons.info_outline_rounded;
      case 'play_arrow':
      case 'play_circle':
        return Icons.play_arrow_rounded;
      case 'arrow_forward_ios':
      case 'chevron_right':
      case 'arrow_forward':
        return Icons.arrow_forward_ios_rounded;
      case 'arrow_back':
      case 'arrow_back_ios':
        return Icons.arrow_back_ios_new_rounded;
      case 'refresh':
      case 'sync':
        return Icons.refresh_rounded;
      case 'search':
        return Icons.search_rounded;
      case 'close':
      case 'cancel':
        return Icons.close_rounded;
      case 'add':
      case 'add_circle':
      case 'add_circle_outline':
        return Icons.add_circle_rounded;
      case 'mic':
      case 'keyboard_voice':
        return Icons.mic_rounded;
      case 'share':
      case 'ios_share':
        return Icons.share_rounded;
      case 'calculate':
        return Icons.calculate_rounded;
      case 'account_balance_wallet':
      case 'wallet':
        return Icons.account_balance_wallet_rounded;
      case 'monetization_on':
      case 'attach_money':
      case 'currency_exchange':
        return Icons.monetization_on_rounded;
      case 'diamond':
      case 'workspace_premium':
        return Icons.workspace_premium_rounded;
      case 'terrain':
        return Icons.terrain_rounded;
      case 'local_fire_department':
      case 'whatshot':
        return Icons.local_fire_department_rounded;
      case 'bolt':
      case 'flash_on':
        return Icons.bolt_rounded;
      case 'auto_awesome':
      case 'sparkles':
        return Icons.auto_awesome_rounded;
      case 'home':
        return Icons.home_rounded;
      case 'person':
      case 'account_circle':
        return Icons.person_rounded;
      case 'notifications':
      case 'notifications_active':
        return Icons.notifications_rounded;
      case 'shopping_bag':
      case 'shopping_cart':
      case 'store':
        return Icons.shopping_bag_rounded;
      case 'inventory':
      case 'inventory_2':
        return Icons.inventory_2_rounded;
      case 'menu_book':
      case 'book':
        return Icons.menu_book_rounded;
      case 'music_note':
      case 'queue_music':
        return Icons.music_note_rounded;
      case 'map':
      case 'public':
        return Icons.map_rounded;
      case 'qr_code_scanner':
      case 'camera_alt':
        return Icons.qr_code_scanner_rounded;
      case 'assessment':
      case 'description':
        return Icons.assessment_rounded;
      case 'flag':
      case 'track_changes':
        return Icons.track_changes_rounded;
      default:
        return Icons.widgets_rounded;
    }
  }

  Widget _buildVectorIcon(DeckElement elem) {
    final rawStrokes = elem.props['iconStrokes'] as List? ?? [];
    final strokeColor = Color(elem.props['strokeColor'] as int? ?? 0xFF0052FF);
    final strokeWidth = (elem.props['strokeWidth'] as num?)?.toDouble() ?? 2.0;
    final isFilled = elem.props['isFilled'] == true;
    final fillColor = Color(elem.props['fillColor'] as int? ?? 0x00000000);

    return Container(
      width: elem.width,
      height: elem.height,
      decoration: elem.boxStyle.backgroundColor != Colors.transparent || elem.boxStyle.borderWidth > 0
          ? elem.boxStyle.toDecoration()
          : null,
      child: CustomPaint(
        size: Size(elem.width, elem.height),
        painter: _VectorIconElementPainter(
          rawStrokes: rawStrokes,
          strokeColor: strokeColor,
          strokeWidth: strokeWidth,
          isFilled: isFilled,
          fillColor: fillColor,
        ),
      ),
    );
  }

  Widget _buildFlowchart(DeckElement elem) {
    final isKiosk = elem.props['isKioskCarousel'] == true;
    if (isKiosk) {
      final stages = (elem.props['stages'] as List? ?? []);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: stages.map<Widget>((st) {
          final sMap = Map<String, dynamic>.from(st);
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          sMap['step'] ?? '',
                          style: const TextStyle(
                            color: Color(0xFF0052FF),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          sMap['badge'] ?? '',
                          style: const TextStyle(
                            color: Color(0xFF334155),
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    sMap['title'] ?? '',
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    sMap['sub'] ?? '',
                    style: const TextStyle(color: Color(0xFF64748B), fontSize: 10),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.tablet_mac, color: Colors.white, size: 36),
                            const SizedBox(height: 8),
                            Text(
                              sMap['title'] ?? '',
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...((sMap['features'] as List? ?? []).map((f) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle, color: Color(0xFF0052FF), size: 12),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                f.toString(),
                                style: const TextStyle(color: Color(0xFF334155), fontSize: 10),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Center(
                      child: Text(
                        sMap['interaction'] ?? '',
                        style: const TextStyle(
                          color: Color(0xFF0052FF),
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      );
    }

    final items = (elem.props['items'] as List? ?? []);
    return Column(
      children: items.map<Widget>((item) {
        final iMap = Map<String, dynamic>.from(item);
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  iMap['num'] ?? '01',
                  style: const TextStyle(
                    color: Color(0xFF0052FF),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  iMap['tag'] ?? '',
                  style: const TextStyle(
                    color: Color(0xFF0052FF),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      iMap['title'] ?? '',
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      iMap['desc'] ?? '',
                      style: const TextStyle(
                        color: Color(0xFF475569),
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMockupPlaceholder(DeckElement elem) {
    final title = elem.props['screenTitle'] ?? 'Mockup Screen';
    final showMascot = elem.props['showMascot'] == true;
    final imagePath = elem.props['imagePath'] as String?;

    if (imagePath != null && imagePath.isNotEmpty) {
      final file = File(imagePath);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius),
          child: Image.file(
            file,
            fit: BoxFit.contain,
          ),
        );
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF).withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
      ),
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 220,
              height: 420,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: const Color(0xFF475569), width: 4),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.phone_android, color: Colors.white, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '3D Perspective Rotated',
                      style: TextStyle(color: Color(0xFF06B6D4), fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),
            if (showMascot) ...[
              const SizedBox(width: 40),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF0052FF), width: 3),
                    ),
                    child: const Center(
                      child: Icon(Icons.cruelty_free, color: Color(0xFF0052FF), size: 64),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Passy (패시)',
                    style: TextStyle(color: Color(0xFF0F172A), fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    '시그니처 바보털 3D 마스코트',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 10),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildKpiStrip(DeckElement elem) {
    final header = elem.props['header'];
    final items = (elem.props['items'] as List? ?? []);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F6FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null) ...[
            Text(
              header,
              style: const TextStyle(
                color: Color(0xFF0052FF),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Expanded(
            child: Row(
              children: items.map<Widget>((item) {
                final iMap = Map<String, dynamic>.from(item);
                return Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      border: Border(
                        right: items.last == item
                            ? BorderSide.none
                            : const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          iMap['title'] ?? '',
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 10),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          iMap['val'] ?? '',
                          style: const TextStyle(
                            color: Color(0xFF0052FF),
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          iMap['sub'] ?? '',
                          style: const TextStyle(color: Color(0xFF475569), fontSize: 9.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesignTokens(DeckElement elem) {
    // 1. If this is a Flutter Source Spec card, render a Figma Dark Code Inspector
    final codePreview = elem.props['codePreview'] as String?;
    final sourceFile = elem.props['sourceFile'] as String?;
    final title = elem.props['title'] as String? ?? 'Flutter Source Inspector';
    final lineCount = elem.props['lineCount'] as String? ?? '';

    if (codePreview != null || sourceFile != null) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2C2C2C), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Code Inspector Header Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFF141414),
                borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
                border: Border(bottom: BorderSide(color: Color(0xFF2C2C2C))),
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFF5F56)),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFFBD2E)),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF27C93F)),
                  ),
                  const SizedBox(width: 14),
                  const Icon(Icons.code, color: Color(0xFF00E5FF), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFFE2E8F0),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'monospace',
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (lineCount.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF252525),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFF383838)),
                      ),
                      child: Text(
                        '$lineCount lines',
                        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontFamily: 'monospace'),
                      ),
                    ),
                ],
              ),
            ),
            // Code Preview Body
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                color: const Color(0xFF1E1E1E),
                child: SingleChildScrollView(
                  child: SelectableText(
                    codePreview ?? '// 소스 코드를 불러올 수 없습니다.',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: Color(0xFFCBD5E1),
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final colors = (elem.props['colors'] as List? ?? []);
    final typog = (elem.props['typography'] as List? ?? []);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2C2C2C)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Color Palette Tokens',
            style: TextStyle(color: Color(0xFFE2E8F0), fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            children: colors.map<Widget>((c) {
              final cMap = Map<String, dynamic>.from(c);
              final hex = cMap['hex'] as String;
              final color = Color(int.parse(hex.replaceFirst('#', '0xFF')));
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    children: [
                      Text(
                        cMap['name'].toString().split(' ').last,
                        style: TextStyle(
                          color: color.computeLuminance() > 0.5 ? Colors.black87 : Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                      ),
                      Text(
                        hex,
                        style: TextStyle(
                          color: color.computeLuminance() > 0.5 ? Colors.black54 : Colors.white70,
                          fontSize: 8,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Text(
            'Typography Scale Tokens',
            style: TextStyle(color: Color(0xFFE2E8F0), fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              children: typog.map<Widget>((t) {
                final tMap = Map<String, dynamic>.from(t);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 90,
                        child: Text(
                          tMap['level'] ?? '',
                          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(
                          tMap['size'] ?? '',
                          style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          tMap['sample'] ?? '',
                          style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDonutChart(DeckElement elem) {
    final title = elem.props['title'] ?? 'Metrics';
    final percentage = (elem.props['percentage'] as num? ?? 90).toDouble();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(color: Color(0xFF0F172A), fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 140,
                    height: 140,
                    child: CircularProgressIndicator(
                      value: percentage / 100,
                      strokeWidth: 16,
                      backgroundColor: const Color(0xFFEFF6FF),
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0052FF)),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$percentage%',
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Text(
                        'Compliant',
                        style: TextStyle(color: Color(0xFF64748B), fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _parseHexColor(String? hex, Color fallback) {
    if (hex == null || hex.isEmpty) return fallback;
    try {
      final clean = hex.replaceFirst('#', '');
      final full = clean.length == 6 ? 'FF$clean' : clean;
      return Color(int.parse(full, radix: 16));
    } catch (_) {
      return fallback;
    }
  }

  Gradient? _parseGradientFromProps(Map<String, dynamic> props, Color fallbackStart) {
    final rawColors = props['gradientColors'] as List?;
    if (rawColors != null && rawColors.length >= 2) {
      final colors = rawColors
          .map((e) => _parseHexColor(e.toString(), fallbackStart))
          .toList();
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      );
    }
    final gradEnd = props['gradientEnd'] as String?;
    if (gradEnd != null && gradEnd.isNotEmpty) {
      return LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [fallbackStart, _parseHexColor(gradEnd, fallbackStart)],
      );
    }
    return null;
  }

  static final Map<String, Uint8List> _liveImageBytesCache = {};

  Uint8List? _loadLiveImageBytes(String path) {
    final file = File(path);
    if (!file.existsSync()) return null;
    final key = '${path}_${file.lastModifiedSync().millisecondsSinceEpoch}';
    return _liveImageBytesCache.putIfAbsent(key, () => file.readAsBytesSync());
  }

  Widget _buildShape(DeckElement elem) {
    // 0. Live-captured Card / Button Box Overlay (transparent until user modifies color or borderRadius!)
    if (elem.props['isLiveBoxOverlay'] == true) {
      final origBg = elem.props['originalBgColorHex'] as String?;
      final rawRad = elem.props['originalBorderRadius'];
      final double? origRad = rawRad is double ? rawRad : (rawRad is int ? rawRad.toDouble() : null);
      final curBg = elem.boxStyle.backgroundColor.value.toRadixString(16).padLeft(8, '0').toUpperCase();
      final isModified = (origBg != null && origBg != curBg) ||
          (origRad != null && (elem.boxStyle.borderRadius - origRad).abs() >= 0.5);
      if (!isModified) {
        return Container(
          width: elem.width,
          height: elem.height,
          color: Colors.transparent,
        );
      }
      return Container(
        width: elem.width,
        height: elem.height,
        decoration: BoxDecoration(
          color: elem.boxStyle.backgroundColor.withOpacity(0.42),
          borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius),
          border: Border.all(color: elem.boxStyle.backgroundColor, width: 1.5),
        ),
      );
    }

    // 1. Mobile Device Frame (Flutter Page / Modal / BottomSheet)
    if (elem.props['isFlutterFrame'] == true) {
      final gradient = _parseGradientFromProps(elem.props, elem.boxStyle.backgroundColor);
      final screenshotPath = elem.props['screenshotPath'] as String?;
      final screenshotBytes = screenshotPath != null ? _loadLiveImageBytes(screenshotPath) : null;
      final category = elem.props['category'] as String? ?? 'page';

      return Container(
        width: elem.width,
        height: elem.height,
        decoration: BoxDecoration(
          color: gradient == null ? elem.boxStyle.backgroundColor : null,
          gradient: gradient,
          borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius),
          border: Border.all(
            color: elem.boxStyle.borderColor,
            width: elem.boxStyle.borderWidth > 0 ? elem.boxStyle.borderWidth : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.45),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular((elem.boxStyle.borderRadius - 2.0).clamp(0, 60)),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (screenshotBytes != null)
                Image.memory(
                  screenshotBytes,
                  width: elem.width,
                  height: elem.height,
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.high,
                ),
              // Subtle Dynamic Island pill for synthetic mobile pages only (do not obscure live-captured app bar)
              if (category == 'page' && elem.props['isLiveCaptured'] != true)
                Positioned(
                  top: 10,
                  left: (elem.width - 96) / 2,
                  child: Container(
                    width: 96,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // 2. Mobile Status Bar (9:41 + signal/wifi/battery)
    if (elem.props['isStatusBar'] == true) {
      final textColor = elem.textStyle.color;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              elem.props['title'] as String? ?? '9:41',
              style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w700),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.signal_cellular_alt_rounded, size: 13, color: textColor),
                const SizedBox(width: 4),
                Icon(Icons.wifi_rounded, size: 13, color: textColor),
                const SizedBox(width: 4),
                Icon(Icons.battery_full_rounded, size: 15, color: textColor),
              ],
            ),
          ],
        ),
      );
    }

    // 3. Mobile App Bar / Header Bar
    if (elem.props['isHeaderBar'] == true) {
      final title = elem.props['title'] as String? ?? '';
      final subtitle = elem.props['subtitle'] as String? ?? '';
      final assetImagePath = elem.props['assetImagePath'] as String?;
      final leadingIcon = elem.props['leadingIcon'] as String?;
      final actions = (elem.props['actions'] as List? ?? []).map((e) => e.toString()).toList();
      final textColor = elem.textStyle.color;
      final isDarkBg = elem.boxStyle.backgroundColor.computeLuminance() < 0.5 &&
          elem.boxStyle.backgroundColor != Colors.transparent;
      final subColor = textColor.withOpacity(0.65);

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: elem.boxStyle.backgroundColor,
          borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius),
          border: elem.boxStyle.borderWidth > 0
              ? Border.all(color: elem.boxStyle.borderColor, width: elem.boxStyle.borderWidth)
              : null,
        ),
        child: Row(
          children: [
            if (assetImagePath != null && File(assetImagePath).existsSync()) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.file(
                  File(assetImagePath),
                  width: 32,
                  height: 32,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
            ] else if (leadingIcon != null && leadingIcon.isNotEmpty) ...[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFF0051FF).withOpacity(0.16),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(_resolveIconData(leadingIcon), size: 18, color: const Color(0xFF00D2FF)),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: TextStyle(color: subColor, fontSize: 10, fontWeight: FontWeight.w500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            ...actions.take(3).map(
              (act) => Container(
                margin: const EdgeInsets.only(left: 6),
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isDarkBg ? Colors.white.withOpacity(0.07) : textColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(_resolveIconData(act), size: 16, color: textColor.withOpacity(0.85)),
              ),
            ),
          ],
        ),
      );
    }

    // 4. Mobile UI Card (Hero Gradient Card, Stat Card, Key-Value Preview Card, Quick Action Tile)
    if (elem.props['isCard'] == true) {
      final gradient = _parseGradientFromProps(elem.props, elem.boxStyle.backgroundColor);
      final title = elem.props['title'] as String? ?? '';
      final subtitle = elem.props['subtitle'] as String? ?? '';
      final badge = elem.props['badge'] as String? ?? '';
      final cardIcon = elem.props['cardIcon'] as String?;
      final accentColor = _parseHexColor(elem.props['accentColor'] as String?, const Color(0xFF0051FF));
      final rows = (elem.props['rows'] as List? ?? []);
      final highlightLabel = elem.props['highlightLabel'] as String? ?? '';
      final highlightValue = elem.props['highlightValue'] as String? ?? '';
      final isCompactTile = elem.props['isCompactTile'] == true;
      final textColor = elem.textStyle.color;

      return Container(
        padding: EdgeInsets.all(elem.boxStyle.padding > 0 ? elem.boxStyle.padding : 14),
        decoration: BoxDecoration(
          color: gradient == null ? elem.boxStyle.backgroundColor : null,
          gradient: gradient,
          borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius > 0 ? elem.boxStyle.borderRadius : 18),
          border: elem.boxStyle.borderWidth > 0
              ? Border.all(color: elem.boxStyle.borderColor, width: elem.boxStyle.borderWidth)
              : null,
          boxShadow: elem.boxStyle.hasShadow
              ? [
                  BoxShadow(
                    color: (gradient != null ? accentColor : Colors.black).withOpacity(0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: isCompactTile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (cardIcon != null && cardIcon.isNotEmpty)
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(_resolveIconData(cardIcon), size: 18, color: accentColor),
                    ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(color: textColor, fontSize: 12.5, fontWeight: FontWeight.w800),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(color: textColor.withOpacity(0.65), fontSize: 10),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (cardIcon != null && cardIcon.isNotEmpty) ...[
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: gradient != null
                                ? Colors.white.withOpacity(0.2)
                                : accentColor.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _resolveIconData(cardIcon),
                            size: 18,
                            color: gradient != null ? Colors.white : accentColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (badge.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.only(bottom: 3),
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: gradient != null
                                      ? Colors.white.withOpacity(0.22)
                                      : accentColor.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  badge,
                                  style: TextStyle(
                                    color: gradient != null ? Colors.white : accentColor,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            if (title.isNotEmpty)
                              Text(
                                title,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: elem.textStyle.fontSize > 0 ? elem.textStyle.fontSize : 14,
                                  fontWeight: FontWeight.w800,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: textColor.withOpacity(0.75),
                        fontSize: 11,
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (rows.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: gradient != null
                            ? Colors.black.withOpacity(0.18)
                            : Colors.black.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: rows.take(4).map<Widget>((r) {
                          final map = Map<String, dynamic>.from(r as Map);
                          final label = map['label']?.toString() ?? '';
                          final val = map['value']?.toString() ?? '';
                          final valColor = _parseHexColor(map['valueColor']?.toString(), textColor);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      color: textColor.withOpacity(0.7),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  val,
                                  style: TextStyle(
                                    color: valColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  if (highlightLabel.isNotEmpty || highlightValue.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: accentColor.withOpacity(0.35)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            highlightLabel,
                            style: TextStyle(color: accentColor, fontSize: 11, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            highlightValue,
                            style: TextStyle(color: accentColor, fontSize: 12, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
      );
    }

    // 5. Mobile CTA Button / FAB / Pill Button
    if (elem.props['isButton'] == true) {
      final gradient = _parseGradientFromProps(elem.props, elem.boxStyle.backgroundColor);
      final title = elem.props['title'] as String? ?? elem.name;
      final btnIcon = elem.props['btnIcon'] as String?;

      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: elem.boxStyle.padding > 0 ? elem.boxStyle.padding : 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: gradient == null ? elem.boxStyle.backgroundColor : null,
          gradient: gradient,
          borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius > 0 ? elem.boxStyle.borderRadius : 14),
          border: elem.boxStyle.borderWidth > 0
              ? Border.all(color: elem.boxStyle.borderColor, width: elem.boxStyle.borderWidth)
              : null,
          boxShadow: elem.boxStyle.hasShadow
              ? [
                  BoxShadow(
                    color: elem.boxStyle.backgroundColor.withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.max,
          children: [
            if (btnIcon != null && btnIcon.isNotEmpty) ...[
              Icon(_resolveIconData(btnIcon), size: 17, color: elem.textStyle.color),
              const SizedBox(width: 7),
            ],
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  color: elem.textStyle.color,
                  fontSize: elem.textStyle.fontSize > 0 ? elem.textStyle.fontSize : 13,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }

    // 6. Mobile Bottom Navigation Bar
    if (elem.props['isBottomBar'] == true) {
      final tabs = (elem.props['tabs'] as List? ?? []);
      final accent = _parseHexColor(elem.props['accentColor'] as String?, const Color(0xFF0051FF));
      final textColor = elem.textStyle.color;

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: elem.boxStyle.backgroundColor,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(elem.boxStyle.borderRadius)),
          border: Border(top: BorderSide(color: elem.boxStyle.borderColor, width: 1)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(tabs.length, (i) {
            final t = Map<String, dynamic>.from(tabs[i] as Map);
            final active = i == 0;
            final color = active ? accent : textColor.withOpacity(0.5);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_resolveIconData(t['icon']?.toString() ?? 'home'), size: 19, color: color),
                const SizedBox(height: 2),
                Text(
                  t['label']?.toString() ?? '',
                  style: TextStyle(color: color, fontSize: 9.5, fontWeight: active ? FontWeight.w800 : FontWeight.w500),
                ),
              ],
            );
          }),
        ),
      );
    }

    // 7. Standalone Icon Shape
    final iconVal = elem.props['icon'] as String? ?? (elem.iconName.isNotEmpty ? elem.iconName : null);
    if (iconVal != null && iconVal.isNotEmpty) {
      final iconData = _resolveIconData(iconVal);
      final showBox = elem.props['transparentBg'] != true &&
          (elem.boxStyle.backgroundColor != Colors.transparent || elem.boxStyle.borderWidth > 0);
      return Container(
        width: elem.width,
        height: elem.height,
        padding: EdgeInsets.all(elem.boxStyle.padding),
        decoration: showBox ? elem.boxStyle.toDecoration() : null,
        child: Center(
          child: Icon(
            iconData,
            size: elem.textStyle.fontSize > 0 ? elem.textStyle.fontSize : (elem.height * 0.65).clamp(16.0, 120.0),
            color: elem.textStyle.color,
          ),
        ),
      );
    }

    final num = elem.props['num'] as String?;
    final tag = elem.props['tag'] as String?;
    final title = elem.props['title'] as String? ?? elem.name;
    final desc = elem.props['desc'] as String?;

    return Container(
      padding: EdgeInsets.all(elem.boxStyle.padding),
      decoration: elem.boxStyle.toDecoration(),
      child: num != null || tag != null
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (num != null && num.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      num,
                      style: const TextStyle(
                        color: Color(0xFF0052FF),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                if (tag != null && tag.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      tag,
                      style: const TextStyle(
                        color: Color(0xFF0052FF),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: elem.textStyle.fontSize > 16 || elem.textStyle.letterSpacing != 0.0 || elem.textStyle.height != 1.4
                            ? elem.textStyle.toTextStyle()
                            : TextStyle(
                                fontFamily: elem.textStyle.fontFamily,
                                color: elem.textStyle.color,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                      ),
                      if (desc != null && desc.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          desc,
                          style: const TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: elem.textStyle.toTextStyle(),
                ),
                if (desc != null && desc.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    desc,
                    style: const TextStyle(color: Color(0xFF64748B), fontSize: 13, height: 1.5),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _buildStatCard(DeckElement elem) {
    final title = elem.props['title'] as String? ?? 'METRIC';
    final val = elem.props['val'] as String? ?? '-';
    final sub = elem.props['sub'] as String? ?? '';

    final isDark = elem.boxStyle.backgroundColor.computeLuminance() < 0.2;

    return Container(
      padding: EdgeInsets.all(elem.boxStyle.padding),
      decoration: elem.boxStyle.toDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            val,
            style: TextStyle(
              color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0052FF),
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: TextStyle(
              color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
              fontSize: 9.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

    // Drag-and-drop helpers for Figma-style nesting & reordering
  DeckElement? _findParentOf(List<DeckElement> elements, DeckElement target) {
    for (final elem in elements) {
      if (elem.children.any((c) => c.id == target.id)) return elem;
      final found = _findParentOf(elem.children, target);
      if (found != null) return found;
    }
    return null;
  }

  void _reorderOrMoveChild(DeckElement container, DeckElement draggedItem, int targetIndex) {
    if (container.id == draggedItem.id) return;
    setState(() {
      final oldParent = _findParentOf(widget.slide.elements, draggedItem);
      if (oldParent != null) {
        oldParent.children.removeWhere((c) => c.id == draggedItem.id);
        oldParent.applyAutoLayout();
      } else {
        widget.slide.elements.removeWhere((e) => e.id == draggedItem.id);
      }

      final insertIdx = targetIndex.clamp(0, container.children.length);
      container.children.insert(insertIdx, draggedItem);
      container.applyAutoLayout();
      widget.onElementSelected(draggedItem);
    });
    widget.onSlideModified();
  }

    Widget _buildGroup(DeckElement elem) {
    if (elem.children.isEmpty) {
      return DragTarget<DeckElement>(
        onWillAcceptWithDetails: (details) => details.data.id != elem.id,
        onAcceptWithDetails: (details) {
          _reorderOrMoveChild(elem, details.data, 0);
        },
        builder: (context, candidateData, rejectedData) {
          final isHovered = candidateData.isNotEmpty;
          return Container(
            decoration: BoxDecoration(
              color: isHovered ? const Color(0xFF0052FF).withOpacity(0.08) : Colors.transparent,
              border: Border.all(
                color: isHovered ? const Color(0xFF0052FF) : const Color(0xFF38BDF8).withOpacity(0.4),
                width: isHovered ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius),
            ),
            child: Center(
              child: Text(
                isHovered ? '여기에 드롭하여 요소 추가' : elem.name,
                style: const TextStyle(color: Color(0xFF0284C7), fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          );
        },
      );
    }

    if (elem.autoLayoutDirection == AutoLayoutDirection.horizontal) {
      final childrenList = <Widget>[];
      // 1. Drop target before the first item (Index 0)
      childrenList.add(_buildBetweenGapDropZone(elem, 0, isHorizontal: true));

      for (int idx = 0; idx < elem.children.length; idx++) {
        // Child item wrapper
        childrenList.add(_buildAutoLayoutChildWrapper(elem, elem.children[idx], idx));
        // Drop target between item idx and idx+1 (Index idx + 1)
        childrenList.add(_buildBetweenGapDropZone(elem, idx + 1, isHorizontal: true));
      }

      return Padding(
        padding: EdgeInsets.all(elem.autoLayoutPadding),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: childrenList,
          ),
        ),
      );
    } else if (elem.autoLayoutDirection == AutoLayoutDirection.vertical) {
      final childrenList = <Widget>[];
      // 1. Drop target before the first item (Index 0)
      childrenList.add(_buildBetweenGapDropZone(elem, 0, isHorizontal: false));

      for (int idx = 0; idx < elem.children.length; idx++) {
        // Child item wrapper
        childrenList.add(_buildAutoLayoutChildWrapper(elem, elem.children[idx], idx));
        // Drop target between item idx and idx+1 (Index idx + 1)
        childrenList.add(_buildBetweenGapDropZone(elem, idx + 1, isHorizontal: false));
      }

      return Padding(
        padding: EdgeInsets.all(elem.autoLayoutPadding),
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: childrenList,
          ),
        ),
      );
    }

    // Freeform absolute children
    return Stack(
      children: elem.children.map((child) {
        final isChildSelected = widget.selectedElement?.id == child.id;
        return Positioned(
          left: child.x,
          top: child.y,
          width: child.width,
          height: child.height,
          child: GestureDetector(
            onTap: () => widget.onElementSelected(child),
            onPanUpdate: child.isLocked
                ? null
                : (details) {
                    setState(() {
                      child.x += details.delta.dx;
                      child.y += details.delta.dy;
                    });
                    widget.onSlideModified();
                  },
            child: Container(
              decoration: BoxDecoration(
                border: isChildSelected
                    ? Border.all(color: const Color(0xFF0052FF), width: 2)
                    : null,
              ),
              child: _buildInnerElement(child),
            ),
          ),
        );
      }).toList(),
    );
  }

  /// Gap Drop Zone between elements for Figma-style precision insertion
  Widget _buildBetweenGapDropZone(DeckElement parent, int insertIndex, {required bool isHorizontal}) {
    final gapSize = (parent.autoLayoutSpacing > 8.0 ? parent.autoLayoutSpacing : 12.0);

    return DragTarget<DeckElement>(
      onWillAcceptWithDetails: (details) => true,
      onAcceptWithDetails: (details) {
        _reorderOrMoveChild(parent, details.data, insertIndex);
      },
      builder: (context, candidateData, rejectedData) {
        final isHovered = candidateData.isNotEmpty;

        if (isHorizontal) {
          return AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: isHovered ? (gapSize + 16.0) : gapSize,
            height: parent.height > 30 ? (parent.height * 0.8) : 32.0,
            alignment: Alignment.center,
            child: isHovered
                ? Container(
                    width: 4,
                    height: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0052FF),
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x660052FF),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          );
        } else {
          return AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: isHovered ? (gapSize + 16.0) : gapSize,
            width: parent.width > 50 ? (parent.width * 0.9) : 60.0,
            alignment: Alignment.center,
            child: isHovered
                ? Container(
                    height: 4,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0052FF),
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x660052FF),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          );
        }
      },
    );
  }

  Widget _buildAutoLayoutChildWrapper(DeckElement parent, DeckElement child, int index) {
    final isChildSelected = widget.selectedElement?.id == child.id;

    return DragTarget<DeckElement>(
      onWillAcceptWithDetails: (details) => details.data.id != child.id,
      onAcceptWithDetails: (details) {
        _reorderOrMoveChild(parent, details.data, index);
      },
      builder: (context, candidateData, rejectedData) {
        final isTargetHovered = candidateData.isNotEmpty;

        Widget contentWidget = Container(
          decoration: BoxDecoration(
            border: isTargetHovered
                ? Border.all(color: const Color(0xFF3B82F6), width: 2)
                : (isChildSelected
                    ? Border.all(color: const Color(0xFF0052FF), width: 2)
                    : null),
          ),
          child: SizedBox(
            width: child.width,
            height: child.height,
            child: _buildInnerElement(child),
          ),
        );

        return Draggable<DeckElement>(
          data: child,
          feedback: Material(
            color: Colors.transparent,
            elevation: 8,
            child: Opacity(
              opacity: 0.9,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFF0052FF), width: 2),
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: const [
                    BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6)),
                  ],
                ),
                child: SizedBox(
                  width: child.width,
                  height: child.height,
                  child: _buildInnerElement(child),
                ),
              ),
            ),
          ),
          childWhenDragging: Opacity(
            opacity: 0.2,
            child: contentWidget,
          ),
          child: GestureDetector(
            onTap: () => widget.onElementSelected(child),
            onDoubleTap: () => _startEditing(child),
            behavior: HitTestBehavior.opaque,
            child: contentWidget,
          ),
        );
      },
    );
  }
}

class _FigmaLayoutGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Figma 12-Column Grid (Electric Red/Pink Transparent Overlay)
    const columns = 12;
    const gutter = 20.0;
    const margin = 100.0;
    final totalWidth = size.width - (margin * 2);
    final colWidth = (totalWidth - (gutter * (columns - 1))) / columns;

    final colPaint = Paint()
      ..color = const Color(0xFFFF0055).withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < columns; i++) {
      final left = margin + (i * (colWidth + gutter));
      canvas.drawRect(Rect.fromLTWH(left, 0, colWidth, size.height), colPaint);
    }

    // 2. Figma 8pt Baseline Grid Lines
    final linePaint = Paint()
      ..color = const Color(0xFFFF0055).withValues(alpha: 0.12)
      ..strokeWidth = 1.0;

    for (double y = 0; y < size.height; y += 40.0) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _VectorIconElementPainter extends CustomPainter {
  final List rawStrokes;
  final Color strokeColor;
  final double strokeWidth;
  final bool isFilled;
  final Color fillColor;

  _VectorIconElementPainter({
    required this.rawStrokes,
    required this.strokeColor,
    required this.strokeWidth,
    required this.isFilled,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    final vectorPaint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth * (scale / 16.0).clamp(1.0, 8.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = isFilled ? PaintingStyle.fill : PaintingStyle.stroke;

    for (final stroke in rawStrokes) {
      if (stroke is! List || stroke.isEmpty) continue;
      final path = Path();
      final first = stroke.first as Map;
      path.moveTo((first['x'] as num).toDouble() * scale, (first['y'] as num).toDouble() * scale);
      for (int i = 1; i < stroke.length; i++) {
        final pt = stroke[i] as Map;
        path.lineTo((pt['x'] as num).toDouble() * scale, (pt['y'] as num).toDouble() * scale);
      }
      canvas.drawPath(path, vectorPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _VectorIconElementPainter old) => true;
}

class _FigmaSmartGuidesPainter extends CustomPainter {
  final List<double> guideX;
  final List<double> guideY;
  final DeckElement? selected;
  final DeckElement? hovered;
  final bool showAltMeasure;

  _FigmaSmartGuidesPainter({
    required this.guideX,
    required this.guideY,
    required this.selected,
    required this.hovered,
    required this.showAltMeasure,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final redPaint = Paint()
      ..color = const Color(0xFFFF3B30)
      ..strokeWidth = 1.4;

    for (final x in guideX) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), redPaint);
    }
    for (final y in guideY) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), redPaint);
    }

    // Alt-hover pixel spacing measurement between selected & hovered elements
    if (showAltMeasure && selected != null && hovered != null && selected!.id != hovered!.id) {
      final a = Rect.fromLTWH(selected!.x, selected!.y, selected!.width, selected!.height);
      final b = Rect.fromLTWH(hovered!.x, hovered!.y, hovered!.width, hovered!.height);

      // Horizontal gap
      if (b.left >= a.right) {
        final dist = (b.left - a.right).round();
        final y = (a.center.dy + b.center.dy) / 2;
        _drawMeasure(canvas, Offset(a.right, y), Offset(b.left, y), '${dist}px', redPaint);
      } else if (a.left >= b.right) {
        final dist = (a.left - b.right).round();
        final y = (a.center.dy + b.center.dy) / 2;
        _drawMeasure(canvas, Offset(b.right, y), Offset(a.left, y), '${dist}px', redPaint);
      }

      // Vertical gap
      if (b.top >= a.bottom) {
        final dist = (b.top - a.bottom).round();
        final x = (a.center.dx + b.center.dx) / 2;
        _drawMeasure(canvas, Offset(x, a.bottom), Offset(x, b.top), '${dist}px', redPaint);
      } else if (a.top >= b.bottom) {
        final dist = (a.top - b.bottom).round();
        final x = (a.center.dx + b.center.dx) / 2;
        _drawMeasure(canvas, Offset(x, b.bottom), Offset(x, a.top), '${dist}px', redPaint);
      }
    }
  }

  void _drawMeasure(Canvas canvas, Offset p1, Offset p2, String label, Paint paint) {
    canvas.drawLine(p1, p2, paint);
    final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
    final tp = TextPainter(
      text: TextSpan(text: label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: mid, width: tp.width + 10, height: tp.height + 4),
      const Radius.circular(3),
    );
    canvas.drawRRect(pill, Paint()..color = const Color(0xFFFF3B30));
    tp.paint(canvas, Offset(mid.dx - tp.width / 2, mid.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _FigmaSmartGuidesPainter oldDelegate) => true;
}

class _FigmaRulerPainter extends CustomPainter {
  final bool isHorizontal;
  final double zoom;

  _FigmaRulerPainter({required this.isHorizontal, required this.zoom});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xCC242426));
    final tickPaint = Paint()..color = const Color(0xFF525252)..strokeWidth = 1;
    final step = (100.0 * zoom).clamp(40.0, 140.0);
    final maxLen = isHorizontal ? size.width : size.height;

    for (double p = 0; p < maxLen; p += step) {
      final pxVal = (p / zoom).round();
      if (isHorizontal) {
        canvas.drawLine(Offset(p, size.height - 6), Offset(p, size.height), tickPaint);
        final tp = TextPainter(
          text: TextSpan(text: '$pxVal', style: const TextStyle(color: Color(0xFF8C8C8C), fontSize: 8.5)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(p + 3, 2));
      } else {
        canvas.drawLine(Offset(size.width - 6, p), Offset(size.width, p), tickPaint);
        final tp = TextPainter(
          text: TextSpan(text: '$pxVal', style: const TextStyle(color: Color(0xFF8C8C8C), fontSize: 8)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(2, p + 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FigmaRulerPainter oldDelegate) => oldDelegate.zoom != zoom;
}

class _CanvasMinimapPainter extends CustomPainter {
  final DeckSlide slide;
  final String? selectedId;

  _CanvasMinimapPainter({required this.slide, required this.selectedId});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 1920.0;
    final sy = size.height / 1080.0;

    canvas.drawRect(Offset.zero & size, Paint()..color = slide.backgroundColor.withValues(alpha: 0.2));
    for (final e in slide.elements.where((x) => x.isVisible)) {
      final isSel = e.id == selectedId;
      final r = Rect.fromLTWH(e.x * sx, e.y * sy, (e.width * sx).clamp(2.0, size.width), (e.height * sy).clamp(2.0, size.height));
      canvas.drawRect(
        r,
        Paint()..color = isSel ? const Color(0xFF0C8CE9) : const Color(0xFF64748B).withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CanvasMinimapPainter oldDelegate) => true;
}

/// Crisp vector Figma Hand cursor (Open palm when hovering, Closed fist when grabbing)
/// Guarantees authentic hand pointer visuals on Windows where Win32 lacks native grab/grabbing cursors.
class _FigmaHandCursorPainter extends CustomPainter {
  final bool isGrabbing;
  const _FigmaHandCursorPainter({required this.isGrabbing});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 28.0;
    canvas.save();
    canvas.scale(s, s);

    final path = Path();
    if (!isGrabbing) {
      // Open 5-finger Figma Hand silhouette
      path.moveTo(10.5, 24.0);
      path.cubicTo(7.5, 24.0, 5.5, 21.5, 4.5, 18.5);
      path.lineTo(2.4, 13.8);
      path.cubicTo(1.9, 12.6, 2.5, 11.2, 3.8, 11.0);
      path.cubicTo(4.8, 10.8, 5.8, 11.4, 6.4, 12.4);
      path.lineTo(8.0, 15.0);
      path.lineTo(8.0, 6.2);
      path.cubicTo(8.0, 5.0, 9.0, 4.2, 10.0, 4.2);
      path.cubicTo(11.0, 4.2, 11.8, 5.0, 11.8, 6.2);
      path.lineTo(11.8, 11.2);
      path.lineTo(12.2, 4.2);
      path.cubicTo(12.2, 3.0, 13.1, 2.2, 14.2, 2.2);
      path.cubicTo(15.2, 2.2, 16.0, 3.0, 16.0, 4.2);
      path.lineTo(16.0, 11.2);
      path.lineTo(16.4, 5.2);
      path.cubicTo(16.4, 4.0, 17.3, 3.2, 18.4, 3.2);
      path.cubicTo(19.4, 3.2, 20.2, 4.0, 20.2, 5.2);
      path.lineTo(20.2, 12.0);
      path.lineTo(20.6, 8.0);
      path.cubicTo(20.6, 6.9, 21.4, 6.2, 22.4, 6.2);
      path.cubicTo(23.4, 6.2, 24.2, 7.0, 24.2, 8.2);
      path.lineTo(24.0, 16.5);
      path.cubicTo(23.8, 21.0, 20.5, 24.0, 16.5, 24.0);
      path.close();
    } else {
      // Closed grabbing fist silhouette
      path.moveTo(10.0, 23.0);
      path.cubicTo(6.8, 23.0, 4.5, 20.2, 4.5, 16.5);
      path.lineTo(4.5, 12.5);
      path.cubicTo(4.5, 10.8, 5.8, 9.6, 7.4, 9.8);
      path.lineTo(8.2, 10.0);
      path.lineTo(8.2, 8.6);
      path.cubicTo(8.2, 7.3, 9.3, 6.4, 10.6, 6.4);
      path.cubicTo(11.6, 6.4, 12.3, 7.0, 12.6, 7.8);
      path.cubicTo(13.0, 6.8, 13.9, 6.2, 15.0, 6.2);
      path.cubicTo(16.1, 6.2, 17.0, 6.9, 17.3, 7.9);
      path.cubicTo(17.7, 7.1, 18.5, 6.6, 19.5, 6.6);
      path.cubicTo(20.8, 6.6, 21.8, 7.6, 21.8, 9.0);
      path.lineTo(21.8, 10.2);
      path.cubicTo(22.9, 10.3, 23.8, 11.2, 23.8, 12.5);
      path.lineTo(23.6, 16.8);
      path.cubicTo(23.4, 20.6, 20.4, 23.0, 16.4, 23.0);
      path.close();
    }

    // Soft drop shadow for visibility on both white artboards and dark infinite canvas
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.65), 3.0, false);

    // White outer border (Figma pointer style)
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    // Dark charcoal fill
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF18181B)
        ..style = PaintingStyle.fill,
    );

    // Subtle knuckle crease lines when grabbing
    if (isGrabbing) {
      final crease = Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(11.8, 9.0), const Offset(11.8, 13.2), crease);
      canvas.drawLine(const Offset(15.6, 8.8), const Offset(15.6, 13.2), crease);
      canvas.drawLine(const Offset(19.2, 9.2), const Offset(19.2, 13.2), crease);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FigmaHandCursorPainter oldDelegate) => oldDelegate.isGrabbing != isGrabbing;
}
