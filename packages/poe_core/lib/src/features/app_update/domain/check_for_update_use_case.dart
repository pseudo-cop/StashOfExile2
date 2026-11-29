import 'package:poe_core/src/features/app_update/domain/entities/app_release.dart';
import 'package:poe_core/src/features/app_update/domain/update_exception.dart';
import 'package:poe_core/src/features/app_update/domain/update_repository.dart';

/// Looks for a release newer than the running version.
class CheckForUpdate {
  /// Creates the use case for the running [currentVersion], such as `0.1.0`.
  const new(this._repository, {required this.currentVersion});

  /// The running app's version.
  final String currentVersion;

  final UpdateRepository _repository;

  /// The latest release when it is newer than [currentVersion]; null when
  /// the app is up to date or no release is published.
  ///
  /// Throws an [UpdateCheckException] when the releases cannot be read, or
  /// [currentVersion] is not a version.
  Future<AppRelease?> call() async {
    final current = AppVersion.tryParse(currentVersion);
    if (current == null) {
      throw UpdateCheckException('Not a version: "$currentVersion"');
    }
    final latest = await _repository.latestRelease();
    if (latest == null || !latest.version.isNewerThan(current)) return null;
    return latest;
  }
}
