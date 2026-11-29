import 'package:poe_core/src/features/app_update/domain/entities/app_release.dart';
import 'package:poe_core/src/features/app_update/domain/update_exception.dart';
import 'package:poe_core/src/features/app_update/domain/update_repository.dart';

/// Downloads a release's installer and checks it before it may be run.
class DownloadUpdate {
  /// Creates the use case.
  const new(this._repository);

  final UpdateRepository _repository;

  /// Downloads [release]'s installer into [directory]; returns its path.
  ///
  /// Throws an [UpdateDownloadException]: `notInstallable` when the release
  /// has no installer or lists no SHA-256 for it (an installer that cannot
  /// be checked is never downloaded), and the repository's failures.
  Future<String> call(
    AppRelease release, {
    required String directory,
    DownloadProgress? onProgress,
  }) {
    final installer = release.installer;
    if (installer == null) {
      throw UpdateDownloadException(
        .notInstallable,
        'Release ${release.version} has no installer',
      );
    }
    if (installer.sha256 == null) {
      throw UpdateDownloadException(
        .notInstallable,
        'Release ${release.version} lists no SHA-256 for ${installer.name}',
      );
    }
    return _repository.download(
      installer,
      directory: directory,
      onProgress: onProgress,
    );
  }
}
