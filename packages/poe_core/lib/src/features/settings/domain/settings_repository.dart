import 'package:poe_core/src/features/settings/domain/entities/app_settings.dart';
import 'package:poe_core/src/features/settings/domain/settings_storage_exception.dart';

/// Stores the user's [AppSettings].
abstract interface class SettingsRepository {
  /// Returns the saved settings, or the defaults when none are saved or the
  /// saved ones cannot be read.
  ///
  /// Throws a [SettingsStorageException] when the storage fails.
  Future<AppSettings> load();

  /// Saves [settings], replacing the saved ones.
  ///
  /// Throws a [SettingsStorageException] when the storage fails.
  Future<void> save(AppSettings settings);
}
