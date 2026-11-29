import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/core/config/app_info.dart';
import 'package:stashofexile2/core/theme/app_theme.dart';
import 'package:stashofexile2/core/widgets/compact_dropdown.dart';
import 'package:stashofexile2/features/settings/presentation/settings_cubit.dart';
import 'package:stashofexile2/features/settings/presentation/settings_state.dart';

/// The labels for each listing status, as the trade site words them.
const listingStatusLabels = <ListingStatus, String>{
  .securable: 'Instant buyout',
  .available: 'Instant buyout or online',
  .online: 'Online sellers',
  .onlineLeague: 'Online in league',
  .any: 'Any',
};

/// The settings: league, listings, roll match and auto-hide. Each change
/// applies to the next price check and is saved right away.
class SettingsView extends StatelessWidget {
  /// Creates the view. [updateStatus] is shown in the Updates section; the
  /// composition root provides it, so settings do not depend on updates.
  const new({this.updateStatus, super.key});

  /// The update check's status and actions.
  final Widget? updateStatus;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) {
          final cubit = context.read<SettingsCubit>();
          final settings = state.settings;
          final percent = (settings.rollFraction * 100).round();
          return Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              if (state.error case final error?) _ErrorBanner(error),
              const SectionLabel('Trade'),
              _SettingRow(
                label: 'League',
                child: CompactDropdown<String>(
                  key: const Key('league'),
                  width: 200,
                  value: state.league,
                  onChanged: cubit.setLeague,
                  options: [
                    for (final league in state.leagueChoices)
                      (league.id, league.text),
                  ],
                ),
              ),
              _SettingRow(
                label: 'Listings',
                child: CompactDropdown<ListingStatus>(
                  key: const Key('listing-status'),
                  width: 200,
                  value: settings.listingStatus,
                  onChanged: cubit.setListingStatus,
                  options: [
                    for (final MapEntry(:key, :value)
                        in listingStatusLabels.entries)
                      (key, value),
                  ],
                ),
              ),
              const SectionLabel('Search'),
              _SliderSetting(
                key: const Key('roll-fraction'),
                label: 'Modifier rolls',
                valueLabel: '$percent%',
                value: settings.rollFraction,
                min: AppSettings.minRollFraction,
                max: AppSettings.maxRollFraction,
                divisions: 10,
                onChanged: (value) =>
                    cubit.setRollFraction(value, persist: false),
                onChangeEnd: cubit.setRollFraction,
                caption:
                    'Modifier filters start at $percent% of the item’s '
                    'rolls, so similar items count too.',
              ),
              const SectionLabel('Overlay'),
              _SliderSetting(
                key: const Key('auto-hide'),
                label: 'Hide prices after',
                valueLabel: '${settings.autoHideSeconds} s',
                value: settings.autoHideSeconds.toDouble(),
                min: AppSettings.minAutoHideSeconds.toDouble(),
                max: AppSettings.maxAutoHideSeconds.toDouble(),
                divisions:
                    AppSettings.maxAutoHideSeconds -
                    AppSettings.minAutoHideSeconds,
                onChanged: (value) =>
                    cubit.setAutoHideSeconds(value.round(), persist: false),
                onChangeEnd: (value) => cubit.setAutoHideSeconds(value.round()),
                caption: 'Hovering the prices keeps them up.',
              ),
              const SectionLabel('Updates'),
              _SettingRow(
                label: 'Check for updates at startup',
                child: SizedBox(
                  height: 24,
                  child: Switch(
                    key: const Key('check-for-updates'),
                    value: settings.checkForUpdates,
                    onChanged: (value) =>
                        cubit.setCheckForUpdates(enabled: value),
                  ),
                ),
              ),
              ?updateStatus,
            ],
          );
        },
      );
}

/// The settings panel's footer: reset, and the app version.
class SettingsFooter extends StatelessWidget {
  /// Creates the footer.
  const new({super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          'Stash of Exile 2  ·  v$appVersion  ·  Saved automatically',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textFaint),
        ),
      ),
      TextButton(
        key: const Key('reset'),
        onPressed: context.read<SettingsCubit>().resetToDefaults,
        child: const Text('Reset'),
      ),
    ],
  );
}

class _SettingRow extends StatelessWidget {
  const new({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        child,
      ],
    ),
  );
}

class _SliderSetting extends StatelessWidget {
  const new({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
    required this.onChangeEnd,
    required this.caption,
    super.key,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text(
              valueLabel,
              style: text.labelLarge?.copyWith(color: AppColors.gold),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            tickMarkShape: SliderTickMarkShape.noTickMark,
          ),
          child: SizedBox(
            height: 28,
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              padding: const .symmetric(horizontal: 4),
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
        ),
        Text(
          caption,
          style: text.bodySmall?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const new(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    margin: const .only(bottom: 4),
    padding: const .all(10),
    decoration: BoxDecoration(
      color: AppColors.warning.withValues(alpha: 0.12),
      borderRadius: const .all(.circular(6)),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.warning_amber_rounded,
          size: 16,
          color: AppColors.warning,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(message)),
      ],
    ),
  );
}
