import 'package:poe_core/src/features/app_update/domain/entities/app_release.dart';
import 'package:poe_core/src/features/app_update/domain/update_exception.dart';

/// Reports a download's progress: bytes received so far, of [total].
typedef DownloadProgress = void Function(int received, int total);

/// Where the app's releases are published.
abstract interface class UpdateRepository {
  /// The latest published release, or null when there is none yet.
  ///
  /// Throws an [UpdateCheckException] when the releases cannot be read.
  Future<AppRelease?> latestRelease();

  /// Downloads [asset] into [directory] and checks it against the size and
  /// SHA-256 the release lists. Returns the downloaded file's path.
  ///
  /// Throws an [UpdateDownloadException] when the download fails or the
  /// file does not match.
  Future<String> download(
    ReleaseAsset asset, {
    required String directory,
    DownloadProgress? onProgress,
  });
}
