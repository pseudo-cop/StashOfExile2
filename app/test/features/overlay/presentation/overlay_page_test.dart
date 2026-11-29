import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_page.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_panel.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';

import '../../../helpers/fakes.dart';

void main() {
  group(OverlayPage, () {
    late OverlayFakes fakes;
    late OverlayCubit cubit;

    setUp(() {
      fakes = OverlayFakes();
      cubit = fakes.cubit();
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

    Future<void> capture(WidgetTester tester) async {
      await cubit.captureItem();
      await tester.pump();
    }

    testWidgets('shows nothing while hidden', (tester) async {
      await pumpPage(tester);

      expect(find.byType(Text), findsNothing);
    });

    testWidgets('shows the item while the search runs', (tester) async {
      final search = Completer<TradeSearchResult>();
      fakes.trade.next = (_) => search.future;
      await pumpPage(tester);

      unawaited(cubit.captureItem());
      await tester.pump();
      await tester.pump();

      expect(find.text('Storm Loop'), findsOneWidget);
      expect(find.text('Gold Ring'), findsOneWidget);
      expect(find.text('Searching $testLeague…'), findsOneWidget);
      search.complete(FakeTradeSearchRepository.sampleResult);
      await tester.pump();
      cubit.hide();
    });

    testWidgets('shows grouped prices and the listing count', (tester) async {
      await pumpPage(tester);
      await capture(tester);

      // The cheapest price, large, with how many listings share it.
      expect(find.text('CHEAPEST'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('chaos'), findsOneWidget);
      expect(find.text('×2'), findsOneWidget);
      expect(find.text('1 divine'), findsOneWidget);
      expect(
        find.text('15 listings  ·  $testLeague  ·  1 stat filter'),
        findsOneWidget,
      );
      cubit.hide();
    });

    testWidgets('a finished check can be opened on the trade site', (
      tester,
    ) async {
      await pumpPage(tester);
      await capture(tester);

      expect(find.byKey(const Key('back-to-form')), findsNothing);
      await tester.tap(find.byKey(const Key('open-trade')));
      await tester.pump();

      expect(fakes.links.opened, hasLength(1));
      expect(cubit.state, const OverlayHidden());
    });

    testWidgets('says when there are no listings', (tester) async {
      fakes.trade.next = (_) async => const TradeSearchResult(
        league: testLeague,
        queryId: 'q',
        total: 0,
        listings: [],
      );
      await pumpPage(tester);
      await capture(tester);

      expect(find.text('No listings in $testLeague.'), findsOneWidget);
      expect(find.byKey(const Key('open-trade')), findsNothing);
      cubit.hide();
    });

    testWidgets('shows why the search failed', (tester) async {
      fakes.trade.next = (_) async => throw const TradeApiException('down');
      await pumpPage(tester);
      await capture(tester);

      expect(find.textContaining('Could not reach'), findsOneWidget);
      cubit.hide();
    });

    testWidgets('shows a capture failure', (tester) async {
      fakes.source.next = () async =>
          throw const ItemCaptureException(.nothingCopied, 'timed out');
      await pumpPage(tester);
      await capture(tester);

      expect(find.textContaining('Nothing was copied'), findsOneWidget);
      cubit.hide();
    });

    testWidgets('dragging the header moves the window', (tester) async {
      await pumpPage(tester);
      await capture(tester);

      await tester.drag(find.text('Storm Loop'), const Offset(120, 40));
      await tester.pump();

      expect(fakes.window.moves.first, 'begin');
      expect(fakes.window.moves, contains('move'));
      expect(fakes.window.moves.last, 'end');
      cubit.hide();
    });

    testWidgets('dragging the body does not move the window', (tester) async {
      await pumpPage(tester);
      await capture(tester);

      await tester.drag(find.text('1 divine'), const Offset(120, 40));
      await tester.pump();

      expect(fakes.window.moves, isEmpty);
      cubit.hide();
    });

    test('a move is ignored while the overlay is hidden', () {
      cubit.beginPanelMove();

      expect(fakes.window.moves, isEmpty);
    });

    testWidgets('the close button hides the overlay', (tester) async {
      await pumpPage(tester);
      await capture(tester);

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
        // Not pumpAndSettle: the searching spinner never settles.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        return mouse;
      }

      testWidgets('starts translucent, turns opaque on hover and stays', (
        tester,
      ) async {
        await pumpPage(tester);
        await capture(tester);
        expect(panelOpacity(tester), overlayTranslucentOpacity);

        final mouse = await hoverPanel(tester);
        expect(panelOpacity(tester), 1);

        await mouse.moveTo(const Offset(790, 590));
        await tester.pumpAndSettle();
        expect(panelOpacity(tester), 1);
        cubit.hide();
      });

      testWidgets('stays opaque when the prices arrive', (tester) async {
        final search = Completer<TradeSearchResult>();
        fakes.trade.next = (_) => search.future;
        await pumpPage(tester);
        unawaited(cubit.captureItem());
        await tester.pump();
        await tester.pump();
        await hoverPanel(tester);

        search.complete(FakeTradeSearchRepository.sampleResult);
        await tester.pumpAndSettle();

        expect(find.text('1 divine'), findsOneWidget);
        expect(panelOpacity(tester), 1);
        cubit.hide();
      });

      testWidgets('the next capture starts translucent again', (tester) async {
        await pumpPage(tester);
        await capture(tester);
        final mouse = await hoverPanel(tester);
        // Back to the game for the next Ctrl+D.
        await mouse.moveTo(const Offset(790, 590));
        await tester.pumpAndSettle();

        await capture(tester);

        expect(panelOpacity(tester), overlayTranslucentOpacity);
        cubit.hide();
      });
    });
  });
}
