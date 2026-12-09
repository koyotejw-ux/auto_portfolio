import 'package:flutter/material.dart';
import '../models/deck_model.dart';

enum FigmaToolMode {
  select, // V
  frame, // F
  rect, // R
  text, // T
  component, // Shift + I
  hand, // H
}

/// Authentic Figma UI3 Bottom Floating Pill Toolbar
class FigmaToolbar extends StatelessWidget {
  final FigmaToolMode activeMode;
  final ValueChanged<FigmaToolMode> onModeChanged;
  final DeckElement? selectedElement;
  final VoidCallback onAddText;
  final VoidCallback onAddCard;
  final VoidCallback onAddFrame;
  final VoidCallback onOpenComponentLibrary;
  final VoidCallback onOpenDesignSystem;
  final VoidCallback onDuplicateSelected;
  final VoidCallback onCutSelected;
  final VoidCallback onCopySelected;
  final VoidCallback onPasteSelected;
  final VoidCallback onCopyProperties;
  final VoidCallback onPasteProperties;
  final VoidCallback? onToggleMainComponent;
  final bool canPaste;
  final bool canPasteProperties;
  final VoidCallback onDeleteSelected;
  final VoidCallback onBringToFront;
  final VoidCallback onSendToBack;
  final VoidCallback onGroupSelected;
  final VoidCallback onUngroupSelected;
  final VoidCallback onToggleAutoLayout;
  final ValueChanged<String> onAlignSelected;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final bool canUndo;
  final bool canRedo;
  final double zoomScale;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onZoomFit;
  final VoidCallback? onOpenAiAgent;
  final VoidCallback? onOpenPlayConsole;
  final VoidCallback? onOpenFigJam;
  final VoidCallback? onOpen3DStudio;
  final VoidCallback? onOpen3DMapEditor;
  final VoidCallback? onOpenUnityUiEditor;
  final VoidCallback? onOpenMotionStudio;

  const FigmaToolbar({
    super.key,
    required this.activeMode,
    required this.onModeChanged,
    required this.selectedElement,
    required this.onAddText,
    required this.onAddCard,
    required this.onAddFrame,
    required this.onOpenComponentLibrary,
    required this.onOpenDesignSystem,
    required this.onDuplicateSelected,
    required this.onCutSelected,
    required this.onCopySelected,
    required this.onPasteSelected,
    required this.onCopyProperties,
    required this.onPasteProperties,
    this.onToggleMainComponent,
    required this.canPaste,
    this.canPasteProperties = false,
    required this.onDeleteSelected,
    required this.onBringToFront,
    required this.onSendToBack,
    required this.onGroupSelected,
    required this.onUngroupSelected,
    required this.onToggleAutoLayout,
    required this.onAlignSelected,
    required this.onUndo,
    required this.onRedo,
    required this.canUndo,
    required this.canRedo,
    required this.zoomScale,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onZoomFit,
    this.onOpenAiAgent,
    this.onOpenPlayConsole,
    this.onOpenFigJam,
    this.onOpen3DStudio,
    this.onOpen3DMapEditor,
    this.onOpenUnityUiEditor,
    this.onOpenMotionStudio,
  });

  static const Color _surface = Color(0xFF2C2C2C);
  static const Color _border = Color(0xFF3E3E3E);
  static const Color _figmaBlue = Color(0xFF0C8CE9);
  static const Color _figmaPurple = Color(0xFF9747FF);

  @override
  Widget build(BuildContext context) {
    final hasSel = selectedElement != null;
    final isComp = selectedElement?.isComponent == true;
    final isAutoLayout = selectedElement != null &&
        selectedElement!.autoLayoutDirection != AutoLayoutDirection.none;

    final maxToolbarW = (MediaQuery.of(context).size.width - 540).clamp(320.0, 960.0);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxToolbarW),
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border, width: 1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
          // Core Figma UI3 Tool Group
          _buildToolButton(
            mode: FigmaToolMode.select,
            icon: Icons.near_me_outlined,
            tooltip: 'Move (V)',
          ),
          _buildToolButton(
            mode: FigmaToolMode.frame,
            icon: Icons.tag,
            tooltip: 'Frame (F)',
            onSpecialPress: onAddFrame,
          ),
          _buildToolButton(
            mode: FigmaToolMode.rect,
            icon: Icons.crop_square_rounded,
            tooltip: 'Rectangle (R)',
            onSpecialPress: onAddCard,
          ),
          _buildToolButton(
            mode: FigmaToolMode.text,
            icon: Icons.title_rounded,
            tooltip: 'Text (T)',
            onSpecialPress: onAddText,
          ),
          _buildToolButton(
            mode: FigmaToolMode.component,
            icon: Icons.grid_view_rounded,
            tooltip: 'Assets & Components (Shift+I)',
            onSpecialPress: onOpenComponentLibrary,
          ),
          _buildToolButton(
            mode: FigmaToolMode.hand,
            icon: Icons.pan_tool_outlined,
            tooltip: 'Hand tool (H)',
          ),

          _buildDivider(),

