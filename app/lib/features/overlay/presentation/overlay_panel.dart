import 'package:flutter/material.dart';
import 'package:stashofexile2/core/theme/app_theme.dart';

/// The panel's opacity until the mouse first moves over it, so a fresh
/// price check does not hide much of the game.
const overlayTranslucentOpacity = 0.6;

/// Space around the panel inside the window, for its shadow.
const _margin = 8.0;

/// The overlay's panel: a rounded card in the window's top-left corner with
/// a header ([title] and a close button), a [body] and an optional
/// [footer]. The rest of the window stays transparent.
///
/// A panel starts translucent unless [startsOpaque]; the first time the
/// mouse moves over it, it turns opaque and stays so. Flutter creates a new
/// panel for each capture (give each one its own key), so each starts
/// translucent again.
class OverlayPanel extends StatefulWidget {
  /// Creates the panel.
  const new({
    required this.title,
    required this.body,
    required this.onClose,
    required this.onPointerOver,
    this.onMoveStart,
    this.onMove,
    this.onMoveEnd,
    this.footer,
    this.width = 320,
    this.scrollable = false,
    this.startsOpaque = false,
    super.key,
  });

  /// The header, left of the close button.
  final Widget title;

  /// The content.
  final Widget body;

  /// Shown under the content on a slightly raised background.
  final Widget? footer;

  /// Runs when the close button is clicked.
  final VoidCallback onClose;

  /// Runs when the mouse enters (`isOver` true) or leaves the panel; a
  /// leave carries the panel's area in the window, in logical pixels.
  final void Function({required bool isOver, Rect? panelRect}) onPointerOver;

  /// Runs when a drag on the header starts: the panel moves with the mouse
  /// until [onMoveEnd]. Null makes the header not draggable.
  final VoidCallback? onMoveStart;

  /// Runs while the header is dragged.
  final VoidCallback? onMove;

  /// Runs when the drag ends.
  final VoidCallback? onMoveEnd;

  /// The panel's width, in logical pixels.
  final double width;

  /// Whether the mouse wheel scrolls the body: on for long panels such as
  /// the search form. Otherwise a long body is clipped.
  final bool scrollable;

  /// Whether the panel is opaque from the start: for panels the user opened
  /// on purpose and will work in.
  final bool startsOpaque;

  @override
  State<OverlayPanel> createState() => _OverlayPanelState();
}

class _OverlayPanelState extends State<OverlayPanel> {
  late bool _isOpaque = widget.startsOpaque;
  final GlobalKey _panelKey = GlobalKey();

  /// The panel's area in the window, in logical pixels.
  Rect? _panelRect() {
    final box = _panelKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .all(_margin),
    child: Align(
      alignment: .topLeft,
      // The window is click-through except while the mouse is over the
      // panel, so the panel's controls can be clicked.
      child: MouseRegion(
        onEnter: (_) {
          widget.onPointerOver(isOver: true);
          if (!_isOpaque) setState(() => _isOpaque = true);
        },
        onExit: (_) =>
            widget.onPointerOver(isOver: false, panelRect: _panelRect()),
        child: AnimatedOpacity(
          key: _panelKey,
          opacity: _isOpaque ? 1 : overlayTranslucentOpacity,
          duration: const Duration(milliseconds: 160),
          child: _card(context),
        ),
      ),
    ),
  );

  Widget _card(BuildContext context) {
    const radius = Radius.circular(12);
    return LayoutBuilder(
      builder: (context, constraints) => Container(
        width: widget.width,
        constraints: BoxConstraints(maxHeight: constraints.maxHeight),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: _isOpaque ? 0.98 : 0.94),
          borderRadius: const .all(radius),
          border: .all(color: AppColors.outline),
          boxShadow: const [
            BoxShadow(
              color: Color(0x73000000),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const .all(radius),
          child: DefaultTextStyle.merge(
            style: Theme.of(context).textTheme.bodyMedium,
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                _draggable(
                  Padding(
                    padding: const .fromLTRB(16, 12, 8, 12),
                    child: Row(
                      crossAxisAlignment: .start,
                      children: [
                        Expanded(child: widget.title),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          tooltip: 'Close',
                          onPressed: widget.onClose,
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const .fromLTRB(16, 12, 16, 14),
                    physics: widget.scrollable
                        ? null
                        : const NeverScrollableScrollPhysics(),
                    child: widget.body,
                  ),
                ),
                if (widget.footer case final footer?) ...[
                  const Divider(),
                  ColoredBox(
                    color: AppColors.surfaceRaised.withValues(alpha: 0.6),
                    child: Padding(
                      padding: const .fromLTRB(16, 9, 12, 9),
                      child: DefaultTextStyle.merge(
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.textMuted),
                        child: footer,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

extension on _OverlayPanelState {
  /// [header] as the panel's drag handle: dragging it moves the panel.
  Widget _draggable(Widget header) {
    final onMoveStart = widget.onMoveStart;
    if (onMoveStart == null) return header;
    return MouseRegion(
      cursor: SystemMouseCursors.move,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) => onMoveStart(),
        onPanUpdate: (_) => widget.onMove?.call(),
        onPanEnd: (_) => widget.onMoveEnd?.call(),
        onPanCancel: () => widget.onMoveEnd?.call(),
        child: header,
      ),
    );
  }
}

/// An item's name in its rarity colour, with its base type under it, and an
/// optional [subtitle] line.
class ItemTitle extends StatelessWidget {
  /// Creates the title for an item named [name] (null for items without a
  /// name) of base type [typeLine].
  const new({
    required this.name,
    required this.typeLine,
    required this.color,
    this.subtitle,
    super.key,
  });

  /// The item's name, or null when it has none (currency, normal items).
  final String? name;

  /// The item's base type.
  final String typeLine;

  /// The name's colour.
  final Color color;

  /// A line under the title, such as the league searched.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final title = text.titleMedium?.copyWith(color: color);
    final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        if (name case final name?) ...[
          Text(name, style: title),
          Text(typeLine, style: muted),
        ] else
          Text(typeLine, style: title),
        if (subtitle case final subtitle?)
          Padding(
            padding: const .only(top: 2),
            child: Text(
              subtitle,
              style: muted?.copyWith(color: AppColors.textFaint),
            ),
          ),
      ],
    );
  }
}

/// An icon and a message, for empty and failed states.
class OverlayNotice extends StatelessWidget {
  /// Creates the notice.
  const new({
    required this.icon,
    required this.message,
    this.color = AppColors.textMuted,
    super.key,
  });

  /// The icon.
  final IconData icon;

  /// The message.
  final String message;

  /// The icon's colour.
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: .start,
    children: [
      Padding(
        padding: const .only(top: 1),
        child: Icon(icon, size: 18, color: color),
      ),
      const SizedBox(width: 10),
      Expanded(child: Text(message)),
    ],
  );
}
