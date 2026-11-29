import 'package:poe_core/src/core/errors/poe_exception.dart';

/// Thrown when the latest release cannot be read, for example offline or
/// when GitHub's request limit is reached.
final class UpdateCheckException extends PoeException {
  /// Creates the exception with a developer-facing [message].
  const new(super.message);

  @override
  String toString() => 'UpdateCheckException: $message';
}

/// Why an update could not be downloaded.
enum UpdateDownloadFailure {
  /// The release has no installer, or does not list its checksum.
  notInstallable,

  /// The download link is not one of this app's releases.
  untrustedSource,

  /// The connection failed.
  network,

  /// The file's size or SHA-256 differs from what the release lists.
  checksumMismatch,

  /// The file could not be written.
  storage,
}

/// Thrown when an update cannot be downloaded or does not match its release.
final class UpdateDownloadException extends PoeException {
  /// Creates the exception for [reason], with a developer-facing [message].
  const new(this.reason, super.message);

  /// Why the download failed.
  final UpdateDownloadFailure reason;

  @override
  String toString() => 'UpdateDownloadException(${reason.name}): $message';
}
