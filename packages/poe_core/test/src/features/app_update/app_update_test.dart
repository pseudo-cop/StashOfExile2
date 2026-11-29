import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:poe_core/poe_core.dart';
import 'package:poe_core/src/features/app_update/data/dtos/github_release_dto.dart';
import 'package:test/test.dart';

const _repository = 'pseudo-cop/StashOfExile2';

String _fixture() =>
    File('test/fixtures/app_update/latest_release.json').readAsStringSync();

/// A fake GitHub: answers each request with what [respond] gives for its
/// URL, and records the requests.
class _FakeGitHub implements HttpClientAdapter {
  new(this.respond);

  final (int, List<int>) Function(Uri url) respond;
  final requests = <Uri>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options.uri);
    final (status, body) = respond(options.uri);
    return ResponseBody.fromBytes(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

AppRelease _release({ReleaseAsset? installer}) => AppRelease(
  version: AppVersion.tryParse('0.2.0')!,
  pageUrl: Uri.parse('https://github.com/$_repository/releases/tag/v0.2.0'),
  installer: installer,
);

/// A fake [UpdateRepository] with a fixed latest release.
class _FixedRepository implements UpdateRepository {
  new(this.latest);

  final AppRelease? latest;
  final downloads = <ReleaseAsset>[];

  @override
  Future<AppRelease?> latestRelease() async => latest;

  @override
  Future<String> download(
    ReleaseAsset asset, {
    required String directory,
    DownloadProgress? onProgress,
  }) async {
    downloads.add(asset);
    return '$directory/${asset.name}';
  }
}

void main() {
  group(AppVersion, () {
    AppVersion v(String text) => AppVersion.tryParse(text)!;

    test('reads versions with or without v, ignoring a build number', () {
      expect(v('v0.2.0'), const AppVersion(major: 0, minor: 2, patch: 0));
      expect(v('1.10.3+7'), const AppVersion(major: 1, minor: 10, patch: 3));
      expect(v('0.2.0-beta.1').preRelease, 'beta.1');
      expect(v('0.2.0').toString(), '0.2.0');
    });

    test('rejects other text', () {
      for (final text in ['', 'latest', '1.2', 'v1.2.x', '1.2.3.4']) {
        expect(AppVersion.tryParse(text), isNull, reason: text);
      }
    });

    test('compares number by number, pre-releases first', () {
      expect(v('0.10.0').isNewerThan(v('0.9.9')), isTrue);
      expect(v('1.0.0').isNewerThan(v('0.99.99')), isTrue);
      expect(v('0.2.0').isNewerThan(v('0.2.0')), isFalse);
      expect(v('0.2.0').isNewerThan(v('0.2.0-beta.1')), isTrue);
      expect(v('0.2.0-beta.2').isNewerThan(v('0.2.0-beta.1')), isTrue);
      expect(v('0.1.9').isNewerThan(v('0.2.0')), isFalse);
    });
  });

  group('releaseFromDto', () {
    test('maps the live response: version, page and verified installer', () {
      final release = releaseFromDto(
        GitHubReleaseDto.fromJson(
          jsonDecode(_fixture()) as Map<String, dynamic>,
        ),
      )!;

      expect(release.version.toString(), '0.1.0');
      expect(
        release.pageUrl.toString(),
        'https://github.com/$_repository/releases/tag/v0.1.0',
      );
      final installer = release.installer!;
      expect(installer.name, 'StashOfExile2-0.1.0-setup.exe');
      expect(installer.size, 11898222);
      expect(
        installer.sha256,
        'ffc15ac56741fdd3a8d350afb4315abe493817245e55409659a7e0a49dcd95be',
      );
      expect(
        installer.url.toString(),
        'https://github.com/$_repository/releases/download/v0.1.0/'
        'StashOfExile2-0.1.0-setup.exe',
      );
    });

    test('no installer when only the zip is attached', () {
      final release = releaseFromDto(
        const GitHubReleaseDto(
          tagName: 'v0.2.0',
          htmlUrl: 'https://example.invalid',
          assets: [
            GitHubAssetDto(
              name: 'StashOfExile2-0.2.0-windows-x64.zip',
              size: 1,
              browserDownloadUrl: 'https://example.invalid/x.zip',
            ),
          ],
        ),
      );

      expect(release?.installer, isNull);
    });

    test('a tag that is not a version gives no release', () {
      expect(
        releaseFromDto(
          const GitHubReleaseDto(tagName: 'nightly', htmlUrl: 'https://x'),
        ),
        isNull,
      );
    });
  });

  group(UpdateRepositoryImpl, () {
    late Directory temp;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('poe_core_update_test');
    });

    tearDown(() => temp.delete(recursive: true));

    (UpdateRepositoryImpl, _FakeGitHub) repositoryOn(
      (int, List<int>) Function(Uri url) respond,
    ) {
      final github = _FakeGitHub(respond);
      final dio = createGitHubDio(userAgent: 'test')
        ..httpClientAdapter = github;
      return (
        UpdateRepositoryImpl(
          GitHubReleaseRemoteDataSource(dio, repository: _repository),
        ),
        github,
      );
    }

    test('latestRelease reads the latest release', () async {
      final (repository, github) = repositoryOn(
        (_) => (200, utf8.encode(_fixture())),
      );

      final release = await repository.latestRelease();

      expect(release?.version.toString(), '0.1.0');
      expect(
        github.requests.single.path,
        '/repos/$_repository/releases/latest',
      );
    });

    test('latestRelease is null when nothing is published (404)', () async {
      final (repository, _) = repositoryOn((_) => (404, utf8.encode('{}')));

      expect(await repository.latestRelease(), isNull);
    });

    test('latestRelease skips drafts and pre-releases', () async {
      for (final flag in ['draft', 'prerelease']) {
        final json = jsonDecode(_fixture()) as Map<String, dynamic>
          ..[flag] = true;
        final (repository, _) = repositoryOn(
          (_) => (200, utf8.encode(jsonEncode(json))),
        );

        expect(await repository.latestRelease(), isNull, reason: flag);
      }
    });

    test('latestRelease failures are UpdateCheckExceptions', () async {
      final (repository, _) = repositoryOn((_) => (403, utf8.encode('{}')));

      await expectLater(
        repository.latestRelease(),
        throwsA(isA<UpdateCheckException>()),
      );
    });

    group('download', () {
      final bytes = utf8.encode('an installer');
      final digest = sha256.convert(bytes).toString();

      ReleaseAsset asset({String? sha, int? size, String? url}) => ReleaseAsset(
        name: 'StashOfExile2-0.2.0-setup.exe',
        url: Uri.parse(
          url ??
              'https://github.com/$_repository/releases/download/v0.2.0/'
                  'StashOfExile2-0.2.0-setup.exe',
        ),
        size: size ?? bytes.length,
        sha256: sha ?? digest,
      );

      test('downloads and verifies the file', () async {
        final (repository, _) = repositoryOn((_) => (200, bytes));
        final progress = <int>[];

        final path = await repository.download(
          asset(),
          directory: temp.path,
          onProgress: (received, _) => progress.add(received),
        );

        expect(File(path).readAsBytesSync(), bytes);
        expect(path, endsWith('StashOfExile2-0.2.0-setup.exe'));
        expect(progress, isNotEmpty);
        expect(File('$path.part').existsSync(), isFalse);
      });

      test('a checksum mismatch deletes the file', () async {
        final (repository, _) = repositoryOn((_) => (200, bytes));

        await expectLater(
          repository.download(asset(sha: '0' * 64), directory: temp.path),
          throwsA(
            isA<UpdateDownloadException>().having(
              (e) => e.reason,
              'reason',
              UpdateDownloadFailure.checksumMismatch,
            ),
          ),
        );
        expect(temp.listSync(), isEmpty);
      });

      test('a size mismatch is a checksum mismatch too', () async {
        final (repository, _) = repositoryOn((_) => (200, bytes));

        await expectLater(
          repository.download(asset(size: 99), directory: temp.path),
          throwsA(
            isA<UpdateDownloadException>().having(
              (e) => e.reason,
              'reason',
              UpdateDownloadFailure.checksumMismatch,
            ),
          ),
        );
      });

      test(
        'refuses links outside this repository, without a request',
        () async {
          final (repository, github) = repositoryOn((_) => (200, bytes));

          for (final url in [
            'https://github.com/someone/else/releases/download/v1/x.exe',
            'http://github.com/$_repository/releases/download/v1/x.exe',
            'https://example.com/$_repository/releases/download/v1/x.exe',
          ]) {
            await expectLater(
              repository.download(asset(url: url), directory: temp.path),
              throwsA(
                isA<UpdateDownloadException>().having(
                  (e) => e.reason,
                  'reason',
                  UpdateDownloadFailure.untrustedSource,
                ),
              ),
              reason: url,
            );
          }
          expect(github.requests, isEmpty);
        },
      );

      test('a failed request is a network failure', () async {
        final (repository, _) = repositoryOn((_) => (500, const []));

        await expectLater(
          repository.download(asset(), directory: temp.path),
          throwsA(
            isA<UpdateDownloadException>().having(
              (e) => e.reason,
              'reason',
              UpdateDownloadFailure.network,
            ),
          ),
        );
      });
    });
  });

  group(CheckForUpdate, () {
    test('a newer release is returned', () async {
      final check = CheckForUpdate(
        _FixedRepository(_release()),
        currentVersion: '0.1.0',
      );

      expect((await check())?.version.toString(), '0.2.0');
    });

    test('the same or an older release is not', () async {
      for (final current in ['0.2.0', '0.3.0']) {
        final check = CheckForUpdate(
          _FixedRepository(_release()),
          currentVersion: current,
        );
        expect(await check(), isNull, reason: current);
      }
    });

    test('no release published: nothing to update', () async {
      final check = CheckForUpdate(
        _FixedRepository(null),
        currentVersion: '0.1.0',
      );

      expect(await check(), isNull);
    });

    test('an invalid running version is an UpdateCheckException', () async {
      final check = CheckForUpdate(
        _FixedRepository(_release()),
        currentVersion: 'dev',
      );

      await expectLater(check(), throwsA(isA<UpdateCheckException>()));
    });
  });

  group(DownloadUpdate, () {
    final installer = ReleaseAsset(
      name: 'StashOfExile2-0.2.0-setup.exe',
      url: Uri.parse('https://example.invalid/setup.exe'),
      size: 1,
      sha256: 'abc',
    );

    test('downloads the installer', () async {
      final repository = _FixedRepository(null);

      final path = await DownloadUpdate(repository)(
        _release(installer: installer),
        directory: 'dir',
      );

      expect(path, 'dir/StashOfExile2-0.2.0-setup.exe');
      expect(repository.downloads.single, installer);
    });

    test('a release without an installer or checksum is refused', () {
      for (final release in [
        _release(),
        _release(installer: installer.copyWith(sha256: null)),
      ]) {
        expect(
          () => DownloadUpdate(_FixedRepository(null))(release, directory: 'd'),
          throwsA(
            isA<UpdateDownloadException>().having(
              (e) => e.reason,
              'reason',
              UpdateDownloadFailure.notInstallable,
            ),
          ),
        );
      }
    });
  });
}
