import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/core/config/app_info.dart';
import 'package:stashofexile2/core/theme/app_theme.dart';
import 'package:stashofexile2/features/app_update/presentation/update_cubit.dart';
import 'package:stashofexile2/features/app_update/presentation/update_status_view.dart';

import '../../../helpers/fakes.dart';

void main() {
  group(UpdateStatusView, () {
    late UpdateFakes fakes;
    late UpdateCubit cubit;

    setUp(() {
      fakes = UpdateFakes();
      cubit = fakes.cubit();
    });

    tearDown(() => cubit.close());

    Future<void> pumpView(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BlocProvider.value(
          value: cubit,
          child: const Scaffold(
            body: SizedBox(width: 380, child: UpdateStatusView()),
          ),
        ),
      ),
    );

    testWidgets('shows the version and checks on request', (tester) async {
      fakes.repository.latest = null;
      await pumpView(tester);
      expect(find.text('Version $appVersion'), findsOneWidget);

      await tester.tap(find.byKey(const Key('check-updates')));
      await tester.pump();

      expect(find.text('Version $appVersion is the latest.'), findsOneWidget);
    });

    testWidgets('an available update installs on Install', (tester) async {
      await cubit.check();
      await pumpView(tester);

      expect(find.text('Version 9.0.0 is available'), findsOneWidget);
      expect(find.text('Install'), findsOneWidget);
      await tester.tap(find.byKey(const Key('install-update')));
      await tester.pump();

      expect(fakes.installer.launched, hasLength(1));
      expect(fakes.quits, 1);
      expect(find.textContaining('Installing 9.0.0'), findsOneWidget);
    });

    testWidgets('a portable copy offers the download page', (tester) async {
      fakes.installer.canInstall = false;
      await cubit.check();
      await pumpView(tester);

      await tester.tap(find.text('Download page'));
      await tester.pump();

      expect(fakes.links.opened, [sampleRelease.pageUrl]);
    });

    testWidgets('What’s new opens the release page', (tester) async {
      await cubit.check();
      await pumpView(tester);

      await tester.tap(find.byKey(const Key('release-notes')));

      expect(fakes.links.opened, [sampleRelease.pageUrl]);
    });

    testWidgets('a failure can be tried again', (tester) async {
      fakes.repository.checkError = const UpdateCheckException('offline');
      await cubit.check();
      await pumpView(tester);
      expect(find.textContaining('Could not check'), findsOneWidget);

      fakes.repository.checkError = null;
      await tester.tap(find.byKey(const Key('retry-update')));
      await tester.pump();

      expect(find.text('Version 9.0.0 is available'), findsOneWidget);
    });
  });
}
