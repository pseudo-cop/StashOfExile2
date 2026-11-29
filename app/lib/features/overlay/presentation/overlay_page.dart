import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/core/theme/app_theme.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_panel.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';
import 'package:stashofexile2/features/overlay/presentation/search_form_view.dart';

/// The width of panels that hold a form: the search form and the settings.
const widePanelWidth = 404.0;

/// The overlay's content: one panel in the window's top-left corner for the
/// current state. The rest of the window is transparent.
class OverlayPage extends StatelessWidget {
  /// Creates the page. [settingsBody] and [settingsFooter] fill the
  /// settings panel; the composition root provides them, so the overlay
  /// does not depend on the settings feature.
  const new({
    this.settingsBody = const SizedBox.shrink(),
    this.settingsFooter,
    super.key,
  });

  /// The settings panel's content.
  final Widget settingsBody;

  /// The settings panel's footer.
  final Widget? settingsFooter;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OverlayCubit>();
    final onPointerOver = cubit.setPointerOverPanel;

    return BlocBuilder<OverlayCubit, OverlayViewState>(
      builder: (context, state) => switch (state) {
        OverlayHidden() || OverlayCapturing() => const SizedBox.shrink(),
        // A new panel per capture, so each one starts translucent; updates
        // within a capture (form, searching, then prices) keep the same
        // panel, and with it the mouse-over state.
        OverlaySearchForm() => _Keys(
          onEnter: cubit.submitSearch,
          onEscape: cubit.hide,
          child: OverlayPanel(
            key: ValueKey(('capture', state.captureId)),
            width: wideSearchFormWidth,
            scrollable: true,
            startsOpaque: true,
            onClose: cubit.hide,
            onPointerOver: onPointerOver,
            onMoveStart: cubit.beginPanelMove,
            onMove: cubit.movePanel,
            onMoveEnd: cubit.endPanelMove,
            title: ItemTitle(
              name: state.item.name,
              typeLine: state.item.typeLine,
              color: AppColors.rarity(state.item.rarity),
              subtitle: 'Edit search · ${state.league}',
            ),
            body: SearchFormView(state: state),
            footer: SearchFormFooter(onSearch: cubit.submitSearch),
          ),
        ),
        OverlayPriceCheck() => OverlayPanel(
          key: ValueKey(('capture', state.captureId)),
          onClose: cubit.hide,
          onPointerOver: onPointerOver,
          onMoveStart: cubit.beginPanelMove,
          onMove: cubit.movePanel,
          onMoveEnd: cubit.endPanelMove,
          title: ItemTitle(
            name: state.item.name,
            typeLine: state.item.typeLine,
            color: AppColors.rarity(state.item.rarity),
          ),
          body: PriceCheckView(state: state),
          footer: _PriceCheckFooter(state: state),
        ),
        OverlaySettingsOpen(:final id) => _Keys(
          onEscape: cubit.hide,
          child: OverlayPanel(
            key: ValueKey(('settings', id)),
            width: wideSettingsWidth,
            scrollable: true,
            startsOpaque: true,
            onClose: cubit.hide,
            onPointerOver: onPointerOver,
            onMoveStart: cubit.beginPanelMove,
            onMove: cubit.movePanel,
            onMoveEnd: cubit.endPanelMove,
            title: const _PanelTitle(
              icon: Icons.tune_rounded,
              text: 'Settings',
            ),
            body: settingsBody,
            footer: settingsFooter,
          ),
        ),
        OverlayFailure(:final message, :final captureId) => OverlayPanel(
          key: ValueKey(('failure', captureId)),
          onClose: cubit.hide,
          onPointerOver: onPointerOver,
          onMoveStart: cubit.beginPanelMove,
          onMove: cubit.movePanel,
          onMoveEnd: cubit.endPanelMove,
          title: const _PanelTitle(
            icon: Icons.sell_outlined,
            text: 'Price check',
          ),
          body: OverlayNotice(
            icon: Icons.info_outline_rounded,
            message: message,
            color: AppColors.warning,
          ),
        ),
      },
    );
  }
}

/// The price check's footer: what was searched, then the actions: back to
/// the filters (when the check came from the search form) and opening the
/// search on the trade website (once it has finished).
class _PriceCheckFooter extends StatelessWidget {
  const new({required this.state});

