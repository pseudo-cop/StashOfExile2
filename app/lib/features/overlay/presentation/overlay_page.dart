import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';

/// The overlay's content: a panel in the window's top-left corner. The rest
/// of the window is transparent.
class OverlayPage extends StatelessWidget {
  /// Creates the overlay page.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OverlayCubit, OverlayViewState>(
      builder: (context, state) => switch (state) {
        OverlayHidden() || OverlayCapturing() => const SizedBox.shrink(),
        OverlayShowingItem(:final itemText) => _Panel(
          // A new panel per capture, so each one starts translucent.
          key: ObjectKey(state),
          child: Text(
            itemText,
            style: const TextStyle(fontFamily: 'Consolas', fontSize: 13),
          ),
        ),
        OverlayFailure(:final message) => _Panel(
          key: ObjectKey(state),
          child: Text(message, style: const TextStyle(fontSize: 14)),
        ),
      },
    );
  }
}

/// The panel's opacity until the mouse first moves over it, so a fresh
/// overlay does not hide much of the game.
const overlayTranslucentOpacity = 0.6;

/// Shows [child] in a rounded panel with a close button.
///
/// Flutter creates a new panel for every capture (the page shows nothing
/// while capturing), so each overlay starts translucent; the first time the
/// mouse moves over it, it turns opaque and stays so until it hides.
class _Panel extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  bool _isOpaque = false;
  final GlobalKey _panelKey = GlobalKey();

  /// The panel's area in the window, in logical pixels.
  Rect? _panelRect() {
    final box = _panelKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cubit = context.read<OverlayCubit>();
    return Align(
      alignment: .topLeft,
      // The window is click-through except while the mouse is over the
      // panel, so the close button can be clicked.
      child: MouseRegion(
        onEnter: (_) {
          cubit.setPointerOverPanel(isOver: true);
          if (!_isOpaque) setState(() => _isOpaque = true);
        },
        onExit: (_) =>
            cubit.setPointerOverPanel(isOver: false, panelRect: _panelRect()),
        child: AnimatedOpacity(
          key: _panelKey,
          opacity: _isOpaque ? 1 : overlayTranslucentOpacity,
          duration: const Duration(milliseconds: 150),
          child: _decorated(colors, cubit),
        ),
      ),
    );
  }

  Widget _decorated(ColorScheme colors, OverlayCubit cubit) => Container(
    decoration: BoxDecoration(
      color: colors.surface.withValues(alpha: _isOpaque ? 1 : 0.92),
      borderRadius: const .all(.circular(8)),
      border: .all(color: colors.outlineVariant),
    ),
    child: Stack(
      children: [
        Padding(
          padding: const .fromLTRB(12, 12, 40, 12),
          // Mouse wheel scrolling is not wired up yet: long items are
          // clipped at the bottom.
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: colors.onSurface),
              child: widget.child,
            ),
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: IconButton(
            icon: const Icon(Icons.close),
            iconSize: 18,
            visualDensity: .compact,
            tooltip: 'Close',
            onPressed: cubit.hide,
          ),
        ),
      ],
    ),
  );
}