          // Contextual Figma Actions (Component / Auto Layout / Group / Duplicate)
          if (hasSel) ...[
            _buildIconButton(
              icon: Icons.diamond_outlined,
              tooltip: isComp ? 'Detach Main Component' : 'Create component (Ctrl+Alt+K)',
              enabled: true,
              isActive: isComp,
              activeColor: _figmaPurple,
              onPressed: onToggleMainComponent ?? () {},
            ),
            _buildIconButton(
              icon: Icons.view_quilt_outlined,
              tooltip: 'Auto layout (Shift+A)',
              enabled: true,
              isActive: isAutoLayout,
              onPressed: onToggleAutoLayout,
            ),
            _buildIconButton(
              icon: Icons.content_copy_rounded,
              tooltip: 'Duplicate (Ctrl+D)',
              enabled: true,
              onPressed: onDuplicateSelected,
            ),
            _buildIconButton(
              icon: Icons.delete_outline_rounded,
              tooltip: 'Delete (Del)',
              enabled: true,
              onPressed: onDeleteSelected,
            ),
            _buildDivider(),
          ],

          // Undo / Redo (Subtle monochrome)
          _buildIconButton(
            icon: Icons.undo_rounded,
            tooltip: 'Undo (Ctrl+Z)',
            enabled: canUndo,
            onPressed: onUndo,
          ),
          _buildIconButton(
            icon: Icons.redo_rounded,
            tooltip: 'Redo (Ctrl+Shift+Z)',
            enabled: canRedo,
            onPressed: onRedo,
          ),

          _buildDivider(),

          // Figma UI3 Actions / Variables / FigJam / AI Pill
          _buildActionChip(
            icon: Icons.tune_rounded,
            label: 'Variables',
            tooltip: 'Local Variables & Design System',
            onPressed: onOpenDesignSystem,
          ),
          if (onOpenFigJam != null) ...[
            const SizedBox(width: 4),
            _buildActionChip(
              icon: Icons.account_tree_rounded,
              label: 'FigJam',
              tooltip: 'FigJam Flowchart / IA / Charts',
              accentColor: const Color(0xFF10B981),
              onPressed: onOpenFigJam!,
            ),
          ],
          if (onOpen3DStudio != null) ...[
            const SizedBox(width: 4),
            _buildActionChip(
              icon: Icons.view_in_ar_rounded,
              label: '3D',
              tooltip: '3D Engine Studio (Unity / Unreal / Blender / Godot)',
              accentColor: const Color(0xFF38BDF8),
              onPressed: onOpen3DStudio!,
            ),
          ],
          if (onOpen3DMapEditor != null) ...[
            const SizedBox(width: 4),
            _buildActionChip(
              icon: Icons.terrain_rounded,
              label: '3D Map',
              tooltip: '3D Map Editor (chapters.json 웨이포인트 · 나무/지형지물 직접 편집)',
              accentColor: const Color(0xFF34D399),
              onPressed: onOpen3DMapEditor!,
            ),
          ],
          if (onOpenUnityUiEditor != null) ...[
            const SizedBox(width: 4),
            _buildActionChip(
              icon: Icons.gamepad_rounded,
              label: 'Unity UI',
              tooltip: 'Unity In-Game HUD / UI 비주얼 편집기 (unity_ui_layout.json)',
              accentColor: const Color(0xFFA78BFA),
              onPressed: onOpenUnityUiEditor!,
            ),
          ],
          if (onOpenMotionStudio != null) ...[
            const SizedBox(width: 4),
            _buildActionChip(
              icon: Icons.animation_rounded,
              label: 'Motion',
              tooltip: '모션 / 애니메이션 스튜디오 (아이콘 · 벡터 · 이미지 · Lottie)',
              accentColor: const Color(0xFFFB7185),
              onPressed: onOpenMotionStudio!,
            ),
          ],
          if (onOpenAiAgent != null) ...[
            const SizedBox(width: 4),
            _buildActionChip(
              icon: Icons.auto_awesome,
              label: 'AI',
              tooltip: 'AI Design Assistant',
              accentColor: _figmaPurple,
              onPressed: onOpenAiAgent!,
            ),
          ],
          if (onOpenPlayConsole != null) ...[
            const SizedBox(width: 4),
            _buildIconButton(
              icon: Icons.storefront_outlined,
              tooltip: 'Google Play Console Studio',
              enabled: true,
              onPressed: onOpenPlayConsole!,
            ),
          ],
        ],
      ),
      ),
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 20,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: const Color(0xFF424242),
    );
  }

  Widget _buildToolButton({
    required FigmaToolMode mode,
    required IconData icon,
    required String tooltip,
    VoidCallback? onSpecialPress,
  }) {
    final isActive = activeMode == mode;
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 400),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            onModeChanged(mode);
            if (onSpecialPress != null) onSpecialPress();
          },
          borderRadius: BorderRadius.circular(8),
          hoverColor: const Color(0xFF383838),
          child: Container(
            width: 34,
            height: 34,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: isActive ? _figmaBlue : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 17,
              color: isActive ? Colors.white : const Color(0xFFE0E0E0),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required String tooltip,
    required bool enabled,
    required VoidCallback onPressed,
    bool isActive = false,
    Color activeColor = _figmaBlue,
  }) {
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 400),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(8),
          hoverColor: const Color(0xFF383838),
          child: Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: isActive ? activeColor.withValues(alpha: 0.22) : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 16,
              color: !enabled
                  ? const Color(0xFF5A5A5A)
                  : (isActive ? activeColor : const Color(0xFFE0E0E0)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionChip({
    required IconData icon,
    required String label,
    required String tooltip,
    required VoidCallback onPressed,
    Color? accentColor,
  }) {
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 400),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          hoverColor: const Color(0xFF424242),
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF383838),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: accentColor ?? const Color(0xFFE0E0E0)),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFFF0F0F0),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
