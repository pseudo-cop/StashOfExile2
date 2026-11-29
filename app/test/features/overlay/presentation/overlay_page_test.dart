import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_page.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';

import '../../../helpers/fakes.dart';

void main() {
  group(OverlayPage, () {
    late FakeItemTextSource source;
    late OverlayCubit cubit;

    setUp(() {
      source = FakeItemTextSource('Item Class: Rings\nRarity: Rare');
      cubit = OverlayCubit(
        captureItemText: CaptureItemText(source),
        window: FakeOverlayWindow(),
      );
    });

    tearDown(() => cubit.close());

    Future<void> pumpPage(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const Scaffold(body: OverlayPage()),
        ),
      ),
    );

    testWidgets('shows nothing while hidden', (tester) async {
      await pumpPage(tester);

      expect(find.byType(Text), findsNothing);
    });

    testWidgets('shows the captured item text', (tester) async {
      await pumpPage(tester);
      await cubit.captureItem();
      await tester.pump();

      expect(find.text('Item Class: Rings\nRarity: Rare'), findsOneWidget);
      cubit.hide();
    });

    testWidgets('shows the failure message', (tester) async {
      source.next = () async =>
          throw const ItemCaptureException(.nothingCopied, 'timed out');
      await pumpPage(tester);
      await cubit.captureItem();
      await tester.pump();

      expect(find.textContaining('Nothing was copied'), findsOneWidget);
      cubit.hide();
    });

    testWidgets('the close button hides the overlay', (tester) async {
      await pumpPage(tester);
      await cubit.captureItem();
      await tester.pump();

      await tester.tap(find.byTooltip('Close'));
      await tester.pump();

      expect(cubit.state, const OverlayHidden());
      expect(find.byType(Text), findsNothing);
    });

    group('opacity', () {
      double panelOpacity(WidgetTester tester) =>
          tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

      Future<TestGesture> hoverPanel(WidgetTester tester) async {
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(find.byType(AnimatedOpacity)));
        await tester.pumpAndSettle();
        return mouse;
      }

      testWidgets('starts translucent, turns opaque on hover and stays', (
        tester,
      ) async {
        await pumpPage(tester);
        await cubit.captureItem();
        await tester.pump();
        expect(panelOpacity(tester), overlayTranslucentOpacity);

        final mouse = await hoverPanel(tester);
        expect(panelOpacity(tester), 1);

        await mouse.moveTo(const Offset(790, 590));
        await tester.pumpAndSettle();
        expect(panelOpacity(tester), 1);
        cubit.hide();
      });

      testWidgets('the next capture starts translucent again', (tester) async {
        await pumpPage(tester);
        await cubit.captureItem();
        await tester.pump();
        final mouse = await hoverPanel(tester);
        // Back to the game for the next Ctrl+D.
        await mouse.moveTo(const Offset(790, 590));
        await tester.pumpAndSettle();

        await cubit.captureItem();
        await tester.pump();

        expect(panelOpacity(tester), overlayTranslucentOpacity);
        cubit.hide();
      });
    });
  });
}
