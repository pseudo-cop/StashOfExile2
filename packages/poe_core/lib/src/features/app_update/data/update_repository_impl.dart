import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:logging/logging.dart';
import 'package:poe_core/src/features/app_update/data/dtos/github_release_dto.dart';
import 'package:poe_core/src/features/app_update/data/github_release_remote_data_source.dart';
import 'package:poe_core/src/features/app_update/domain/entities/app_release.dart';
import 'package:poe_core/src/features/app_update/domain/update_exception.dart';
import 'package:poe_core/src/features/app_update/domain/update_repository.dart';

/// [UpdateRepository] on the app's GitHub releases.
class UpdateRepositoryImpl implements UpdateRepository {
  /// Creates the repository.
  const new(this._remote);

  final GitHubReleaseRemoteDataSource _remote;

  static final _log = Logger('update');

  @override
  Future<AppRelease?> latestRelease() async {
    final dto = await _remote.latestRelease();
    if (dto == null || dto.draft || dto.prerelease) return null;
    final release = releaseFromDto(dto);
    if (release == null) {
      _log.warning('Latest release tag "${dto.tagName}" is not a version');
    }
    return release;
  }

  /// Download links must point at this repository's own release files.
  String get _trustedPrefix =>
      'https://github.com/${_remote.repository}/releases/download/';

  @override
  Future<String> download(
    ReleaseAsset asset, {
    required String directory,
    DownloadProgress? onProgress,
  }) async {
    if (asset.url.scheme != 'https' ||
        !asset.url.toString().startsWith(_trustedPrefix) ||
        asset.name.contains(RegExp(r'[\\/]'))) {
      throw UpdateDownloadException(
        .untrustedSource,
        'Not a release file of ${_remote.repository}: ${asset.url}',
      );
    }
    final expected = asset.sha256;
    if (expected == null) {
      throw UpdateDownloadException(
        .notInstallable,
        '${asset.name} has no SHA-256',
      );
    }

    final target = File('$directory${Platform.pathSeparator}${asset.name}');
    final partial = File('${target.path}.part');
    try {
      await Directory(directory).create(recursive: true);
    } on FileSystemException catch (error) {
      throw UpdateDownloadException(.storage, error.toString());
    }
    await _remote.download(asset.url, partial.path, onProgress: onProgress);

    try {
      final size = await partial.length();
      final actual = (await sha256.bind(partial.openRead()).first).toString();
      if (size != asset.size || actual != expected) {
        await partial.delete();
        throw UpdateDownloadException(
          .checksumMismatch,
          '${asset.name}: got $size bytes, SHA-256 $actual; '
          'expected ${asset.size} bytes, SHA-256 $expected',
        );
      }
      if (target.existsSync()) target.deleteSync();
      await partial.rename(target.path);
    } on FileSystemException catch (error) {
      throw UpdateDownloadException(.storage, error.toString());
    }
    _log.info('Downloaded and verified ${asset.name}');
    return target.path;
  }
}

/// The release in [dto], or null when its tag is not a version. The
/// installer is the `*-setup.exe` file that has finished uploading.
AppRelease? releaseFromDto(GitHubReleaseDto dto) {
  final version = AppVersion.tryParse(dto.tagName);
  if (version == null) return null;
  final installer = dto.assets
      .where(
        (a) =>
            a.name.toLowerCase().endsWith('-setup.exe') &&
            (a.state == null || a.state == 'uploaded'),
      )
      .firstOrNull;
  return AppRelease(
    version: version,
    pageUrl: Uri.parse(dto.htmlUrl),
    notes: dto.body,
    installer: installer == null
        ? null
        : ReleaseAsset(
            name: installer.name,
            url: Uri.parse(installer.browserDownloadUrl),
            size: installer.size,
            sha256: _sha256Of(installer.digest),
          ),
  );
}

/// `sha256:ABC…` as `abc…`; null for other or missing digests.
String? _sha256Of(String? digest) {
  if (digest == null || !digest.startsWith('sha256:')) return null;
  final hex = digest.substring('sha256:'.length).toLowerCase();
  return RegExp(r'^[0-9a-f]{64}$').hasMatch(hex) ? hex : null;
}
