import 'dart:io';
import 'package:flutter/material.dart';
import '../models/deck_model.dart';
import 'fullscreen_export_modal.dart';

/// Interactive Clickable Prototype Player (Figma Present Mode).
/// Supports clicking any element with `prototypeTargetSlideId` to navigate with Fade / Slide transitions.
class PrototypePlayerModal extends StatefulWidget {
  final PortfolioProject project;
  final int initialSlideIndex;

  const PrototypePlayerModal({
    super.key,
    required this.project,
    this.initialSlideIndex = 0,
  });

  @override
  State<PrototypePlayerModal> createState() => _PrototypePlayerModalState();
}

class _PrototypePlayerModalState extends State<PrototypePlayerModal> {
  late int _currentIndex;
  String _lastTransition = 'fade';
  bool _showHotspots = true;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialSlideIndex.clamp(0, widget.project.slides.length - 1);
  }

  void _navigateToSlideId(String targetId, String transition) {
    final idx = widget.project.slides.indexWhere((s) => s.id == targetId);
    if (idx != -1 && idx != _currentIndex) {
      setState(() {
        _lastTransition = transition;
        _currentIndex = idx;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = widget.project.slides[_currentIndex];
    return Dialog(
      backgroundColor: const Color(0xFF141418),
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFF3E3E3E)),
      ),
      child: SizedBox(
        width: 1320,
        height: 820,
        child: Column(
          children: [
            // Top Present Bar
            Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: const BoxDecoration(
                color: Color(0xFF222226),
                border: Border(bottom: BorderSide(color: Color(0xFF38383E))),
                borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.play_circle_filled_rounded, size: 17, color: Color(0xFF0C8CE9)),
                  const SizedBox(width: 8),
                  Text(
                    'Prototype Present — ${slide.title} (${_currentIndex + 1} / ${widget.project.slides.length})',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => setState(() => _showHotspots = !_showHotspots),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _showHotspots ? const Color(0xFF0C8CE9).withValues(alpha: 0.25) : const Color(0xFF383838),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _showHotspots ? '🔵 클릭 핫스팟 표시 ON' : '클릭 핫스팟 OFF',
                        style: const TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 14, color: Color(0xFF38BDF8)),
                    label: const Text('PDF / HTML 내보내기', style: TextStyle(fontSize: 11)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF424242)),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    ),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => FullscreenExportModal(project: widget.project),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18, color: Color(0xFFB3B3B3)),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Interactive Prototype Viewport
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: AnimatedSwitcher(
                      duration: Duration(milliseconds: _lastTransition == 'instant' ? 1 : 280),
                      transitionBuilder: (child, anim) {
                        if (_lastTransition == 'slide') {
                          return SlideTransition(
                            position: Tween<Offset>(begin: const Offset(0.15, 0), end: Offset.zero).animate(anim),
                            child: FadeTransition(opacity: anim, child: child),
                          );
                        }
                        return FadeTransition(opacity: anim, child: child);
                      },
                      child: Container(
                        key: ValueKey(slide.id),
                        width: 1920,
                        height: 1080,
                        decoration: BoxDecoration(
                          color: slide.backgroundColor,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 36)],
                        ),
                        child: Stack(
                          children: slide.elements.where((e) => e.isVisible).map((elem) {
                            final targetId = elem.props['prototypeTargetSlideId'] as String?;
                            final transition = (elem.props['prototypeTransition'] as String?) ?? 'fade';
                            final hasLink = targetId != null && targetId.isNotEmpty;
                            final imgPath = elem.props['imagePath'] as String?;
                            final title = (elem.props['title'] ?? elem.props['text'] ?? '').toString();

                            Widget content;
                            if (imgPath != null && File(imgPath).existsSync()) {
                              content = ClipRRect(
                                borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius),
                                child: Image.file(File(imgPath), fit: BoxFit.cover, width: elem.width, height: elem.height),
                              );
                            } else {
                              content = Container(
                                alignment: Alignment.center,
                                padding: EdgeInsets.all(elem.boxStyle.padding),
                                decoration: BoxDecoration(
                                  color: elem.type == ElementType.text ? Colors.transparent : elem.boxStyle.backgroundColor,
                                  borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius),
                                  border: elem.boxStyle.borderWidth > 0 && elem.type != ElementType.text
                                      ? Border.all(color: elem.boxStyle.borderColor, width: elem.boxStyle.borderWidth)
                                      : null,
                                ),
                                child: Text(
                                  title.isNotEmpty ? title : elem.name,
                                  style: TextStyle(
                                    color: elem.textStyle.color,
                                    fontSize: elem.textStyle.fontSize,
                                    fontWeight: elem.textStyle.fontWeight,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              );
                            }

                            return Positioned(
                              left: elem.x,
                              top: elem.y,
                              width: elem.width,
                              height: elem.height,
                              child: MouseRegion(
                                cursor: hasLink ? SystemMouseCursors.click : SystemMouseCursors.basic,
                                child: GestureDetector(
                                  onTap: hasLink ? () => _navigateToSlideId(targetId, transition) : null,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      content,
                                      if (hasLink && _showHotspots)
                                        IgnorePointer(
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF0C8CE9).withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(elem.boxStyle.borderRadius),
                                              border: Border.all(color: const Color(0xFF38BDF8), width: 3),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Navigation Bar
            Container(
              height: 44,
              color: const Color(0xFF222226),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded, color: Colors.white),
                    onPressed: _currentIndex > 0 ? () => setState(() => _currentIndex--) : null,
                  ),
                  Text(
                    '${_currentIndex + 1} / ${widget.project.slides.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded, color: Colors.white),
                    onPressed: _currentIndex < widget.project.slides.length - 1
                        ? () => setState(() => _currentIndex++)
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
