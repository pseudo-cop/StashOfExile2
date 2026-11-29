import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/core/platform/link_opener.dart';
import 'package:stashofexile2/features/app_update/platform/update_installer.dart';
import 'package:stashofexile2/features/app_update/presentation/update_state.dart';

/// Looks for a newer version on GitHub and, when the user asks, downloads
/// it, checks it against the release's SHA-256, starts the installer and
/// closes the app. Nothing is downloaded or installed without a click.
class UpdateCubit extends Cubit<UpdateState> {
  /// Creates the cubit. `quitApp` closes the app once the installer has
  /// started, so the installer can replace its files.
  new({
    required this._checkForUpdate,
    required this._downloadUpdate,
    required this._installer,
    required this._links,
    required this._quitApp,
  }) : super(const UpdateIdle());

  final CheckForUpdate _checkForUpdate;
  final DownloadUpdate _downloadUpdate;
  final UpdateInstaller _installer;
  final LinkOpener _links;
  final Future<void> Function() _quitApp;

  static final _log = Logger('update');

  /// Whether this copy can update itself (installed with the setup).
  /// Otherwise "install" opens the release page.
  bool get canInstall => _installer.canInstall;

  bool get _isBusy =>
      state is UpdateChecking ||
      state is UpdateDownloading ||
      state is UpdateInstalling;

  /// Asks GitHub for the latest release. Ignored while busy.
  Future<void> check() async {
    if (_isBusy) return;
    emit(const UpdateChecking());
    try {
      final release = await _checkForUpdate();
      if (release == null) {
        _log.info('Up to date');
        emit(const UpdateUpToDate());
      } else {
        _log.info('Version ${release.version} is available');
        emit(UpdateAvailable(release));
      }
    } on UpdateCheckException catch (error) {
      _log.info('Update check failed: $error');
      emit(
        const UpdateFailed(
          'Could not check for updates. Check the internet connection and '
          'try again later.',
        ),
      );
    }
  }

  /// Installs the available release: downloads and verifies the installer,
  /// starts it and closes the app. A copy that cannot update itself (the
  /// portable zip) opens the release page instead.
  Future<void> install() async {
    final release = switch (state) {
      UpdateAvailable(:final release) => release,
      UpdateFailed(:final release?) => release,
      _ => null,
    };
    if (release == null) return;

    if (!_installer.canInstall) {
      _log.info('Not installed with the setup: opening the release page');
      _links.open(release.pageUrl);
      return;
    }

    emit(UpdateDownloading(release));
    final String path;
    try {
      path = await _downloadUpdate(
        release,
        directory: _installer.downloadDirectory,
        onProgress: (received, total) => _progress(release, received, total),
      );
    } on UpdateDownloadException catch (error) {
      _log.warning('Update download failed', error);
      emit(UpdateFailed(_messageFor(error.reason), release: release));
      return;
    }

    emit(UpdateInstalling(release));
    if (!await _installer.launch(path)) {
      emit(
        UpdateFailed(
          'The installer could not be started. Download it from the '
          'release page instead.',
          release: release,
        ),
      );
      return;
    }
    await _quitApp();
  }

  /// Opens the release page of [release], for its notes.
  void openReleasePage(AppRelease release) => _links.open(release.pageUrl);

  /// Emits progress in whole percents, so a fast download does not flood
  /// the UI.
  void _progress(AppRelease release, int received, int total) {
    if (total <= 0) return;
    final percent = (received * 100 ~/ total) / 100;
    final current = state;
    if (current is UpdateDownloading && current.progress == percent) return;
    if (current is! UpdateDownloading) return;
    emit(UpdateDownloading(release, progress: percent));
  }

  static String _messageFor(UpdateDownloadFailure reason) => switch (reason) {
    .notInstallable =>
      'This release has no installer that can be checked. Download it from '
          'the release page instead.',
    .untrustedSource =>
      'The download link is not one of this app’s releases, so it was not '
          'downloaded.',
    .network =>
      'The download failed. Check the internet connection and try '
          'again.',
    .checksumMismatch =>
      'The downloaded installer did not match the release, so it was '
          'deleted and not run. Try again.',
    .storage =>
      'The installer could not be saved. Check the free disk space '
          'and try again.',
  };
}
