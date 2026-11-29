import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/app_update/presentation/update_cubit.dart';
import 'package:stashofexile2/features/app_update/presentation/update_state.dart';

import '../../../helpers/fakes.dart';

void main() {
  group(UpdateCubit, () {
    late UpdateFakes fakes;

    setUp(() => fakes = UpdateFakes());

    test('starts idle', () {
      final cubit = fakes.cubit();
      addTearDown(cubit.close);

      expect(cubit.state, const UpdateIdle());
    });

    group('check', () {
      blocTest<UpdateCubit, UpdateState>(
        'a newer release is available',
        build: () => fakes.cubit(),
        act: (cubit) => cubit.check(),
        expect: () => [const UpdateChecking(), UpdateAvailable(sampleRelease)],
      );

      blocTest<UpdateCubit, UpdateState>(
        'the running version is the latest',
        build: () => fakes.cubit(current: '9.0.0'),
        act: (cubit) => cubit.check(),
        expect: () => [const UpdateChecking(), const UpdateUpToDate()],
      );

      blocTest<UpdateCubit, UpdateState>(
        'nothing published yet: up to date',
        setUp: () => fakes.repository.latest = null,
        build: () => fakes.cubit(),
        act: (cubit) => cubit.check(),
        expect: () => [const UpdateChecking(), const UpdateUpToDate()],
      );

      blocTest<UpdateCubit, UpdateState>(
        'GitHub unreachable: a message, no release',
        setUp: () =>
            fakes.repository.checkError = const UpdateCheckException('offline'),
        build: () => fakes.cubit(),
        act: (cubit) => cubit.check(),
        expect: () => [
          const UpdateChecking(),
          isA<UpdateFailed>()
              .having((s) => s.message, 'message', contains('Could not check'))
              .having((s) => s.release, 'release', isNull),
        ],
      );

      blocTest<UpdateCubit, UpdateState>(
        'a second check while one runs is ignored',
        build: () => fakes.cubit(),
        act: (cubit) => Future.wait([cubit.check(), cubit.check()]),
        expect: () => [const UpdateChecking(), UpdateAvailable(sampleRelease)],
      );
    });

    group('install', () {
      blocTest<UpdateCubit, UpdateState>(
        'downloads, verifies, starts the installer, then quits',
        build: () => fakes.cubit(),
        act: (cubit) async {
          await cubit.check();
          await cubit.install();
        },
        skip: 2,
        expect: () => [
          UpdateDownloading(sampleRelease),
          UpdateDownloading(sampleRelease, progress: 0.5),
          UpdateDownloading(sampleRelease, progress: 1),
          UpdateInstalling(sampleRelease),
        ],
        verify: (_) {
          expect(fakes.installer.launched, [
            'downloads/StashOfExile2-9.0.0-setup.exe',
          ]);
          expect(fakes.quits, 1);
        },
      );

      blocTest<UpdateCubit, UpdateState>(
        'a portable copy opens the release page instead',
        setUp: () => fakes.installer.canInstall = false,
        build: () => fakes.cubit(),
        act: (cubit) async {
          await cubit.check();
          await cubit.install();
        },
        skip: 2,
        expect: () => <UpdateState>[],
        verify: (_) {
          expect(fakes.links.opened, [sampleRelease.pageUrl]);
          expect(fakes.repository.downloads, 0);
          expect(fakes.quits, 0);
        },
      );

      blocTest<UpdateCubit, UpdateState>(
        'a mismatching download is not run; it can be tried again',
        setUp: () => fakes.repository.downloadError =
            const UpdateDownloadException(.checksumMismatch, 'bad'),
        build: () => fakes.cubit(),
        act: (cubit) async {
          await cubit.check();
          await cubit.install();
          fakes.repository.downloadError = null;
          await cubit.install();
        },
        skip: 2,
        expect: () => [
          UpdateDownloading(sampleRelease),
          isA<UpdateFailed>()
              .having((s) => s.message, 'message', contains('did not match'))
              .having((s) => s.release, 'release', sampleRelease),
          UpdateDownloading(sampleRelease),
          UpdateDownloading(sampleRelease, progress: 0.5),
          UpdateDownloading(sampleRelease, progress: 1),
          UpdateInstalling(sampleRelease),
        ],
        verify: (_) {
          expect(fakes.installer.launched, hasLength(1));
          expect(fakes.quits, 1);
        },
      );

      blocTest<UpdateCubit, UpdateState>(
        'an installer that does not start keeps the app running',
        setUp: () => fakes.installer.launches = false,
        build: () => fakes.cubit(),
        act: (cubit) async {
          await cubit.check();
          await cubit.install();
        },
        verify: (cubit) {
          expect(cubit.state, isA<UpdateFailed>());
          expect(fakes.quits, 0);
        },
      );

      blocTest<UpdateCubit, UpdateState>(
        'does nothing without an available release',
        build: () => fakes.cubit(current: '9.0.0'),
        act: (cubit) async {
          await cubit.install();
          await cubit.check();
          await cubit.install();
        },
        verify: (_) {
          expect(fakes.repository.downloads, 0);
          expect(fakes.installer.launched, isEmpty);
        },
      );
    });

    test('openReleasePage opens the release page', () {
      final cubit = fakes.cubit();
      addTearDown(cubit.close);

      cubit.openReleasePage(sampleRelease);

      expect(fakes.links.opened, [sampleRelease.pageUrl]);
    });
  });
}
