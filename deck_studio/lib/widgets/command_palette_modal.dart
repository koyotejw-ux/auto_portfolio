import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CommandPaletteAction {
  final String id;
  final String title;
  final String category;
  final String shortcut;
  final IconData icon;
  final VoidCallback onExecute;

  const CommandPaletteAction({
    required this.id,
    required this.title,
    required this.category,
    this.shortcut = '',
    required this.icon,
    required this.onExecute,
  });
}

/// Figma / Linear / Raycast style Ctrl+K Quick Command Palette
class CommandPaletteModal extends StatefulWidget {
  final List<CommandPaletteAction> actions;

  const CommandPaletteModal({super.key, required this.actions});

  @override
  State<CommandPaletteModal> createState() => _CommandPaletteModalState();
}

class _CommandPaletteModalState extends State<CommandPaletteModal> {
  final TextEditingController _queryCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  int _selectedIndex = 0;

  List<CommandPaletteAction> get _filtered {
    final q = _queryCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return widget.actions;
    return widget.actions.where((a) {
      return a.title.toLowerCase().contains(q) ||
          a.category.toLowerCase().contains(q) ||
          a.shortcut.toLowerCase().contains(q);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _executeSelected() {
    final list = _filtered;
    if (list.isEmpty) return;
    final idx = _selectedIndex.clamp(0, list.length - 1);
    final action = list[idx];
    Navigator.pop(context);
    action.onExecute();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    if (_selectedIndex >= items.length && items.isNotEmpty) {
      _selectedIndex = items.length - 1;
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.only(top: 72, left: 24, right: 24, bottom: 24),
      alignment: Alignment.topCenter,
      child: KeyboardListener(
        focusNode: FocusNode(),
        onKeyEvent: (event) {
          if (event is! KeyDownEvent) return;
          if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            if (items.isNotEmpty) {
              setState(() => _selectedIndex = (_selectedIndex + 1) % items.length);
            }
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            if (items.isNotEmpty) {
              setState(() => _selectedIndex = (_selectedIndex - 1 + items.length) % items.length);
            }
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            Navigator.pop(context);
          }
        },
        child: Container(
          width: 580,
          constraints: const BoxConstraints(maxHeight: 460),
          decoration: BoxDecoration(
            color: const Color(0xFF2C2C2C),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF454545)),
            boxShadow: const [
              BoxShadow(color: Color(0x88000000), blurRadius: 32, offset: Offset(0, 14)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Search Input
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Color(0xFF3E3E3E))),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, size: 18, color: Color(0xFF0C8CE9)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _queryCtrl,
                        focusNode: _focusNode,
                        style: const TextStyle(color: Colors.white, fontSize: 13.5),
                        decoration: const InputDecoration(
                          hintText: '명령어, 스튜디오, 슬라이드 검색... (예: 3D, 모션, React, IA, 패키지)',
                          hintStyle: TextStyle(color: Color(0xFF8C8C8C), fontSize: 12.5),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                        onChanged: (_) => setState(() => _selectedIndex = 0),
                        onSubmitted: (_) => _executeSelected(),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3A3A3A),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text('ESC', style: TextStyle(color: Color(0xFF999999), fontSize: 10)),
                    ),
                  ],
                ),
              ),

              // Results List
              Flexible(
                child: items.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(28),
                        child: Text('일치하는 명령어가 없습니다.', style: TextStyle(color: Color(0xFF8C8C8C), fontSize: 12)),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: items.length,
                        itemBuilder: (_, idx) {
                          final a = items[idx];
                          final sel = idx == _selectedIndex;
                          return InkWell(
                            onTap: () {
                              Navigator.pop(context);
                              a.onExecute();
                            },
                            onHover: (h) {
                              if (h) setState(() => _selectedIndex = idx);
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: sel ? const Color(0xFF0C8CE9) : Colors.transparent,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Row(
                                children: [
                                  Icon(a.icon, size: 15, color: sel ? Colors.white : const Color(0xFFB3B3B3)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      a.title,
                                      style: TextStyle(
                                        color: sel ? Colors.white : const Color(0xFFF0F0F0),
                                        fontSize: 12,
                                        fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    a.category,
                                    style: TextStyle(
                                      color: sel ? Colors.white70 : const Color(0xFF8C8C8C),
                                      fontSize: 10.5,
                                    ),
                                  ),
                                  if (a.shortcut.isNotEmpty) ...[
                                    const SizedBox(width: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: sel ? Colors.white.withValues(alpha: 0.2) : const Color(0xFF3A3A3A),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        a.shortcut,
                                        style: TextStyle(
                                          color: sel ? Colors.white : const Color(0xFFB3B3B3),
                                          fontSize: 10,
                                          fontFamily: 'monospace',
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
