import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/settings/presentation/settings_state.dart';

/// Holds the user's settings: loads them at startup, applies each change
/// right away and saves it.
class SettingsCubit extends Cubit<SettingsState> {
  /// Creates the cubit. [defaultLeague] is searched until the user picks a
  /// league.
  new({
    required this._loadSettings,
    required this._saveSettings,
    required this._loadStatData,
    required String defaultLeague,
  }) : super(SettingsState(defaultLeague: defaultLeague));

  final LoadSettings _loadSettings;
  final SaveSettings _saveSettings;
  final LoadStatData _loadStatData;

  static final _log = Logger('settings');

  static const _saveFailed =
      'The settings could not be saved. They apply until the app closes.';

  /// Loads the saved settings. On failure the defaults stay in use.
  Future<void> load() async {
    try {
      final settings = await _loadSettings();
      emit(state.copyWith(settings: settings));
      _log.info('Settings loaded: league ${state.league}');
    } on SettingsStorageException catch (error) {
      _log.warning('Could not load the settings', error);
      emit(
        state.copyWith(
          error: 'The saved settings could not be read. Using the defaults.',
        ),
      );
    }
  }

  /// Loads the trade site's leagues for the league choice. Without trade
  /// data the choice shows only the current league.
  Future<void> loadLeagues() async {
    try {
      final data = await _loadStatData();
      emit(state.copyWith(leagues: data.leagues, error: state.error));
    } on StatDataUnavailableException catch (error) {
      _log.info('No leagues to choose from: $error');
    }
  }

  /// Searches [league] from now on.
  Future<void> setLeague(String league) =>
      _change((s) => s.copyWith(league: league));

  /// Includes [status] listings from now on.
  Future<void> setListingStatus(ListingStatus status) =>
      _change((s) => s.copyWith(listingStatus: status));

  /// Uses [fraction] of each roll as the search's lower bound. With
  /// [persist] false the change applies but is not saved yet, for a slider
  /// that is still moving.
  Future<void> setRollFraction(double fraction, {bool persist = true}) =>
      _change((s) => s.copyWith(rollFraction: fraction), persist: persist);

  /// Keeps the prices up for [seconds]. With [persist] false the change
  /// applies but is not saved yet.
  Future<void> setAutoHideSeconds(int seconds, {bool persist = true}) =>
      _change((s) => s.copyWith(autoHideSeconds: seconds), persist: persist);

  /// Looks for a newer version at startup ([enabled] true) or not.
  Future<void> setCheckForUpdates({required bool enabled}) =>
      _change((s) => s.copyWith(checkForUpdates: enabled));

  /// Goes back to the default settings.
  Future<void> resetToDefaults() => _change((_) => const AppSettings());

  Future<void> _change(
    AppSettings Function(AppSettings) edit, {
    bool persist = true,
  }) async {
    final changed = edit(state.settings).clamped();
    emit(state.copyWith(settings: changed));
    if (!persist) return;
    try {
      await _saveSettings(changed);
      _log.fine('Settings saved: $changed');
    } on SettingsStorageException catch (error) {
      _log.warning('Could not save the settings', error);
      if (state.settings == changed) emit(state.copyWith(error: _saveFailed));
    }
  }
}
