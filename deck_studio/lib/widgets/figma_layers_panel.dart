import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/deck_model.dart';

class FigmaLayersPanel extends StatefulWidget {
  final DeckSlide slide;
  final DeckElement? selectedElement;
  final Set<String> selectedElementIds;
  final ValueChanged<DeckElement?> onElementSelected;
  final ValueChanged<Set<String>>? onMultiSelectChanged;
  final VoidCallback onSlideModified;
  final VoidCallback onGroupSelected;
  final VoidCallback onUngroupSelected;
  final VoidCallback? onCopySelected;
  final VoidCallback? onPasteSelected;
  final bool canPaste;
  final VoidCallback? onToggleMainComponent;

  const FigmaLayersPanel({
    super.key,
    required this.slide,
    required this.selectedElement,
    this.selectedElementIds = const {},
    required this.onElementSelected,
    this.onMultiSelectChanged,
    required this.onSlideModified,
    required this.onGroupSelected,
    required this.onUngroupSelected,
    this.onCopySelected,
    this.onPasteSelected,
    this.canPaste = false,
    this.onToggleMainComponent,
  });

  @override
  State<FigmaLayersPanel> createState() => _FigmaLayersPanelState();
}

class _FigmaLayersPanelState extends State<FigmaLayersPanel> {
  final Set<String> _expandedGroupIds = {};