  final OverlayPriceCheck state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OverlayCubit>();
    final result = state.result;
    final unmatched = state.built.unmatched.length;
    final filters = state.built.query.stats.where((f) => !f.disabled).length;
    final summary = [
      if (result != null) ...[
        _count(result.total, 'listing'),
        result.league,
        if (filters > 0) _count(filters, 'stat filter'),
      ],
      if (unmatched > 0) '${_count(unmatched, 'line')} not searched',
    ].join('  ·  ');
    final canGoBack = state.form != null;
    final canOpen = result != null && result.total > 0;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        if (summary.isNotEmpty) Text(summary),
        if (canGoBack || canOpen) ...[
          if (summary.isNotEmpty) const SizedBox(height: 6),
          Row(
            children: [
              if (canGoBack)
                TextButton.icon(
                  key: const Key('back-to-form'),
                  onPressed: cubit.backToSearchForm,
                  icon: const Icon(Icons.arrow_back_rounded, size: 15),
                  label: const Text('Edit filters'),
                ),
              Expanded(
                child: Align(
                  alignment: .centerRight,
                  child: canOpen
                      ? TextButton.icon(
                          key: const Key('open-trade'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.gold,
                          ),
                          onPressed: cubit.openOnTradeSite,
                          icon: const Icon(Icons.open_in_new_rounded, size: 15),
                          label: const Text(
                            'Open on trade site',
                            overflow: TextOverflow.ellipsis,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The search form panel's width.
const double wideSearchFormWidth = widePanelWidth;

/// The settings panel's width.
const double wideSettingsWidth = 380;

/// `1 listing`, `15 listings`.
String _count(int count, String noun) => '$count $noun${count == 1 ? '' : 's'}';

/// Enter and Esc for a panel that has keyboard focus. Takes the keyboard
/// when the window gets focus, so the keys work before a field is clicked.
class _Keys extends StatelessWidget {
  const new({required this.child, required this.onEscape, this.onEnter});

  final Widget child;
  final VoidCallback onEscape;
  final VoidCallback? onEnter;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      if (onEnter case final onEnter?) ...{
        const SingleActivator(LogicalKeyboardKey.enter): onEnter,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): onEnter,
      },
      const SingleActivator(LogicalKeyboardKey.escape): onEscape,
    },
    child: Focus(autofocus: true, child: child),
  );
}

/// A panel title with an icon, for panels that are not about an item.
class _PanelTitle extends StatelessWidget {
  const new({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .only(top: 4),
    child: Row(
      children: [
        Icon(icon, size: 16, color: AppColors.gold),
        const SizedBox(width: 8),
        Text(text, style: Theme.of(context).textTheme.titleMedium),
      ],
    ),
  );
}

/// The price check: the search status, then the prices, cheapest first.
class PriceCheckView extends StatelessWidget {
  /// Creates the view for [state].
  const new({required this.state, super.key});

  /// The price check to show.
  final OverlayPriceCheck state;

  @override
  Widget build(BuildContext context) => switch (state.status) {
    .searching => _Searching(league: state.league),
    .failed => OverlayNotice(
      icon: Icons.error_outline_rounded,
      message: state.message ?? 'The price check failed.',
      color: AppColors.warning,
    ),
    .done => _Prices(result: state.result!),
  };
}

class _Searching extends StatelessWidget {
  const new({required this.league});

  final String league;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SizedBox.square(
        dimension: 14,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      const SizedBox(width: 10),
      Flexible(
        child: Text(
          'Searching $league…',
          style: const TextStyle(color: AppColors.textMuted),
        ),
      ),
    ],
  );
}

class _Prices extends StatelessWidget {
  const new({required this.result});

  final TradeSearchResult result;

  @override
  Widget build(BuildContext context) {
    if (result.total == 0) {
      return OverlayNotice(
        icon: Icons.search_off_rounded,
        message: 'No listings in ${result.league}.',
      );
    }
    final groups = summarizePrices(result.listings);
    if (groups.isEmpty) {
      return const OverlayNotice(
        icon: Icons.search_off_rounded,
        message: 'The listings found have no price.',
      );
    }
    final text = Theme.of(context).textTheme;
    final [cheapest, ...others] = groups;
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Text(
          'CHEAPEST',
          style: text.labelSmall?.copyWith(color: AppColors.textFaint),
        ),
        const SizedBox(height: 2),
        Row(
          crossAxisAlignment: .baseline,
          textBaseline: .alphabetic,
          children: [
            Text(
              formatAmount(cheapest.amount),
              style: text.titleLarge?.copyWith(color: AppColors.gold),
            ),
            const SizedBox(width: 6),
            Expanded(child: Text(cheapest.currency, style: text.bodyLarge)),
            if (cheapest.count > 1) _CountChip(count: cheapest.count),
          ],
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final group in others)
            Padding(
              padding: const .symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${formatAmount(group.amount)} ${group.currency}',
                    ),
                  ),
                  if (group.count > 1) _CountChip(count: group.count),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

/// How many listings share a price, such as `×2`.
class _CountChip extends StatelessWidget {
  const new({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const .symmetric(horizontal: 7, vertical: 1),
    decoration: const BoxDecoration(
      color: AppColors.surfaceRaised,
      borderRadius: .all(.circular(10)),
    ),
    child: Text(
      '×$count',
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: AppColors.textMuted),
    ),
  );
}

/// `2.0` as `2`, `0.5` as `0.5`.
String formatAmount(double amount) => amount == amount.truncateToDouble()
    ? amount.toInt().toString()
    : amount.toString();
