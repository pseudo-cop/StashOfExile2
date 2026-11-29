import 'package:flutter/foundation.dart';
import 'package:poe_core/poe_core.dart';

/// Where the update check and install stand.
@immutable
sealed class UpdateState {
  const new();
}

/// No check has run yet.
final class UpdateIdle extends UpdateState {
  /// Creates the state.
  const new();

  @override
  bool operator ==(Object other) => other is UpdateIdle;

  @override
  int get hashCode => (UpdateIdle).hashCode;
}

/// Asking GitHub for the latest release.
final class UpdateChecking extends UpdateState {
  /// Creates the state.
  const new();

  @override
  bool operator ==(Object other) => other is UpdateChecking;

  @override
  int get hashCode => (UpdateChecking).hashCode;
}

/// The running version is the latest.
final class UpdateUpToDate extends UpdateState {
  /// Creates the state.
  const new();

  @override
  bool operator ==(Object other) => other is UpdateUpToDate;

  @override
  int get hashCode => (UpdateUpToDate).hashCode;
}

/// A newer version is published.
final class UpdateAvailable extends UpdateState {
  /// Creates the state for [release].
  const new(this.release);

  /// The newer release.
  final AppRelease release;

  @override
  bool operator ==(Object other) =>
      other is UpdateAvailable && other.release == release;

  @override
  int get hashCode => Object.hash(UpdateAvailable, release);
}

/// The installer is downloading.
final class UpdateDownloading extends UpdateState {
  /// Creates the state; [progress] runs from 0 to 1, or is null when the
  /// size is not known yet.
  const new(this.release, {this.progress});

  /// The release being downloaded.
  final AppRelease release;

  /// How much has arrived, from 0 to 1.
  final double? progress;

  @override
  bool operator ==(Object other) =>
      other is UpdateDownloading &&
      other.release == release &&
      other.progress == progress;

  @override
  int get hashCode => Object.hash(UpdateDownloading, release, progress);
}

/// The verified installer has started; the app is closing.
final class UpdateInstalling extends UpdateState {
  /// Creates the state.
  const new(this.release);

  /// The release being installed.
  final AppRelease release;

  @override
  bool operator ==(Object other) =>
      other is UpdateInstalling && other.release == release;

  @override
  int get hashCode => Object.hash(UpdateInstalling, release);
}

/// The check or the install failed.
final class UpdateFailed extends UpdateState {
  /// Creates the state with a [message] for the user. [release] is set
  /// when an install failed, so it can be tried again.
  const new(this.message, {this.release});

  /// What went wrong, for the user.
  final String message;

  /// The release whose install failed; null when the check failed.
  final AppRelease? release;

  @override
  bool operator ==(Object other) =>
      other is UpdateFailed &&
      other.message == message &&
      other.release == release;

  @override
  int get hashCode => Object.hash(UpdateFailed, message, release);
}
