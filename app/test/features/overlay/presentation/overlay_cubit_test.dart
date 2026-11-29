import 'dart:async';
import 'dart:ui';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';

import '../../../helpers/fakes.dart';

TypeMatcher<OverlayPriceCheck> _check(PriceCheckStatus status) =>
    isA<OverlayPriceCheck>().having((s) => s.status, 'status', status);

TypeMatcher<OverlayFailure> _failure(String text) =>
    isA<OverlayFailure>().having((s) => s.message, 'message', contains(text));

void main() {
  group(OverlayCubit, () {
    late OverlayFakes fakes;

    setUp(() => fakes = OverlayFakes());

    test('starts hidden', () {
      expect(fakes.cubit().state, const OverlayHidden());
    });

    blocTest<OverlayCubit, OverlayViewState>(
      'captures, shows the item while searching, then shows the prices',
      build: () => fakes.cubit(),
      act: (cubit) => cubit.captureItem(),
      expect: () => [
        const OverlayCapturing(),
        _check(.searching)
            .having((s) => s.item.name, 'name', 'Storm Loop')
            .having((s) => s.league, 'league', testLeague),
        _check(.done).having((s) => s.result?.total, 'total', 15),
      ],
      verify: (_) {
        expect(fakes.window.shown, 1);
        final (query, league) = fakes.trade.searches.single;
        expect(league, testLeague);
        expect(query.type, 'Gold Ring');
        expect(query.stats.single.min, 61);
      },
    );

    blocTest<OverlayCubit, OverlayViewState>(
      'nothing copied: a message, no search',
      setUp: () =>
          fakes.source.next = () async =>
              throw const ItemCaptureException(.nothingCopied, 'timed out'),
      build: () => fakes.cubit(),
      act: (cubit) => cubit.captureItem(),
      expect: () => [const OverlayCapturing(), _failure('Nothing was copied')],
      verify: (_) {
        expect(fakes.window.shown, 1);
        expect(fakes.trade.searches, isEmpty);
      },
    );

    blocTest<OverlayCubit, OverlayViewState>(
      'text that is not an item: a message',
      setUp: () => fakes.source.next = () async => 'hello',
      build: () => fakes.cubit(),
      act: (cubit) => cubit.captureItem(),
      expect: () => [
        const OverlayCapturing(),
        _failure('does not look like an item'),
      ],
    );

    blocTest<OverlayCubit, OverlayViewState>(
      'no trade data: a message',
      setUp: () =>
          fakes.statData.error = const StatDataUnavailableException('offline'),
      build: () => fakes.cubit(),
      act: (cubit) => cubit.captureItem(),
      expect: () => [
        const OverlayCapturing(),
        _failure('trade data is not downloaded'),
      ],
    );

    blocTest<OverlayCubit, OverlayViewState>(
      'rate limited: says how long to wait',
      setUp: () => fakes.trade.next = (_) async =>
          throw const TradeRateLimitedException(
            'pause',
            retryAfter: Duration(seconds: 56),
          ),
      build: () => fakes.cubit(),
      act: (cubit) => cubit.captureItem(),
      expect: () => [
        const OverlayCapturing(),
        _check(.searching),
        _check(.failed).having((s) => s.message, 'message', contains('57 s')),
      ],
    );

    blocTest<OverlayCubit, OverlayViewState>(
      'trade site unreachable: a message',
      setUp: () =>
          fakes.trade.next = (_) async =>
              throw const TradeApiException('down', statusCode: 503),
      build: () => fakes.cubit(),
      act: (cubit) => cubit.captureItem(),
      expect: () => [
        const OverlayCapturing(),
        _check(.searching),
        _check(.failed)
            .having((s) => s.message, 'message', contains('Could not reach')),
      ],
    );

    test('a result arriving after the overlay was closed is dropped', () async {
      final search = Completer<TradeSearchResult>();
      fakes.trade.next = (_) => search.future;
      final cubit = fakes.cubit();
      addTearDown(cubit.close);

      final capture = cubit.captureItem();
      await pumpEventQueue();
      expect(cubit.state, _check(.searching));

      cubit.hide();
      search.complete(FakeTradeSearchRepository.sampleResult);
      await capture;

      expect(cubit.state, const OverlayHidden());
    });

    test('a newer capture drops the older search result', () async {
      final first = Completer<TradeSearchResult>();
      fakes.trade.next = (_) => first.future;
      final cubit = fakes.cubit();
      addTearDown(cubit.close);

      final older = cubit.captureItem();
      await pumpEventQueue();
      fakes.trade.next = (_) async => FakeTradeSearchRepository.sampleResult;
      await cubit.captureItem();
      final newer = cubit.state as OverlayPriceCheck;

      first.complete(
        const TradeSearchResult(
          league: testLeague,
          queryId: 'old',
          total: 1,
          listings: [],
        ),
      );
      await older;

      expect(cubit.state, newer);
      expect(newer.result?.queryId, 'q1');
    });

    blocTest<OverlayCubit, OverlayViewState>(
      'ignores a second press while capturing',
      build: () => fakes.cubit(),
      act: (cubit) => Future.wait([cubit.captureItem(), cubit.captureItem()]),
      expect: () => [
        const OverlayCapturing(),
        _check(.searching),
        _check(.done),
      ],
      verify: (_) => expect(fakes.trade.searches, hasLength(1)),
    );

    blocTest<OverlayCubit, OverlayViewState>(
      'hides itself after autoHide',
      build: () => fakes.cubit(autoHide: const Duration(milliseconds: 10)),
      act: (cubit) => cubit.captureItem(),
      wait: const Duration(milliseconds: 60),
      expect: () => [
        const OverlayCapturing(),
        _check(.searching),
        _check(.done),
        const OverlayHidden(),
      ],
      verify: (_) => expect(fakes.window.hidden, 1),
    );

    group('mouse over the panel', () {
      const panel = Rect.fromLTWH(0, 0, 300, 200);

      test('makes the window clickable, then click-through again', () async {
        final cubit = fakes.cubit();
        addTearDown(cubit.close);
        await cubit.captureItem();

        cubit
          ..setPointerOverPanel(isOver: true)
          ..setPointerOverPanel(isOver: true)
          ..setPointerOverPanel(isOver: false);

        expect(fakes.window.clickable, [true, false]);
      });

      test('ignores a leave while the cursor is still on the panel', () async {
        final cubit = fakes.cubit();
        addTearDown(cubit.close);
        await cubit.captureItem();

        fakes.window.cursor = const Offset(150, 100);
        cubit
          ..setPointerOverPanel(isOver: true)
          ..setPointerOverPanel(isOver: false, panelRect: panel);

        expect(fakes.window.clickable, [true]);
      });

      test('honours a leave once the cursor is off the panel', () async {
        final cubit = fakes.cubit();
        addTearDown(cubit.close);
        await cubit.captureItem();

        fakes.window.cursor = const Offset(350, 100);
        cubit
          ..setPointerOverPanel(isOver: true)
          ..setPointerOverPanel(isOver: false, panelRect: panel);

        expect(fakes.window.clickable, [true, false]);
      });

      test('is ignored while the overlay is hidden', () {
        final cubit = fakes.cubit();
        addTearDown(cubit.close);

        cubit.setPointerOverPanel(isOver: true);

        expect(fakes.window.clickable, isEmpty);
      });

      test('pauses auto-hide until the mouse leaves', () async {
        final cubit = fakes.cubit(autoHide: const Duration(milliseconds: 20));
        addTearDown(cubit.close);
        await cubit.captureItem();

        cubit.setPointerOverPanel(isOver: true);
        await Future<void>.delayed(const Duration(milliseconds: 60));
        expect(cubit.state, _check(.done));

        cubit.setPointerOverPanel(isOver: false);
        await Future<void>.delayed(const Duration(milliseconds: 60));
        expect(cubit.state, const OverlayHidden());
      });
    });
  });
}
