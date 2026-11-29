import 'dart:io';

import 'package:logging/logging.dart';

/// Runs a downloaded update. A platform service, so the update cubit can be
/// tested without starting an installer.
abstract interface class UpdateInstaller {
  /// Whether this copy of the app was installed with the setup, so the
  /// setup of a newer version can replace it. The portable zip and
  /// development builds cannot be updated this way.
  bool get canInstall;

  /// Where updates are downloaded to.
  String get downloadDirectory;

  /// Starts the installer at [installerPath], detached from this process,
  /// so it keeps running after the app quits. Returns whether it started.
  Future<bool> launch(String installerPath);
}

/// [UpdateInstaller] for the Inno Setup installer the releases ship.
class InnoUpdateInstaller implements UpdateInstaller {
  /// Creates the installer service.
  const new();

  static final _log = Logger('update');

  /// Inno Setup's uninstaller, which the setup puts next to the app.
  static const _uninstaller = 'unins000.exe';

  /// Setup options: only a progress window, no questions, close the running
  /// app if it is still open; the setup starts the new version when done.
  static const arguments = [
    '/SILENT',
    '/SUPPRESSMSGBOXES',
    '/NORESTART',
    '/CLOSEAPPLICATIONS',
    '/SP-',
  ];

  static String get _appDirectory =>
      File(Platform.resolvedExecutable).parent.path;

  @override
  bool get canInstall =>
      File('$_appDirectory${Platform.pathSeparator}$_uninstaller').existsSync();

  @override
  String get downloadDirectory =>
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'StashOfExile2Dart-update';

  @override
  Future<bool> launch(String installerPath) async {
    try {
      await Process.start(
        installerPath,
        arguments,
        mode: ProcessStartMode.detached,
      );
      _log.info('Started the installer: $installerPath');
      return true;
    } on ProcessException catch (error) {
      _log.warning('Could not start the installer', error);
      return false;
    }
  }
}
