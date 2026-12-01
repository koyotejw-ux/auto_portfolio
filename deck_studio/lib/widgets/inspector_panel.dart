import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../models/deck_model.dart';
import '../utils/code_export_generator.dart';
import 'code_export_modal.dart';

class InspectorPanel extends StatefulWidget {
  final DeckElement? element;
  final List<DeckElement> selectedElements;
  final DeckSlide? activeSlide;
  final List<DeckSlide> allSlides;
  final VoidCallback? onSlideUpdated;
  final VoidCallback? onOpenVariables;
  final VoidCallback? onOpenPlayConsole;
  final VoidCallback? onOpenMockupCapture;
  final VoidCallback? onOpenBuild;
  final VoidCallback onElementUpdated;
  final VoidCallback onElementDeleted;
  final VoidCallback? onToggleMainComponent;
  final VoidCallback? onEditMainComponent;
  final VoidCallback? onDetachInstance;
  final VoidCallback? onPushToComponent;
  final ValueChanged<AutoLayoutDirection>? onGroupAutoLayout;
  final VoidCallback? onUngroupAutoLayout;
  final ValueChanged<String>? onAlignElements;
  final ValueChanged<String>? onAlignSingle;

  const InspectorPanel({
    super.key,
    required this.element,
    this.selectedElements = const [],
    this.activeSlide,
    this.allSlides = const [],
    this.onSlideUpdated,
    this.onOpenVariables,
    this.onOpenPlayConsole,
    this.onOpenMockupCapture,
    this.onOpenBuild,
    required this.onElementUpdated,
    required this.onElementDeleted,
    this.onToggleMainComponent,
    this.onEditMainComponent,
    this.onDetachInstance,
    this.onPushToComponent,
    this.onGroupAutoLayout,
    this.onUngroupAutoLayout,
    this.onAlignElements,
    this.onAlignSingle,
  });

  @override
  State<InspectorPanel> createState() => _InspectorPanelState();
}

class _InspectorPanelState extends State<InspectorPanel> {
  final List<String> _fontFamilies = [
    'Pretendard',
    'Inter',
    'Roboto',
    'Montserrat',
    'Noto Sans KR',
    'SF Pro Display'
  ];

  final List<Map<String, dynamic>> _commonIcons = [
    {'name': '없음', 'val': ''},
    {'name': '체크 완료', 'val': 'check_circle'},
    {'name': '출결 체크', 'val': 'fact_check'},
    {'name': '스마트폰', 'val': 'phone_android'},
    {'name': '태블릿', 'val': 'tablet_mac'},
    {'name': '장부/영수증', 'val': 'receipt_long'},
    {'name': '원생 그룹', 'val': 'groups'},
    {'name': '설정 볼트', 'val': 'tune'},
    {'name': '보안 방패', 'val': 'security'},
    {'name': '별표 강조', 'val': 'star'},
  ];

  void _openCodeExport() {
    if (widget.element == null) return;
    final elem = widget.element!;

    final flutterCode = CodeExportGenerator.generateFlutterCode(elem);
    final htmlCode = CodeExportGenerator.generateHtmlCode(elem);
    final figmaCode = CodeExportGenerator.generateFigmaSpec(elem);

    showDialog(
      context: context,
      builder: (ctx) => CodeExportModal(
        flutterCode: flutterCode,
        htmlCode: htmlCode,
        figmaCode: figmaCode,
        elementName: elem.name,
      ),
    );
  }