  IconData _getElementIcon(ElementType type) {
    switch (type) {
      case ElementType.group:
        return Icons.folder_outlined;
      case ElementType.text:
        return Icons.text_fields;
      case ElementType.header:
        return Icons.subtitles_outlined;
      case ElementType.statCard:
        return Icons.analytics_outlined;
      case ElementType.shape:
        return Icons.crop_square_outlined;
      case ElementType.mockupPlaceholder:
        return Icons.phone_android;
      case ElementType.designTokens:
        return Icons.palette_outlined;
      case ElementType.flowchart:
        return Icons.account_tree_outlined;
      case ElementType.kpiStrip:
        return Icons.view_column_outlined;
      default:
        return Icons.widgets_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF2C2C2C), // Figma UI3 Floating Panel Surface
      ),
      child: Column(
        children: [
          // Header: Layers title + subtle monochrome actions
          Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF383838))),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Layers',
                    style: TextStyle(
                      color: Color(0xFFE5E5E5),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (widget.onToggleMainComponent != null)
                  IconButton(
                    icon: Icon(
                      Icons.diamond_outlined,
                      size: 13,
                      color: widget.selectedElement?.isComponent == true
                          ? const Color(0xFF9747FF)
                          : const Color(0xFF999999),
                    ),
                    tooltip: widget.selectedElement?.isComponent == true
                        ? 'Detach Main Component'
                        : 'Create Component (Ctrl+Alt+K)',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                    onPressed: widget.selectedElement != null ? widget.onToggleMainComponent : null,
                  ),
                IconButton(
                  icon: const Icon(Icons.folder_outlined, size: 13, color: Color(0xFF999999)),
                  tooltip: 'Group selection (Ctrl+G)',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                  onPressed: widget.onGroupSelected,
                ),
                IconButton(
                  icon: const Icon(Icons.call_split, size: 13, color: Color(0xFF999999)),
                  tooltip: 'Ungroup (Ctrl+Shift+G)',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                  onPressed: widget.onUngroupSelected,
                ),
              ],
            ),
          ),

          // Layer item list (Z-index order from top to bottom)
          Expanded(
            child: widget.slide.elements.isEmpty
                ? const Center(
                    child: Text(
                      'No layers',
                      style: TextStyle(color: Color(0xFF7A7A7A), fontSize: 11),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    children: widget.slide.elements.reversed.map((elem) {
                      return _buildElementTreeItem(elem, depth: 0);
                    }).toList(),
                  ),
          ),

          // Minimal footer
          Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: const BoxDecoration(
              color: Color(0xFF282828),
              border: Border(top: BorderSide(color: Color(0xFF383838))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${widget.slide.elements.length} layers',
                  style: const TextStyle(color: Color(0xFF8C8C8C), fontSize: 10.5),
                ),
                Flexible(
                  child: Text(
                    widget.selectedElement != null ? widget.selectedElement!.name : '',
                    style: const TextStyle(color: Color(0xFF0C8CE9), fontSize: 10.5, fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildElementTreeItem(DeckElement elem, {int depth = 0}) {
    final hasChildren = elem.children.isNotEmpty;
    final isExpanded = _expandedGroupIds.contains(elem.id) || depth > 0;
    final isSelected = widget.selectedElement?.id == elem.id ||
        widget.selectedElementIds.contains(elem.id);
    final isAutoLayout = elem.autoLayoutDirection != AutoLayoutDirection.none;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: EdgeInsets.only(left: 6.0 + (depth * 14.0), right: 6.0, top: 1.0, bottom: 1.0),
          decoration: BoxDecoration(
            color: isSelected
                ? (elem.isComponent || elem.componentId != null
                    ? const Color(0xFF9747FF).withValues(alpha: 0.24)
                    : const Color(0xFF0C8CE9).withValues(alpha: 0.24))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () {
                final isCtrl = HardwareKeyboard.instance.isControlPressed ||
                    HardwareKeyboard.instance.isMetaPressed;
                final isShift = HardwareKeyboard.instance.isShiftPressed;

                if ((isCtrl || isShift) && widget.onMultiSelectChanged != null) {
                  final newSet = Set<String>.from(widget.selectedElementIds);
                  if (newSet.contains(elem.id)) {
                    newSet.remove(elem.id);
                  } else {
                    newSet.add(elem.id);
                  }
                  widget.onMultiSelectChanged!(newSet);
                  widget.onElementSelected(newSet.isNotEmpty ? elem : null);
                } else {
                  if (widget.onMultiSelectChanged != null) {
                    widget.onMultiSelectChanged!({elem.id});
                  }
                  widget.onElementSelected(elem);
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                child: Row(
                  children: [
                    // Expand/Collapse Chevron for groups
                    if (hasChildren)
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            if (_expandedGroupIds.contains(elem.id)) {
                              _expandedGroupIds.remove(elem.id);
                            } else {
                              _expandedGroupIds.add(elem.id);
                            }
                          });
                        },
                        child: Icon(
                          isExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right,
                          color: const Color(0xFF94A3B8),
                          size: 16,
                        ),
                      )
                    else
                      const SizedBox(width: 8),

                    // Icon (Figma Component: Purple Diamond / Instance: Empty Diamond)
                    Icon(
                      elem.isComponent
                          ? Icons.auto_awesome
                          : (elem.componentId != null
                              ? Icons.diamond_outlined
                              : (hasChildren
                                  ? (isAutoLayout ? Icons.view_stream : Icons.folder_outlined)
                                  : _getElementIcon(elem.type))),
                      color: elem.isComponent
                          ? const Color(0xFFA78BFA)
                          : (elem.componentId != null
                              ? const Color(0xFF60A5FA)
                              : (isSelected
                                  ? const Color(0xFF38BDF8)
                                  : (elem.isVisible ? const Color(0xFF94A3B8) : const Color(0xFF475569)))),
                      size: 14,
                    ),
                    const SizedBox(width: 6),

                    // Name & AutoLayout badge
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              elem.name,
                              style: TextStyle(
                                color: elem.isVisible
                                    ? (isSelected ? Colors.white : const Color(0xFFE2E8F0))
                                    : const Color(0xFF64748B),
                                fontSize: 11,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isAutoLayout) ...[
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0284C7).withOpacity(0.3),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                elem.autoLayoutDirection == AutoLayoutDirection.horizontal ? 'H' : 'V',
                                style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 8.5, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Lock button
                    IconButton(
                      icon: Icon(
                        elem.isLocked ? Icons.lock : Icons.lock_open,
                        size: 12,
                        color: elem.isLocked ? const Color(0xFFF59E0B) : const Color(0xFF475569),
                      ),
                      tooltip: elem.isLocked ? '잠금 해제' : '잠금',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      onPressed: () {
                        elem.isLocked = !elem.isLocked;
                        widget.onSlideModified();
                      },
                    ),

                    // Visibility button
                    IconButton(
                      icon: Icon(
                        elem.isVisible ? Icons.visibility : Icons.visibility_off,
                        size: 12,
                        color: elem.isVisible ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                      ),
                      tooltip: elem.isVisible ? '숨기기' : '표시하기',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      onPressed: () {
                        elem.isVisible = !elem.isVisible;
                        widget.onSlideModified();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Recursive Children rendering if expanded
        if (hasChildren && isExpanded)
          ...elem.children.map((child) => _buildElementTreeItem(child, depth: depth + 1)),
      ],
    );
  }
}
