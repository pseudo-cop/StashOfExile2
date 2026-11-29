import 'package:poe_core/src/features/settings/domain/entities/app_settings.dart';
import 'package:poe_core/src/features/settings/domain/settings_repository.dart';
import 'package:poe_core/src/features/settings/domain/settings_storage_exception.dart';

/// Loads the user's settings.
class LoadSettings {
  /// Creates the use case.
  const new(this._repository);

  final SettingsRepository _repository;

  /// Returns the saved settings, within their allowed ranges, or the
  /// defaults when none are saved.
  ///
  /// Throws a [SettingsStorageException] when the storage fails.
  Future<AppSettings> call() async => (await _repository.load()).clamped();
}
