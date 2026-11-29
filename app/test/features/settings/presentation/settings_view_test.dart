import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/core/config/app_info.dart';
import 'package:stashofexile2/core/theme/app_theme.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_page.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';
import 'package:stashofexile2/features/settings/presentation/settings_cubit.dart';
import 'package:stashofexile2/features/settings/presentation/settings_view.dart';

import '../../../helpers/fakes.dart';

void main() {
  group(SettingsView, () {
    late OverlayFakes overlayFakes;
    late SettingsFakes settingsFakes;
    late OverlayCubit overlay;
    late SettingsCubit settings;

    setUp(() {
      overlayFakes = OverlayFakes();
      settingsFakes = SettingsFakes();
      settingsFakes.statData.leagues = const [
        TradeLeague(id: testLeague, text: testLeague),
        TradeLeague(id: 'Standard', text: 'Standard'),
      ];
      overlay = overlayFakes.cubit();
      settings = settingsFakes.cubit();
    });

    tearDown(() async {
      await overlay.close();
      await settings.close();
    });

    Future<void> openSettings(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(600, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await settings.loadLeagues();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: overlay),
              BlocProvider.value(value: settings),
            ],
            child: const Scaffold(
              body: OverlayPage(
                settingsBody: SettingsView(),
                settingsFooter: SettingsFooter(),
              ),
            ),
          ),
        ),
      );
      overlay.openSettings();
      await tester.pumpAndSettle();
    }

    Future<void> choose(
      WidgetTester tester,
      Key dropdown,
      String option,
    ) async {
      await tester.tap(find.byKey(dropdown));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option).last);
      await tester.pumpAndSettle();
    }

    testWidgets('shows the current settings and the version', (tester) async {
      await openSettings(tester);

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text(testLeague), findsOneWidget);
      expect(find.text('Instant buyout'), findsOneWidget);
      expect(find.text('90%'), findsOneWidget);
      expect(find.text('10 s'), findsOneWidget);
      expect(find.textContaining('v$appVersion'), findsOneWidget);
    });

    testWidgets('picking a league and listings saves them', (tester) async {
      await openSettings(tester);

      await choose(tester, const Key('league'), 'Standard');
      await choose(tester, const Key('listing-status'), 'Online sellers');

      expect(
        settingsFakes.repository.saved,
        const AppSettings(
          league: 'Standard',
          listingStatus: ListingStatus.online,
        ),
      );
      expect(find.text('Standard'), findsOneWidget);
      expect(find.text('Online sellers'), findsOneWidget);
    });

    testWidgets('dragging the roll slider saves when let go', (tester) async {
      await openSettings(tester);

      final slider = find.descendant(
        of: find.byKey(const Key('roll-fraction')),
        matching: find.byType(Slider),
      );
      await tester.drag(slider, const Offset(-1000, 0));
      await tester.pumpAndSettle();

      expect(find.text('50%'), findsOneWidget);
      expect(settingsFakes.repository.saves, 1);
      expect(
        settingsFakes.repository.saved?.rollFraction,
        AppSettings.minRollFraction,
      );
    });

    testWidgets('reset goes back to the defaults', (tester) async {
      settingsFakes.repository.saved = const AppSettings(autoHideSeconds: 30);
      await settings.load();
      await openSettings(tester);
      expect(find.text('30 s'), findsOneWidget);

      await tester.tap(find.byKey(const Key('reset')));
      await tester.pumpAndSettle();

      expect(find.text('10 s'), findsOneWidget);
      expect(settingsFakes.repository.saved, const AppSettings());
    });

    testWidgets('shows a save failure', (tester) async {
      await openSettings(tester);
      settingsFakes.repository.error = const SettingsStorageException('full');

      await choose(tester, const Key('league'), 'Standard');

      expect(find.textContaining('could not be saved'), findsOneWidget);
    });

    testWidgets('the update check at startup can be switched off', (
      tester,
    ) async {
      await openSettings(tester);
      final toggle = find.byKey(const Key('check-for-updates'));
      await tester.ensureVisible(toggle);
      expect(tester.widget<Switch>(toggle).value, isTrue);

      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(settingsFakes.repository.saved?.checkForUpdates, isFalse);
      expect(tester.widget<Switch>(toggle).value, isFalse);
    });

    testWidgets('Esc closes the panel', (tester) async {
      await openSettings(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();

      expect(overlay.state, const OverlayHidden());
      expect(find.text('Settings'), findsNothing);
    });

    testWidgets('starts opaque', (tester) async {
      await openSettings(tester);

      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        1,
      );
    });
  });
}
