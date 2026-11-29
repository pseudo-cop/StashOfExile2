import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/core/di/service_locator.dart';
import 'package:stashofexile2/features/settings/presentation/settings_cubit.dart';
import 'package:stashofexile2/features/settings/presentation/settings_state.dart';

import '../../../helpers/fakes.dart';

void main() {
  group(SettingsCubit, () {
    late SettingsFakes fakes;

    setUp(() => fakes = SettingsFakes());

    test('starts with the defaults and the default league', () {
      final cubit = fakes.cubit();
      addTearDown(cubit.close);

      expect(cubit.state.settings, const AppSettings());
      expect(cubit.state.league, testLeague);
    });

    blocTest<SettingsCubit, SettingsState>(
      'load: the saved settings',
      setUp: () => fakes.repository.saved = const AppSettings(
        league: 'Standard',
        autoHideSeconds: 20,
      ),
      build: () => fakes.cubit(),
      act: (cubit) => cubit.load(),
      expect: () => [
        isA<SettingsState>()
            .having((s) => s.league, 'league', 'Standard')
            .having((s) => s.settings.autoHideSeconds, 'autoHide', 20)
            .having((s) => s.error, 'error', isNull),
      ],
    );

    blocTest<SettingsCubit, SettingsState>(
      'load failure: keeps the defaults and says so',
      setUp: () =>
          fakes.repository.error = const SettingsStorageException('locked'),
      build: () => fakes.cubit(),
      act: (cubit) => cubit.load(),
      expect: () => [
        isA<SettingsState>()
            .having((s) => s.settings, 'settings', const AppSettings())
            .having((s) => s.error, 'error', contains('could not be read')),
      ],
    );

    blocTest<SettingsCubit, SettingsState>(
      'setLeague and setListingStatus apply and save',
      build: () => fakes.cubit(),
      act: (cubit) async {
        await cubit.setLeague('Runes of Aldur');
        await cubit.setListingStatus(ListingStatus.online);
      },
      expect: () => [
        isA<SettingsState>().having(
          (s) => s.league,
          'league',
          'Runes of Aldur',
        ),
        isA<SettingsState>().having(
          (s) => s.settings.listingStatus,
          'status',
          ListingStatus.online,
        ),
      ],
      verify: (_) => expect(
        fakes.repository.saved,
        const AppSettings(
          league: 'Runes of Aldur',
          listingStatus: ListingStatus.online,
        ),
      ),
    );

    blocTest<SettingsCubit, SettingsState>(
      'a moving slider applies without saving; letting go saves',
      build: () => fakes.cubit(),
      act: (cubit) async {
        await cubit.setRollFraction(0.7, persist: false);
        await cubit.setRollFraction(0.8, persist: false);
        expect(fakes.repository.saves, 0);
        await cubit.setRollFraction(0.8);
      },
      verify: (cubit) {
        expect(cubit.state.settings.rollFraction, 0.8);
        expect(fakes.repository.saves, 1);
        expect(fakes.repository.saved?.rollFraction, 0.8);
      },
    );

    blocTest<SettingsCubit, SettingsState>(
      'values are kept inside their ranges',
      build: () => fakes.cubit(),
      act: (cubit) => cubit.setAutoHideSeconds(500),
      verify: (cubit) => expect(
        cubit.state.settings.autoHideSeconds,
        AppSettings.maxAutoHideSeconds,
      ),
    );

    blocTest<SettingsCubit, SettingsState>(
      'save failure: the change still applies, with a message',
      setUp: () =>
          fakes.repository.error = const SettingsStorageException('disk full'),
      build: () => fakes.cubit(),
      act: (cubit) => cubit.setLeague('Standard'),
      expect: () => [
        isA<SettingsState>()
            .having((s) => s.league, 'league', 'Standard')
            .having((s) => s.error, 'error', isNull),
        isA<SettingsState>()
            .having((s) => s.league, 'league', 'Standard')
            .having((s) => s.error, 'error', contains('could not be saved')),
      ],
    );

    blocTest<SettingsCubit, SettingsState>(
      'resetToDefaults',
      setUp: () => fakes.repository.saved = const AppSettings(
        league: 'Standard',
        rollFraction: 0.6,
      ),
      build: () => fakes.cubit(),
      act: (cubit) async {
        await cubit.load();
        await cubit.resetToDefaults();
      },
      verify: (cubit) {
        expect(cubit.state.settings, const AppSettings());
        expect(cubit.state.league, testLeague);
        expect(fakes.repository.saved, const AppSettings());
      },
    );

    blocTest<SettingsCubit, SettingsState>(
      'loadLeagues: the trade site leagues',
      setUp: () => fakes.statData.leagues = const [
        TradeLeague(id: 'Forbidden Rites', text: 'Forbidden Rites'),
        TradeLeague(id: 'Standard', text: 'Standard'),
      ],
      build: () => fakes.cubit(),
      act: (cubit) => cubit.loadLeagues(),
      verify: (cubit) => expect(
        [for (final l in cubit.state.leagueChoices) l.id],
        ['Forbidden Rites', 'Standard'],
      ),
    );

    blocTest<SettingsCubit, SettingsState>(
      'loadLeagues without trade data: no change',
      setUp: () =>
          fakes.statData.error = const StatDataUnavailableException('offline'),
      build: () => fakes.cubit(),
      act: (cubit) => cubit.loadLeagues(),
      expect: () => <SettingsState>[],
    );
  });

  group(SettingsState, () {
    test('leagueChoices keeps a league the site no longer lists', () {
      const state = SettingsState(
        defaultLeague: testLeague,
        settings: AppSettings(league: 'Old League'),
        leagues: [TradeLeague(id: 'Standard', text: 'Standard')],
      );

      expect(
        [for (final l in state.leagueChoices) l.id],
        ['Old League', 'Standard'],
      );
    });
  });

  test('priceCheckPreferences follows the settings', () {
    const state = SettingsState(
      defaultLeague: testLeague,
      settings: AppSettings(
        listingStatus: ListingStatus.any,
        rollFraction: 0.75,
        autoHideSeconds: 25,
      ),
    );

    final preferences = priceCheckPreferences(state);

    expect(preferences.league, testLeague);
    expect(preferences.autoHide, const Duration(seconds: 25));
    expect(
      preferences.searchOptions,
      const SearchOptions(rollFraction: 0.75, listingStatus: ListingStatus.any),
    );
  });
}