  void _pickColor(BuildContext context, Color currentColor, String title, ValueChanged<Color> onColorChanged) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: currentColor,
            onColorChanged: onColorChanged,
            enableAlpha: false,
            displayThumbColor: true,
          ),
        ),
        actions: [
          ElevatedButton(
            child: const Text('선택 완료'),
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Multi-select batch editing inspector (Figma Multi-Selection Mode)
    if (widget.selectedElements.length >= 2) {
      return _buildMultiSelectInspector(context, widget.selectedElements);
    }

    if (widget.element == null) {
      final bg = widget.activeSlide?.backgroundColor ?? const Color(0xFFF8FAFC);
      final hex = bg.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase();
      return Container(
        color: const Color(0xFF2C2C2C), // Authentic Figma UI3 Panel Surface
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            // 1. Figma Page Section
            const Text(
              'Page',
              style: TextStyle(color: Color(0xFFE5E5E5), fontSize: 11, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: widget.activeSlide == null
                  ? null
                  : () => _pickColor(context, bg, 'Page Background', (c) {
                        setState(() => widget.activeSlide!.backgroundColor = c);
                        widget.onSlideUpdated?.call();
                      }),
              child: Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF383838),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: const Color(0xFF555555)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hex,
                        style: const TextStyle(color: Color(0xFFE5E5E5), fontSize: 11.5, fontFamily: 'monospace'),
                      ),
                    ),
                    const Text('100%', style: TextStyle(color: Color(0xFF999999), fontSize: 11)),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, color: Color(0xFF3C3C3C)),
            ),

            // 2. Local Variables Section (Figma UI3)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Local variables',
                  style: TextStyle(color: Color(0xFFE5E5E5), fontSize: 11, fontWeight: FontWeight.w600),
                ),
                if (widget.onOpenVariables != null)
                  InkWell(
                    borderRadius: BorderRadius.circular(4),
                    onTap: widget.onOpenVariables,
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.tune_rounded, size: 14, color: Color(0xFFB3B3B3)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (widget.onOpenVariables != null)
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: widget.onOpenVariables,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF383838),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.palette_outlined, size: 14, color: Color(0xFF0C8CE9)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Open variables & tokens',
                          style: TextStyle(color: Color(0xFFE5E5E5), fontSize: 11.5),
                        ),
                      ),
                      Icon(Icons.chevron_right, size: 14, color: Color(0xFF8C8C8C)),
                    ],
                  ),
                ),
              ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, color: Color(0xFF3C3C3C)),
            ),

            // 3. Export & Store Assets Section (Figma Export style)
            const Text(
              'Export & Publish',
              style: TextStyle(color: Color(0xFFE5E5E5), fontSize: 11, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            if (widget.onOpenMockupCapture != null)
              _buildFigmaEmptyActionRow(
                icon: Icons.devices_outlined,
                label: 'Device Mockup Screenshots',
                onTap: widget.onOpenMockupCapture!,
              ),
            if (widget.onOpenPlayConsole != null) ...[
              const SizedBox(height: 6),
              _buildFigmaEmptyActionRow(
                icon: Icons.storefront_outlined,
                label: 'Google Play Console Studio',
                onTap: widget.onOpenPlayConsole!,
              ),
            ],
            if (widget.onOpenBuild != null) ...[
              const SizedBox(height: 6),
              _buildFigmaEmptyActionRow(
                icon: Icons.rocket_launch_outlined,
                label: 'Build Flutter App (APK / AAB)',
                onTap: widget.onOpenBuild!,
              ),
            ],
            const SizedBox(height: 18),
            const Text(
              'Tip: 캔버스의 요소를 클릭하면 Position, Layout, Fill, Stroke, Typography 속성이 표시됩니다. Shift+클릭으로 다중 선택할 수 있습니다.',
              style: TextStyle(color: Color(0xFF7A7A7A), fontSize: 10.5, height: 1.5),
            ),
          ],
        ),
      );
    }

    final elem = widget.element!;
    final ts = elem.textStyle;
    final bs = elem.boxStyle;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF2C2C2C), // Authentic Figma UI3 Panel Surface
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Inspector Header (Minimal Figma UI3 element title)
          Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF3C3C3C))),
            ),
            child: Row(
              children: [
                Icon(
                  elem.isComponent || elem.componentId != null
                      ? Icons.diamond_outlined
                      : (elem.type == ElementType.text ? Icons.title_rounded : Icons.crop_square_rounded),
                  color: elem.isComponent || elem.componentId != null
                      ? const Color(0xFF9747FF)
                      : const Color(0xFFB3B3B3),
                  size: 14,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    elem.name,
                    style: const TextStyle(
                      color: Color(0xFFF0F0F0),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Color(0xFF999999), size: 15),
                  onPressed: widget.onElementDeleted,
                  tooltip: 'Delete (Del)',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                ),
              ],
            ),
          ),

          // Authentic Figma 6-icon Canvas Alignment Bar (for single selected element)
          if (widget.onAlignSingle != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: const BoxDecoration(
                color: Color(0xFF28282C),
                border: Border(bottom: BorderSide(color: Color(0xFF3C3C3C))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSingleAlignIcon('left', Icons.align_horizontal_left, '좌측 정렬 (Alt+A)'),
                  _buildSingleAlignIcon('center_h', Icons.align_horizontal_center, '수평 중앙 정렬 (Alt+H)'),
                  _buildSingleAlignIcon('right', Icons.align_horizontal_right, '우측 정렬 (Alt+D)'),
                  Container(width: 1, height: 16, color: const Color(0xFF3E3E3E)),
                  _buildSingleAlignIcon('top', Icons.align_vertical_top, '상단 정렬 (Alt+W)'),
                  _buildSingleAlignIcon('center_v', Icons.align_vertical_center, '수직 중앙 정렬 (Alt+V)'),
                  _buildSingleAlignIcon('bottom', Icons.align_vertical_bottom, '하단 정렬 (Alt+S)'),
                ],
              ),
            ),

          // Figma Prototype Interaction Linker (Click -> Navigate to target slide)
          if (widget.allSlides.length >= 2)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: const BoxDecoration(
                color: Color(0xFF26262A),
                border: Border(bottom: BorderSide(color: Color(0xFF3C3C3C))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.touch_app_rounded, size: 13, color: Color(0xFF38BDF8)),
                      SizedBox(width: 5),
                      Text('Prototype', style: TextStyle(color: Color(0xFFE5E5E5), fontSize: 11, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonHideUnderline(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(5)),
                            child: DropdownButton<String>(
                              isDense: true,
                              isExpanded: true,
                              dropdownColor: const Color(0xFF2C2C2C),
                              style: const TextStyle(color: Colors.white, fontSize: 10.5),
                              value: widget.allSlides.any((s) => s.id == elem.props['prototypeTargetSlideId'])
                                  ? elem.props['prototypeTargetSlideId'] as String
                                  : '',
                              items: [
                                const DropdownMenuItem(value: '', child: Text('연결 없음', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                ...widget.allSlides.map((s) => DropdownMenuItem(value: s.id, child: Text('→ ${s.title}', maxLines: 1, overflow: TextOverflow.ellipsis))),
                              ],
                              onChanged: (v) {
                                setState(() {
                                  if (v == null || v.isEmpty) {
                                    elem.props.remove('prototypeTargetSlideId');
                                  } else {
                                    elem.props['prototypeTargetSlideId'] = v;
                                  }
                                });
                                widget.onElementUpdated();
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonHideUnderline(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFF383838), borderRadius: BorderRadius.circular(5)),
                            child: DropdownButton<String>(
                              isDense: true,
                              isExpanded: true,
                              dropdownColor: const Color(0xFF2C2C2C),
                              style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 10.5),
                              value: ['fade', 'slide', 'instant'].contains(elem.props['prototypeTransition'])
                                  ? elem.props['prototypeTransition'] as String
                                  : 'fade',
                              items: const [
                                DropdownMenuItem(value: 'fade', child: Text('Fade')),
                                DropdownMenuItem(value: 'slide', child: Text('Slide')),
                                DropdownMenuItem(value: 'instant', child: Text('Instant')),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => elem.props['prototypeTransition'] = v);
                                  widget.onElementUpdated();
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // Figma Component & Instance Banner / Actions
          if (elem.isComponent) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: const Color(0xFF7C3AED).withOpacity(0.18),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Color(0xFFA78BFA), size: 16),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '메인 컴포넌트 (Main Component)',
                          style: TextStyle(color: Color(0xFFA78BFA), fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '편집 시 모든 인스턴스에 실시간 일괄 동기화됩니다.',
                          style: TextStyle(color: Color(0xFFC4B5FD), fontSize: 9.5),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.sync, size: 12, color: Colors.white),
                    label: const Text('인스턴스 일괄 반영', style: TextStyle(fontSize: 10, color: Colors.white)),
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: widget.onPushToComponent,
                  ),
                ],
              ),
            ),
          ] else if (elem.componentId != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: const Color(0xFF0052FF).withOpacity(0.15),
              child: Row(
                children: [
                  const Icon(Icons.diamond_outlined, color: Color(0xFF60A5FA), size: 16),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '컴포넌트 인스턴스 (Instance)',
                          style: TextStyle(color: Color(0xFF60A5FA), fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '메인 컴포넌트 편집 시 일괄 동기화됩니다.',
                          style: TextStyle(color: Color(0xFF93C5FD), fontSize: 9.5),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.edit_note, size: 14),
                    label: const Text('컴포넌트 편집', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: widget.onEditMainComponent,
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.link_off, size: 16, color: Color(0xFF94A3B8)),
                    tooltip: '인스턴스 분해 (Detach Instance)',
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onDetachInstance,
                  ),
                ],
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: const BoxDecoration(
                color: Color(0xFF26262A),
                border: Border(bottom: BorderSide(color: Color(0xFF3C3C3C))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Text('일반 요소', style: TextStyle(color: Color(0xFFA3A3A3), fontSize: 10.5), overflow: TextOverflow.ellipsis),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.diamond_outlined, size: 12, color: Color(0xFFC084FC)),
                    label: const Text('컴포넌트화', style: TextStyle(fontSize: 10.5, color: Color(0xFFC084FC), fontWeight: FontWeight.w600)),
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 6)),
                    onPressed: widget.onToggleMainComponent,
                  ),
                ],
              ),
            ),
          ],

          // Action Button: 원클릭 코드 내보내기 (Flutter / HTML / Figma)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFF26262A),
              border: Border(bottom: BorderSide(color: Color(0xFF3C3C3C))),
            ),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.copy_all, size: 15),
              label: const Text(
                'Flutter / HTML / Figma 코드 복사',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0C8CE9),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
              ),
              onPressed: _openCodeExport,
            ),
          ),

          // Scrollable Properties List
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 1. 레이아웃 위치 & 크기 (Size & Alignment)
                _buildSectionHeader(Icons.aspect_ratio, '레이아웃 & 크기'),
                const SizedBox(height: 8),
                // Group / Ungroup quick action if selected element is a group
                if (elem.type == ElementType.group && widget.onUngroupAutoLayout != null) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: OutlinedButton.icon(
                      onPressed: widget.onUngroupAutoLayout,
                      icon: const Icon(Icons.layers_clear_rounded, size: 15, color: Color(0xFFF59E0B)),
                      label: Text(
                        'Auto Layout 그룹 풀기 (자식 ${elem.children.length}개 분리)',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFF59E0B)),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFF59E0B)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                ],
                Row(
                  children: [
                    _buildNumField('X 좌표', elem.x, (val) {
                      setState(() => elem.x = val);
                      widget.onElementUpdated();
                    }),
                    const SizedBox(width: 8),
                    _buildNumField('Y 좌표', elem.y, (val) {
                      setState(() => elem.y = val);
                      widget.onElementUpdated();
                    }),
                  ],
                ),
                const SizedBox(height: 10),
                // Individual Override Toggle (Protect from Global Design System Token Updates)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: elem.props['overrideToken'] == true
                        ? const Color(0xFF451A03).withOpacity(0.55)
                        : const Color(0xFF141418),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: elem.props['overrideToken'] == true
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF2C2C32),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        elem.props['overrideToken'] == true ? Icons.lock_rounded : Icons.sync_rounded,
                        size: 14,
                        color: elem.props['overrideToken'] == true ? const Color(0xFFF59E0B) : const Color(0xFF38BDF8),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          elem.props['overrideToken'] == true
                              ? '개별 스타일 (토큰 제외)'
                              : '디자인 토큰 연동',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: elem.props['overrideToken'] == true ? const Color(0xFFFDE68A) : const Color(0xFF94A3B8),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Switch(
                        value: elem.props['overrideToken'] == true,
                        activeColor: const Color(0xFFF59E0B),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onChanged: (v) {
                          setState(() => elem.props['overrideToken'] = v);
                          widget.onElementUpdated();
                        },
                      ),
                    ],
                  ),
                ),
                // Figma Constraints (Anchor) Panel
                _buildAnchorSection(
                  hAnchor: elem.horizontalAnchor,
                  vAnchor: elem.verticalAnchor,
                  onChanged: (h, v) {
                    setState(() {
                      elem.horizontalAnchor = h;
                      elem.verticalAnchor = v;
                    });
                    widget.onElementUpdated();
                  },
                ),
                const SizedBox(height: 8),
                // 너비 / 높이 수치 및 피그마식 Auto (Hug / Fill / Fixed) 리사이징 모드
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(child: _buildFieldLabel('W')),
                              _buildSizingModeDropdown(elem.horizontalSizing, (mode) {
                                setState(() {
                                  elem.horizontalSizing = mode;
                                  elem.applyAutoLayout();
                                });
                                widget.onElementUpdated();
                              }),
                            ],
                          ),
                          _buildDimensionInputField(
                            elem.width,
                            elem.horizontalSizing,
                            (val) {
                              setState(() {
                                if (val == -1) {
                                  elem.horizontalSizing = SizingMode.hug;
                                } else {
                                  elem.horizontalSizing = SizingMode.fixed;
                                  elem.width = val;
                                }
                                elem.applyAutoLayout();
                              });
                              widget.onElementUpdated();
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(child: _buildFieldLabel('H')),
                              _buildSizingModeDropdown(elem.verticalSizing, (mode) {
                                setState(() {
                                  elem.verticalSizing = mode;
                                  elem.applyAutoLayout();
                                });
                                widget.onElementUpdated();
                              }),
                            ],
                          ),
                          _buildDimensionInputField(
                            elem.height,
                            elem.verticalSizing,
                            (val) {
                              setState(() {
                                if (val == -1) {
                                  elem.verticalSizing = SizingMode.hug;
                                } else {
                                  elem.verticalSizing = SizingMode.fixed;
                                  elem.height = val;
                                }
                                elem.applyAutoLayout();
                              });
                              widget.onElementUpdated();
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // 2. UI 정렬 옵션 (Alignment: 수평 & 수직)
                _buildSectionHeader(Icons.format_align_left, '텍스트 정렬'),
                const SizedBox(height: 8),
                // 2.1 수평 정렬
                Row(
                  children: [
                    _buildAlignButton('좌측', TextAlignOption.left, Icons.format_align_left, ts.textAlign),
                    const SizedBox(width: 6),
                    _buildAlignButton('가운데', TextAlignOption.center, Icons.format_align_center, ts.textAlign),
                    const SizedBox(width: 6),
                    _buildAlignButton('우측', TextAlignOption.right, Icons.format_align_right, ts.textAlign),
                  ],
                ),
                const SizedBox(height: 8),
                // 2.2 피그마식 수직 정렬 (Top / Middle / Bottom)
                Row(
                  children: [
                    _buildVerticalAlignButton('상단', TextVerticalAlign.top, Icons.vertical_align_top, ts.verticalAlign),
                    const SizedBox(width: 6),
                    _buildVerticalAlignButton('중앙', TextVerticalAlign.middle, Icons.vertical_align_center, ts.verticalAlign),
                    const SizedBox(width: 6),
                    _buildVerticalAlignButton('하단', TextVerticalAlign.bottom, Icons.vertical_align_bottom, ts.verticalAlign),
                  ],
                ),
                const SizedBox(height: 16),

                // 2.5 오토레이아웃 상위/내부 정렬 (Parent/Self Alignment)
                _buildSectionHeader(Icons.align_horizontal_left, '오토레이아웃 정렬'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildAutoLayoutAlignBtn('시작', AutoLayoutAlignment.start, Icons.align_horizontal_left, elem.autoLayoutAlignment),
                    const SizedBox(width: 4),
                    _buildAutoLayoutAlignBtn('중앙', AutoLayoutAlignment.center, Icons.align_horizontal_center, elem.autoLayoutAlignment),
                    const SizedBox(width: 4),
                    _buildAutoLayoutAlignBtn('끝', AutoLayoutAlignment.end, Icons.align_horizontal_right, elem.autoLayoutAlignment),
                    const SizedBox(width: 4),
                    _buildAutoLayoutAlignBtn('균등', AutoLayoutAlignment.spaceBetween, Icons.space_bar, elem.autoLayoutAlignment),
                  ],
                ),
                const SizedBox(height: 18),

                // 3. 아이콘 선택 (Icon Selector)
                _buildSectionHeader(Icons.interests, '아이콘'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF262626),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF383838)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      dropdownColor: const Color(0xFF262626),
                      value: _commonIcons.any((i) => i['val'] == elem.iconName) ? elem.iconName : '',
                      isExpanded: true,
                      style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold),
                      items: _commonIcons.map((i) => DropdownMenuItem<String>(
                        value: i['val'] as String,
                        child: Text(i['name'] as String, style: const TextStyle(color: Colors.white)),
                      )).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => elem.iconName = val);
                          widget.onElementUpdated();
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // 4. 타이포그래피 (폰트, 자간, 행간, 장평, 컬러)
                _buildSectionHeader(Icons.text_format, '타이포그래피'),
                const SizedBox(height: 10),

                // 폰트 패밀리
                _buildFieldLabel('폰트'),
                Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF262626),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF383838)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      dropdownColor: const Color(0xFF262626),
                      value: _fontFamilies.contains(ts.fontFamily) ? ts.fontFamily : 'Pretendard',
                      isExpanded: true,
                      isDense: true,
                      style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold),
                      items: _fontFamilies
                          .map((f) => DropdownMenuItem(
                                value: f,
                                child: Text(f, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => ts.fontFamily = val);
                          widget.onElementUpdated();
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 폰트 크기 및 두께
                Row(
                  children: [
                    _buildNumField('크기', ts.fontSize, (val) {
                      setState(() => ts.fontSize = val);
                      widget.onElementUpdated();
                    }),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFieldLabel('두께'),
                          Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFF262626),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF383838)),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<FontWeight>(
                                dropdownColor: const Color(0xFF262626),
                                value: ts.fontWeight,
                                isExpanded: true,
                                isDense: true,
                                style: const TextStyle(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.bold),
                                items: const [
                                  DropdownMenuItem(value: FontWeight.w300, child: Text('Light', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white))),
                                  DropdownMenuItem(value: FontWeight.w400, child: Text('Regular', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white))),
                                  DropdownMenuItem(value: FontWeight.w500, child: Text('Medium', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white))),
                                  DropdownMenuItem(value: FontWeight.w600, child: Text('SemiBold', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white))),
                                  DropdownMenuItem(value: FontWeight.w700, child: Text('Bold', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white))),
                                  DropdownMenuItem(value: FontWeight.w900, child: Text('Black', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white))),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => ts.fontWeight = val);
                                    widget.onElementUpdated();
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 자간 & 행간
                Row(
                  children: [
                    _buildNumField('자간', ts.letterSpacing, (val) {
                      setState(() => ts.letterSpacing = val);
                      widget.onElementUpdated();
                    }, step: 0.1),
                    const SizedBox(width: 8),
                    _buildNumField('행간', ts.height, (val) {
                      setState(() => ts.height = val);
                      widget.onElementUpdated();
                    }, step: 0.05),
                  ],
                ),
                const SizedBox(height: 12),

                // 장평/어간 & 텍스트 컬러
                Row(
                  children: [
                    _buildNumField('어간', ts.wordSpacing, (val) {
                      setState(() => ts.wordSpacing = val);
                      widget.onElementUpdated();
                    }, step: 0.5),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFieldLabel('글자색'),
                          GestureDetector(
                            onTap: () => _pickColor(context, ts.color, '텍스트 컬러 선택', (c) {
                              setState(() => ts.color = c);
                              widget.onElementUpdated();
                            }),
                            child: Container(
                              height: 38,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF262626),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFF383838)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 18,
                                    height: 18,
                                    decoration: BoxDecoration(
                                      color: ts.color,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white24),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '#${(ts.color.r * 255).toInt().toRadixString(16).padLeft(2, '0')}${(ts.color.g * 255).toInt().toRadixString(16).padLeft(2, '0')}${(ts.color.b * 255).toInt().toRadixString(16).padLeft(2, '0')}'
                                        .toUpperCase(),
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white70),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // 5. 박스 및 배경 스타일 (UI Surface & Border)
                _buildSectionHeader(Icons.palette, '배경 & 테두리'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFieldLabel('배경 색상 (Bg Color)'),
                          GestureDetector(
                            onTap: () => _pickColor(context, bs.backgroundColor, '배경 색상 선택', (c) {
                              setState(() => bs.backgroundColor = c);
                              widget.onElementUpdated();
                            }),
                            child: Container(
                              height: 38,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF262626),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFF383838)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 16,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: bs.backgroundColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white24),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '#${(bs.backgroundColor.r * 255).toInt().toRadixString(16).padLeft(2, '0')}${(bs.backgroundColor.g * 255).toInt().toRadixString(16).padLeft(2, '0')}${(bs.backgroundColor.b * 255).toInt().toRadixString(16).padLeft(2, '0')}'
                                        .toUpperCase(),
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white70),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFieldLabel('테두리 색상 (Border)'),
                          GestureDetector(
                            onTap: () => _pickColor(context, bs.borderColor, '테두리 색상 선택', (c) {
                              setState(() => bs.borderColor = c);
                              widget.onElementUpdated();
                            }),
                            child: Container(
                              height: 38,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF262626),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFF383838)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 16,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: bs.borderColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.black26),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '#${(bs.borderColor.r * 255).toInt().toRadixString(16).padLeft(2, '0')}${(bs.borderColor.g * 255).toInt().toRadixString(16).padLeft(2, '0')}${(bs.borderColor.b * 255).toInt().toRadixString(16).padLeft(2, '0')}'
                                        .toUpperCase(),
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildNumField('곡률 (Radius)', bs.borderRadius, (val) {
                      setState(() => bs.borderRadius = val);
                      widget.onElementUpdated();
                    }),
                    const SizedBox(width: 8),
                    _buildNumField('패딩 (Padding)', bs.padding, (val) {
                      setState(() => bs.padding = val);
                      widget.onElementUpdated();
                    }),
                  ],
                ),
                const SizedBox(height: 18),

                // 5.5 Figma AutoLayout Section
                _buildAutoLayoutSection(elem),
                const SizedBox(height: 18),

                // 6. 텍스트 및 UI 콘텐츠 직접 수정
                _buildSectionHeader(Icons.edit_note, '텍스트 편집'),
                const SizedBox(height: 10),
                ..._buildCustomProps(elem),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoLayoutSection(DeckElement elem) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(Icons.view_quilt_outlined, '오토레이아웃'),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildAutoLayoutDirBtn('없음', AutoLayoutDirection.none, Icons.close, elem.autoLayoutDirection, () {
              setState(() => elem.autoLayoutDirection = AutoLayoutDirection.none);
              widget.onElementUpdated();
            }),
            const SizedBox(width: 6),
            _buildAutoLayoutDirBtn('가로 (H)', AutoLayoutDirection.horizontal, Icons.view_column, elem.autoLayoutDirection, () {
              setState(() {
                elem.autoLayoutDirection = AutoLayoutDirection.horizontal;
                elem.applyAutoLayout();
              });
              widget.onElementUpdated();
            }),
            const SizedBox(width: 6),
            _buildAutoLayoutDirBtn('세로 (V)', AutoLayoutDirection.vertical, Icons.view_stream, elem.autoLayoutDirection, () {
              setState(() {
                elem.autoLayoutDirection = AutoLayoutDirection.vertical;
                elem.applyAutoLayout();
              });
              widget.onElementUpdated();
            }),
          ],
        ),
        if (elem.autoLayoutDirection != AutoLayoutDirection.none) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildFieldLabel('간격 (Gap)'),
                        InkWell(
                          onTap: () {
                            setState(() {
                              elem.isAutoSpacing = !elem.isAutoSpacing;
                              elem.applyAutoLayout();
                            });
                            widget.onElementUpdated();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: elem.isAutoSpacing ? const Color(0xFF0052FF) : const Color(0xFF383838),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Auto',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                color: elem.isAutoSpacing ? Colors.white : const Color(0xFFA3A3A3),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: elem.isAutoSpacing ? const Color(0xFF1E3A8A) : const Color(0xFF262626),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: elem.isAutoSpacing ? const Color(0xFF0052FF) : const Color(0xFF383838),
                        ),
                      ),
                      child: elem.isAutoSpacing
                          ? const Center(
                              child: Text(
                                'Auto (균등 분배)',
                                style: TextStyle(fontSize: 11.5, color: Color(0xFF0052FF), fontWeight: FontWeight.bold),
                              ),
                            )
                          : TextFormField(
                              key: ValueKey('${elem.id}_gap_${elem.autoLayoutSpacing}'),
                              initialValue: elem.autoLayoutSpacing.toInt().toString(),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                                border: InputBorder.none,
                              ),
                              onChanged: (text) {
                                if (text.trim().toLowerCase() == 'auto') {
                                  setState(() {
                                    elem.isAutoSpacing = true;
                                    elem.applyAutoLayout();
                                  });
                                  widget.onElementUpdated();
                                  return;
                                }
                                final parsed = double.tryParse(text);
                                if (parsed != null) {
                                  setState(() {
                                    elem.isAutoSpacing = false;
                                    elem.autoLayoutSpacing = parsed;
                                    elem.applyAutoLayout();
                                  });
                                  widget.onElementUpdated();
                                }
                              },
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildNumField('패딩 (Padding)', elem.autoLayoutPadding, (val) {
                setState(() {
                  elem.autoLayoutPadding = val;
                  elem.applyAutoLayout();
                });
                widget.onElementUpdated();
              }),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '하위 요소: ${elem.children.length}개 자동 정렬 배치됨 ${elem.isAutoSpacing ? "• Auto Spacing 적용 중" : ""}',
            style: const TextStyle(color: Color(0xFF0052FF), fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ],
      ],
    );
  }

  Widget _buildAutoLayoutDirBtn(String label, AutoLayoutDirection dir, IconData icon, AutoLayoutDirection cur, VoidCallback onTap) {
    final isSelected = cur == dir;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF1E3A8A) : const Color(0xFF262626),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? const Color(0xFF0052FF) : const Color(0xFF383838),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: isSelected ? Colors.white : const Color(0xFFA3A3A3)),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFFA3A3A3),
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAutoLayoutAlignBtn(String label, AutoLayoutAlignment align, IconData icon, AutoLayoutAlignment current) {
    final isSelected = current == align;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            widget.element!.autoLayoutAlignment = align;
            widget.element!.applyAutoLayout();
          });
          widget.onElementUpdated();
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF1E3A8A) : const Color(0xFF262626),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? const Color(0xFF0052FF) : const Color(0xFF383838),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: isSelected ? Colors.white : const Color(0xFFA3A3A3)),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFFA3A3A3),
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAlignButton(String label, TextAlignOption opt, IconData icon, TextAlignOption current) {
    final isSelected = current == opt;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => widget.element!.textStyle.textAlign = opt);
          widget.onElementUpdated();
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF1E3A8A) : const Color(0xFF262626),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? const Color(0xFF0052FF) : const Color(0xFF383838),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: isSelected ? Colors.white : const Color(0xFFA3A3A3)),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFFA3A3A3),
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerticalAlignButton(String label, TextVerticalAlign opt, IconData icon, TextVerticalAlign current) {
    final isSelected = current == opt;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => widget.element!.textStyle.verticalAlign = opt);
          widget.onElementUpdated();
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF1E3A8A) : const Color(0xFF262626),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? const Color(0xFF0052FF) : const Color(0xFF383838),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: isSelected ? Colors.white : const Color(0xFFA3A3A3)),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFFA3A3A3),
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 13.5, color: const Color(0xFF0C8CE9)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: Color(0xFFD4D4D4),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildSizingModeDropdown(SizingMode mode, ValueChanged<SizingMode> onChanged) {
    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF383838),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFF4A4A4A)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<SizingMode>(
          value: mode,
          isDense: true,
          iconSize: 14,
          dropdownColor: const Color(0xFF2C2C2C),
          style: const TextStyle(fontSize: 9.5, color: Color(0xFF60A5FA), fontWeight: FontWeight.w700),
          items: const [
            DropdownMenuItem(value: SizingMode.fixed, child: Text('Fixed')),
            DropdownMenuItem(value: SizingMode.hug, child: Text('Hug')),
            DropdownMenuItem(value: SizingMode.fill, child: Text('Fill')),
          ],
          onChanged: (val) {
            if (val != null) onChanged(val);
          },
        ),
      ),
    );
  }

  Widget _buildDimensionInputField(double val, SizingMode mode, ValueChanged<double> onChanged) {
    if (mode == SizingMode.hug) {
      return Container(
        height: 36,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1E3A5F),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF0C8CE9)),
        ),
        child: const Text(
          'Hug (Auto)',
          style: TextStyle(fontSize: 11, color: Color(0xFF93C5FD), fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
      );
    } else if (mode == SizingMode.fill) {
      return Container(
        height: 36,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1E3A5F),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF0C8CE9)),
        ),
        child: const Text(
          'Fill',
          style: TextStyle(fontSize: 11, color: Color(0xFF93C5FD), fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF262626),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF333333)),
      ),
      child: TextFormField(
        key: ValueKey('${widget.element!.id}_dim_$val'),
        initialValue: val.toInt().toString(),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.zero,
          border: InputBorder.none,
        ),
        onChanged: (text) {
          final trimmed = text.trim().toLowerCase();
          if (trimmed == 'auto' || trimmed == 'hug') {
            onChanged(-1); // Signal hug
            return;
          }
          final parsed = double.tryParse(text);
          if (parsed != null) onChanged(parsed);
        },
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        label,
        style: const TextStyle(color: Color(0xFFD4D4D4), fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildNumField(String label, double val, ValueChanged<double> onChanged, {double step = 1.0}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel(label),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF262626),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF333333)),
            ),
            child: TextFormField(
              key: ValueKey('${widget.element!.id}_${label}_$val'),
              initialValue: step < 1.0 ? val.toStringAsFixed(2) : val.toInt().toString(),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
              ),
              onChanged: (text) {
                final parsed = double.tryParse(text);
                if (parsed != null) onChanged(parsed);
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildCustomProps(DeckElement elem) {
    final widgets = <Widget>[];

    elem.props.forEach((key, value) {
      if (value is String) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                key,
                style: const TextStyle(color: Color(0xFFD4D4D4), fontSize: 11, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextFormField(
                key: ValueKey('${elem.id}_$key'),
                initialValue: value,
                maxLines: value.contains('\n') || value.length > 30 ? 3 : 1,
                style: const TextStyle(fontSize: 12, color: Colors.white),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0xFF262626),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Color(0xFF383838)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Color(0xFF383838)),
                  ),
                ),
                onChanged: (text) {
                  elem.props[key] = text;
                  widget.onElementUpdated();
                },
              ),
            ],
          ),
        ));
      } else if (value is bool) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(key, style: const TextStyle(color: Color(0xFFD4D4D4), fontSize: 12)),
              Switch(
                value: value,
                activeThumbColor: const Color(0xFF0052FF),
                onChanged: (bool newVal) {
                  setState(() => elem.props[key] = newVal);
                  widget.onElementUpdated();
                },
              ),
            ],
          ),
        ));
      } else if (value is List) {
        // Support editing lists of items (Flowcharts, KPI strips, stages)
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$key (${value.length}개 항목)',
                    style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ...value.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                if (item is Map) {
                  final mapItem = Map<String, dynamic>.from(item);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF262626),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF383838)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: mapItem.entries.map((fEntry) {
                        if (fEntry.value is String) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 50,
                                  child: Text(
                                    fEntry.key,
                                    style: const TextStyle(fontSize: 10, color: Color(0xFFA3A3A3), fontWeight: FontWeight.bold),
                                  ),
                                ),
                                Expanded(
                                  child: TextFormField(
                                    key: ValueKey('${elem.id}_${key}_${idx}_${fEntry.key}'),
                                    initialValue: fEntry.value as String,
                                    style: const TextStyle(fontSize: 11, color: Colors.white),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                      fillColor: const Color(0xFF1E1E1E),
                                      filled: true,
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: const BorderSide(color: Color(0xFF383838))),
                                    ),
                                    onChanged: (newText) {
                                      mapItem[fEntry.key] = newText;
                                      value[idx] = mapItem;
                                      widget.onElementUpdated();
                                    },
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }).toList(),
                    ),
                  );
                }
                return const SizedBox.shrink();
              }),
            ],
          ),
        ));
      }
    });

    return widgets;
  }

  /// Figma-style Constraints (Anchor) Visual Controller + Dropdowns
  Widget _buildAnchorSection({
    required HorizontalAnchor hAnchor,
    required VerticalAnchor vAnchor,
    required void Function(HorizontalAnchor h, VerticalAnchor v) onChanged,
  }) {
    final leftActive = hAnchor == HorizontalAnchor.left || hAnchor == HorizontalAnchor.leftAndRight || hAnchor == HorizontalAnchor.scale;
    final rightActive = hAnchor == HorizontalAnchor.right || hAnchor == HorizontalAnchor.leftAndRight || hAnchor == HorizontalAnchor.scale;
    final hCenterActive = hAnchor == HorizontalAnchor.center || hAnchor == HorizontalAnchor.scale;

    final topActive = vAnchor == VerticalAnchor.top || vAnchor == VerticalAnchor.topAndBottom || vAnchor == VerticalAnchor.scale;
    final bottomActive = vAnchor == VerticalAnchor.bottom || vAnchor == VerticalAnchor.topAndBottom || vAnchor == VerticalAnchor.scale;
    final vCenterActive = vAnchor == VerticalAnchor.center || vAnchor == VerticalAnchor.scale;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF141418),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF2C2C32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.anchor_rounded, size: 13, color: Color(0xFF38BDF8)),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  '제약조건 (Constraints)',
                  style: TextStyle(color: Color(0xFFE2E8F0), fontSize: 11, fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              // Visual Figma 9-point Constraints Cross Box
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2229),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Inner element box
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFF64748B)),
                      ),
                    ),
                    // Top pin
                    Positioned(
                      top: 5,
                      child: GestureDetector(
                        onTap: () => onChanged(hAnchor, vAnchor == VerticalAnchor.top ? VerticalAnchor.topAndBottom : VerticalAnchor.top),
                        child: Container(width: 3, height: 14, color: topActive ? const Color(0xFF38BDF8) : const Color(0xFF475569)),
                      ),
                    ),
                    // Bottom pin
                    Positioned(
                      bottom: 5,
                      child: GestureDetector(
                        onTap: () => onChanged(hAnchor, vAnchor == VerticalAnchor.bottom ? VerticalAnchor.topAndBottom : VerticalAnchor.bottom),
                        child: Container(width: 3, height: 14, color: bottomActive ? const Color(0xFF38BDF8) : const Color(0xFF475569)),
                      ),
                    ),
                    // Left pin
                    Positioned(
                      left: 5,
                      child: GestureDetector(
                        onTap: () => onChanged(hAnchor == HorizontalAnchor.left ? HorizontalAnchor.leftAndRight : HorizontalAnchor.left, vAnchor),
                        child: Container(width: 14, height: 3, color: leftActive ? const Color(0xFF38BDF8) : const Color(0xFF475569)),
                      ),
                    ),
                    // Right pin
                    Positioned(
                      right: 5,
                      child: GestureDetector(
                        onTap: () => onChanged(hAnchor == HorizontalAnchor.right ? HorizontalAnchor.leftAndRight : HorizontalAnchor.right, vAnchor),
                        child: Container(width: 14, height: 3, color: rightActive ? const Color(0xFF38BDF8) : const Color(0xFF475569)),
                      ),
                    ),
                    // Center cross
                    if (hCenterActive) Container(width: 14, height: 2, color: const Color(0xFF38BDF8)),
                    if (vCenterActive) Container(width: 2, height: 14, color: const Color(0xFF38BDF8)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Horizontal & Vertical Anchor Dropdowns
              Expanded(
                child: Column(
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 28, child: Text('가로', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5))),
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: Container(
                              height: 28,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1F2229),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFF334155)),
                              ),
                              child: DropdownButton<HorizontalAnchor>(
                                value: hAnchor,
                                isDense: true,
                                isExpanded: true,
                                iconSize: 16,
                                dropdownColor: const Color(0xFF1F2229),
                                style: const TextStyle(color: Colors.white, fontSize: 11),
                                items: const [
                                  DropdownMenuItem(value: HorizontalAnchor.left, child: Text('좌측', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  DropdownMenuItem(value: HorizontalAnchor.right, child: Text('우측', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  DropdownMenuItem(value: HorizontalAnchor.center, child: Text('중앙', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  DropdownMenuItem(value: HorizontalAnchor.leftAndRight, child: Text('좌우 고정', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  DropdownMenuItem(value: HorizontalAnchor.scale, child: Text('비율', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                ],
                                onChanged: (val) {
                                  if (val != null) onChanged(val, vAnchor);
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const SizedBox(width: 28, child: Text('세로', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5))),
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: Container(
                              height: 28,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1F2229),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFF334155)),
                              ),
                              child: DropdownButton<VerticalAnchor>(
                                value: vAnchor,
                                isDense: true,
                                isExpanded: true,
                                iconSize: 16,
                                dropdownColor: const Color(0xFF1F2229),
                                style: const TextStyle(color: Colors.white, fontSize: 11),
                                items: const [
                                  DropdownMenuItem(value: VerticalAnchor.top, child: Text('상단', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  DropdownMenuItem(value: VerticalAnchor.bottom, child: Text('하단', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  DropdownMenuItem(value: VerticalAnchor.center, child: Text('중앙', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  DropdownMenuItem(value: VerticalAnchor.topAndBottom, child: Text('상하 고정', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  DropdownMenuItem(value: VerticalAnchor.scale, child: Text('비율', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                ],
                                onChanged: (val) {
                                  if (val != null) onChanged(hAnchor, val);
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Figma-style Multi-Selection Batch Editing Inspector
  Widget _buildMultiSelectInspector(BuildContext context, List<DeckElement> items) {
    final first = items.first;

    return Container(
      width: 380,
      color: const Color(0xFF1E1E1E),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: const Color(0xFF141418),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0052FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${items.length}개 선택됨',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '일괄 편집 (Batch Edit)',
                    style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: '선택 요소 일괄 삭제',
                  icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFF87171), size: 19),
                  onPressed: widget.onElementDeleted,
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 1. Auto Layout Grouping
                _buildSectionHeader(Icons.view_quilt_rounded, 'Auto Layout (Shift+A)'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: widget.onGroupAutoLayout == null
                            ? null
                            : () => widget.onGroupAutoLayout!(AutoLayoutDirection.horizontal),
                        icon: const Icon(Icons.view_week_rounded, size: 14),
                        label: const Text('가로 (Row)', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0052FF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: widget.onGroupAutoLayout == null
                            ? null
                            : () => widget.onGroupAutoLayout!(AutoLayoutDirection.vertical),
                        icon: const Icon(Icons.view_agenda_rounded, size: 14),
                        label: const Text('세로 (Col)', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7C3AED),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. Align & Distribute Bar
                _buildSectionHeader(Icons.align_horizontal_left_rounded, '정렬 & 분배'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildAlignBtn('left', Icons.align_horizontal_left, '좌정렬'),
                    _buildAlignBtn('hcenter', Icons.align_horizontal_center, '가로중앙'),
                    _buildAlignBtn('right', Icons.align_horizontal_right, '우정렬'),
                    _buildAlignBtn('top', Icons.align_vertical_top, '상정렬'),
                    _buildAlignBtn('vcenter', Icons.align_vertical_center, '세로중앙'),
                    _buildAlignBtn('bottom', Icons.align_vertical_bottom, '하정렬'),
                    _buildAlignBtn('distH', Icons.horizontal_distribute, '가로균등'),
                    _buildAlignBtn('distV', Icons.vertical_distribute, '세로균등'),
                  ],
                ),
                const SizedBox(height: 16),

                // 3. Batch Size & Radius
                _buildSectionHeader(Icons.aspect_ratio, '일괄 크기 & 모서리'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildNumField('너비 (W)', first.width, (val) {
                      setState(() {
                        for (final e in items) {
                          e.width = val.clamp(16.0, 1920.0);
                        }
                      });
                      widget.onElementUpdated();
                    }),
                    const SizedBox(width: 8),
                    _buildNumField('높이 (H)', first.height, (val) {
                      setState(() {
                        for (final e in items) {
                          e.height = val.clamp(16.0, 1080.0);
                        }
                      });
                      widget.onElementUpdated();
                    }),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildNumField('모서리 (R)', first.boxStyle.borderRadius, (val) {
                      setState(() {
                        for (final e in items) {
                          e.boxStyle.borderRadius = val.clamp(0.0, 100.0);
                        }
                      });
                      widget.onElementUpdated();
                    }),
                  ],
                ),
                const SizedBox(height: 16),

                // 4. Batch Anchor / Constraints
                _buildAnchorSection(
                  hAnchor: first.horizontalAnchor,
                  vAnchor: first.verticalAnchor,
                  onChanged: (h, v) {
                    setState(() {
                      for (final e in items) {
                        e.horizontalAnchor = h;
                        e.verticalAnchor = v;
                      }
                    });
                    widget.onElementUpdated();
                  },
                ),
                const SizedBox(height: 16),

                // 5. Batch Typography & Colors
                _buildSectionHeader(Icons.font_download_rounded, '일괄 폰트 & 색상'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _fontFamilies.contains(first.textStyle.fontFamily) ? first.textStyle.fontFamily : _fontFamilies.first,
                  dropdownColor: const Color(0xFF262626),
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: InputDecoration(
                    labelText: '일괄 폰트 패밀리',
                    labelStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFF262626),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  items: _fontFamilies.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() {
                      for (final e in items) {
                        e.textStyle.fontFamily = val;
                      }
                    });
                    widget.onElementUpdated();
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildNumField('일괄 폰트크기', first.textStyle.fontSize, (val) {
                      setState(() {
                        for (final e in items) {
                          e.textStyle.fontSize = val.clamp(8.0, 120.0);
                        }
                      });
                      widget.onElementUpdated();
                    }),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          _pickColor(context, first.textStyle.color, '일괄 텍스트 색상 선택', (c) {
                            setState(() {
                              for (final e in items) {
                                e.textStyle.color = c;
                              }
                            });
                            widget.onElementUpdated();
                          });
                        },
                        icon: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: first.textStyle.color,
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: Colors.white38),
                          ),
                        ),
                        label: const Text('일괄 글자색', style: TextStyle(fontSize: 11, color: Colors.white)),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF383838))),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          _pickColor(context, first.boxStyle.backgroundColor, '일괄 배경 색상 선택', (c) {
                            setState(() {
                              for (final e in items) {
                                e.boxStyle.backgroundColor = c;
                              }
                            });
                            widget.onElementUpdated();
                          });
                        },
                        icon: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: first.boxStyle.backgroundColor,
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: Colors.white38),
                          ),
                        ),
                        label: const Text('일괄 배경색', style: TextStyle(fontSize: 11, color: Colors.white)),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF383838))),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSingleAlignIcon(String mode, IconData icon, String tooltip) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () => widget.onAlignSingle?.call(mode),
        borderRadius: BorderRadius.circular(5),
        hoverColor: const Color(0xFF3E3E3E),
        child: Container(
          width: 32,
          height: 26,
          alignment: Alignment.center,
          child: Icon(icon, size: 15, color: const Color(0xFFE0E0E0)),
        ),
      ),
    );
  }

  Widget _buildAlignBtn(String mode, IconData icon, String tooltip) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: widget.onAlignElements == null ? null : () => widget.onAlignElements!(mode),
        borderRadius: BorderRadius.circular(5),
        child: Container(
          width: 34,
          height: 28,
          decoration: BoxDecoration(
            color: const Color(0xFF383838),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Icon(icon, size: 15, color: const Color(0xFFE5E5E5)),
        ),
      ),
    );
  }

  Widget _buildFigmaEmptyActionRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF383838),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: const Color(0xFFB3B3B3)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(color: Color(0xFFE5E5E5), fontSize: 11.5),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.chevron_right, size: 14, color: Color(0xFF8C8C8C)),
          ],
        ),
      ),
    );
  }
}
