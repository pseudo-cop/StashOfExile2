import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';
import 'package:stashofexile2/features/overlay/presentation/search_form_view.dart';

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
        // A new panel per capture, so each one starts translucent; updates
        // within a capture (form, searching, then prices) keep the same
        // panel, and with it the mouse-over state.
        OverlaySearchForm() => _Panel(
          key: ValueKey(('capture', state.captureId)),
          scrollable: true,
          child: SearchFormView(state: state),
        ),
        OverlayPriceCheck() => _Panel(
          key: ValueKey(('capture', state.captureId)),
          child: PriceCheckView(state: state),
        ),
        OverlayFailure(:final message, :final captureId) => _Panel(
          key: ValueKey(('failure', captureId)),
          child: Text(message, style: const TextStyle(fontSize: 14)),
        ),
      },
    );
  }
}

/// The price check: the item, then the search status or the prices.
class PriceCheckView extends StatelessWidget {
  /// Creates the view for [state].
  const new({required this.state, super.key});

  /// The price check to show.
  final OverlayPriceCheck state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = state.item;
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        if (item.name case final name?)
          Text(name, style: theme.textTheme.titleMedium),
        Text(
          item.typeLine,
          style: item.name == null
              ? theme.textTheme.titleMedium
              : theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        ...switch (state.status) {
          .searching => [Text('Searching ${state.league}...', style: muted)],
          .failed => [Text(state.message ?? 'The price check failed.')],
          .done => _prices(state.result!, theme, muted),
        },
        if (state.built.unmatched.isNotEmpty)
          Padding(
            padding: const .only(top: 6),
            child: Text(
              '${state.built.unmatched.length} line(s) not searched',
              style: muted.copyWith(fontSize: 12),
            ),
          ),
      ],
    );
  }

  List<Widget> _prices(
    TradeSearchResult result,
    ThemeData theme,
    TextStyle muted,
  ) {
    if (result.total == 0) {
      return [Text('No listings in ${result.league}.')];
    }
    final groups = summarizePrices(result.listings);
    final filters = state.built.query.stats.where((f) => !f.disabled).length;
    return [
      for (final (index, group) in groups.indexed)
        Text(
          '${formatAmount(group.amount)} ${group.currency}'
          '${group.count > 1 ? '  x${group.count}' : ''}',
          style: index == 0
              ? theme.textTheme.titleLarge
              : theme.textTheme.bodyLarge,
        ),
      const SizedBox(height: 6),
      Text(
        '${result.total} listing(s) in ${result.league}'
        '${filters > 0 ? ' - $filters stat filter(s)' : ''}',
        style: muted.copyWith(fontSize: 12),
      ),
    ];
  }
}

/// `2.0` as `2`, `0.5` as `0.5`.
String formatAmount(double amount) => amount == amount.truncateToDouble()
    ? amount.toInt().toString()
    : amount.toString();

/// The panel's opacity until the mouse first moves over it, so a fresh
/// overlay does not hide much of the game.
const overlayTranslucentOpacity = 0.6;

/// Shows [child] in a rounded panel with a close button.
///
/// Flutter creates a new panel for every capture (the page shows nothing
/// while capturing), so each overlay starts translucent; the first time the
/// mouse moves over it, it turns opaque and stays so until it hides.
class _Panel extends StatefulWidget {
  const new({required this.child, this.scrollable = false, super.key});

  final Widget child;

  /// Whether the mouse wheel scrolls the content: on for the search form,
  /// which may be longer than the window.
  final bool scrollable;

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
          // Only the form scrolls; long price checks are clipped at the
          // bottom.
          child: SingleChildScrollView(
            physics: widget.scrollable
                ? null
                : const NeverScrollableScrollPhysics(),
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
