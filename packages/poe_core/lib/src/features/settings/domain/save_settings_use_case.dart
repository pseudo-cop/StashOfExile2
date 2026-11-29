import 'package:poe_core/src/features/settings/domain/entities/app_settings.dart';
import 'package:poe_core/src/features/settings/domain/settings_repository.dart';
import 'package:poe_core/src/features/settings/domain/settings_storage_exception.dart';

/// Saves the user's settings.
class SaveSettings {
  /// Creates the use case.
  const new(this._repository);

  final SettingsRepository _repository;

  /// Saves [settings], moved inside their allowed ranges first, and returns
  /// what was saved.
  ///
  /// Throws a [SettingsStorageException] when the storage fails.
  Future<AppSettings> call(AppSettings settings) async {
    final saved = settings.clamped();
    await _repository.save(saved);
    return saved;
  }
}
