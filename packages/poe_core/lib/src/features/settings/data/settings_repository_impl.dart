import 'dart:convert';

import 'package:logging/logging.dart';
import 'package:poe_core/src/features/settings/data/dtos/app_settings_dto.dart';
import 'package:poe_core/src/features/settings/data/settings_local_data_source.dart';
import 'package:poe_core/src/features/settings/data/settings_mapper.dart';
import 'package:poe_core/src/features/settings/domain/entities/app_settings.dart';
import 'package:poe_core/src/features/settings/domain/settings_repository.dart';
import 'package:poe_core/src/features/settings/domain/settings_storage_exception.dart';

/// [SettingsRepository] on the local database.
class SettingsRepositoryImpl implements SettingsRepository {
  /// Creates the repository.
  const new(this._local);

  final SettingsLocalDataSource _local;

  static const _key = 'app';
  static final _log = Logger('settings');

  @override
  Future<AppSettings> load() async {
    final String? text;
    try {
      text = await _local.read(_key);
    } on Exception catch (error) {
      throw SettingsStorageException(
        'Could not read the settings',
        cause: error,
      );
    }
    if (text == null) return const AppSettings();
    try {
      final json = jsonDecode(text);
      if (json is! Map<String, dynamic>) {
        throw const FormatException('not a JSON object');
      }
      return settingsFromDto(AppSettingsDto.fromJson(json));
    } on Object catch (error) {
      // A damaged document must not keep the app from starting: fall back
      // to the defaults, which the next save writes over it.
      _log.warning('Saved settings are unreadable; using the defaults', error);
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    try {
      await _local.write(_key, jsonEncode(settingsToDto(settings).toJson()));
    } on Exception catch (error) {
      throw SettingsStorageException(
        'Could not save the settings',
        cause: error,
      );
    }
  }
}
