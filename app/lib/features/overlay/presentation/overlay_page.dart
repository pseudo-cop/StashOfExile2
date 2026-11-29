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
          child: Text(
            itemText,
            style: const TextStyle(fontFamily: 'Consolas', fontSize: 13),
          ),
        ),
        OverlayFailure(:final message) => _Panel(
          child: Text(message, style: const TextStyle(fontSize: 14)),
        ),
      },
    );
  }
}

class _Panel extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cubit = context.read<OverlayCubit>();
    return Align(
      alignment: .topLeft,
      // The window is click-through except while the mouse is over the
      // panel, so the close button can be clicked.
      child: MouseRegion(
        onEnter: (_) => cubit.setPointerOverPanel(isOver: true),
        onExit: (_) => cubit.setPointerOverPanel(isOver: false),
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: 0.92),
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
                    child: child,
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
        ),
      ),
    );
  }
}
