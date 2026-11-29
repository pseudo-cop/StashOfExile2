import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';

import '../../../helpers/fakes.dart';

TypeMatcher<OverlayPriceCheck> _check(PriceCheckStatus status) =>
    isA<OverlayPriceCheck>().having((s) => s.status, 'status', status);

/// The form's edited query.
TradeSearchQuery _query(OverlayCubit cubit) =>
    (cubit.state as OverlaySearchForm).query;

void main() {
  group('OverlayCubit search form', () {
    late OverlayFakes fakes;

    setUp(() => fakes = OverlayFakes());

    blocTest<OverlayCubit, OverlayViewState>(
      'opens the form prefilled from the item and takes focus, no search',
      build: () => fakes.cubit(),
      act: (cubit) => cubit.openSearchForm(),
      expect: () => [
        const OverlayCapturing(),
        isA<OverlaySearchForm>()
            .having((s) => s.item.name, 'name', 'Storm Loop')
            .having((s) => s.league, 'league', testLeague)
            .having((s) => s.query == s.built.query, 'unedited', isTrue),
      ],
      verify: (_) {
        expect(fakes.window.shown, 1);
        expect(fakes.window.focused, 1);
        expect(fakes.window.hasFocus, isTrue);
        expect(fakes.trade.searches, isEmpty);
      },
    );

    test('prefills the stat bounds and a switched-off item level', () async {
      final cubit = fakes.cubit();
      addTearDown(cubit.close);
      await cubit.openSearchForm();

      final query = _query(cubit);
      expect(query.type, 'Gold Ring');
      expect(query.rarity, RarityFilter.nonUnique);
      expect(query.corrupted, isFalse);
      expect(query.stats.single.min, 61);
      expect(query.stats.single.disabled, isFalse);
      expect(query.itemLevel, const RangeFilter(min: 80, disabled: true));
      expect(query.quality, isNull);
      expect(query.runeSockets, isNull);
    });

    test('does not hide itself, even after the mouse leaves', () async {
      final cubit = fakes.cubit(autoHide: const Duration(milliseconds: 10));
      addTearDown(cubit.close);
      await cubit.openSearchForm();

      cubit
        ..setPointerOverPanel(isOver: true)
        ..setPointerOverPanel(isOver: false);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(cubit.state, isA<OverlaySearchForm>());
      expect(fakes.window.clickable, [true, false]);
    });

    test('the edits are what Search sends; focus goes back', () async {
      final cubit = fakes.cubit();
      addTearDown(cubit.close);
      await cubit.openSearchForm();

      cubit
        ..setStatMin(0, 50)
        ..setStatMax(0, 70)
        ..setItemFilterMin(.itemLevel, 75)
        ..setItemFilterMin(.quality, 10)
        ..setItemFilterMin(.runeSockets, 2)
        ..setItemFilterEnabled(.runeSockets, enabled: false)
        ..setCorrupted(corrupted: null)
        ..setRarity(.rare)
        ..setBaseTypeEnabled(enabled: false);
      await cubit.submitSearch();

      final (query, league) = fakes.trade.searches.single;
      expect(league, testLeague);
      expect(query.type, isNull);
      expect(query.rarity, RarityFilter.rare);
      expect(query.corrupted, isNull);
      expect(query.stats.single.min, 50);
      expect(query.stats.single.max, 70);
      expect(query.itemLevel, const RangeFilter(min: 75));
      expect(query.quality, const RangeFilter(min: 10));
      expect(query.runeSockets, const RangeFilter(min: 2, disabled: true));
      expect(fakes.window.released, 1);
      expect(fakes.window.hasFocus, isFalse);
      expect(
        cubit.state,
        _check(.done)
            .having((s) => s.result?.total, 'total', 15)
            .having((s) => s.built.query, 'query', query),
      );
    });

    test('a switched-off stat is sent switched off', () async {
      final cubit = fakes.cubit();
      addTearDown(cubit.close);
      await cubit.openSearchForm();

      cubit.setStatEnabled(0, enabled: false);
      expect(_query(cubit).stats.single.disabled, isTrue);
      await cubit.submitSearch();

      expect(fakes.trade.searches.single.$1.stats.single.disabled, isTrue);
    });

    test('typing a bound switches a stat on; clearing it does not', () async {
      final cubit = fakes.cubit();
      addTearDown(cubit.close);
      await cubit.openSearchForm();

      cubit
        ..setStatEnabled(0, enabled: false)
        ..setStatMin(0, null);
      expect(_query(cubit).stats.single.disabled, isTrue);

      cubit.setStatMax(0, 90);
      expect(_query(cubit).stats.single.disabled, isFalse);
    });

    test('switching the base type back on restores it', () async {
      final cubit = fakes.cubit();
      addTearDown(cubit.close);
      await cubit.openSearchForm();

      cubit.setBaseTypeEnabled(enabled: false);
      expect(_query(cubit).type, isNull);
      cubit.setBaseTypeEnabled(enabled: true);
      expect(_query(cubit).type, 'Gold Ring');
    });

    test('results after Search hide themselves after autoHide', () async {
      final cubit = fakes.cubit(autoHide: const Duration(milliseconds: 10));
      addTearDown(cubit.close);
      await cubit.openSearchForm();

      await cubit.submitSearch();
      expect(cubit.state, _check(.done));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(cubit.state, const OverlayHidden());
    });

    test('closing the form gives focus back and drops the form', () async {
      final cubit = fakes.cubit();
      addTearDown(cubit.close);
      await cubit.openSearchForm();

      cubit.hide();

      expect(cubit.state, const OverlayHidden());
      expect(fakes.window.released, 1);
      expect(fakes.window.hasFocus, isFalse);
    });

    test('Ctrl+D while the form is open gives focus back first', () async {
      final cubit = fakes.cubit();
      addTearDown(cubit.close);
      await cubit.openSearchForm();
      var releasedBeforeCopy = -1;
      fakes.source.next = () async {
        releasedBeforeCopy = fakes.window.released;
        return sampleRingText;
      };

      await cubit.captureItem();

      expect(releasedBeforeCopy, 1);
      expect(cubit.state, _check(.done));
    });

    test('a search finishing after the form reopened is dropped', () async {
      final search = Completer<TradeSearchResult>();
      fakes.trade.next = (_) => search.future;
      final cubit = fakes.cubit();
      addTearDown(cubit.close);
      await cubit.openSearchForm();

      final submitted = cubit.submitSearch();
      await pumpEventQueue();
      await cubit.openSearchForm();
      search.complete(FakeTradeSearchRepository.sampleResult);
      await submitted;

      expect(cubit.state, isA<OverlaySearchForm>());
    });

    test('edits and Search are ignored without a form', () async {
      final cubit = fakes.cubit();
      addTearDown(cubit.close);
      await cubit.captureItem();
      final shown = cubit.state;

      cubit
        ..setStatEnabled(0, enabled: false)
        ..setRarity(.rare);
      await cubit.submitSearch();

      expect(cubit.state, shown);
      expect(fakes.trade.searches, hasLength(1));
      expect(fakes.window.focused, 0);
    });

    group('fractured modifier', () {
      setUp(() => fakes.source.next = () async => fracturedRingText);

      test('starts as fractured; can search any origin', () async {
        final cubit = fakes.cubit();
        addTearDown(cubit.close);
        await cubit.openSearchForm();

        final filter = (cubit.state as OverlaySearchForm).query.stats.single;
        expect(filter.id, 'fractured.stat_3299347043');
        expect(filter.requiresOrigin, isTrue);

        cubit.setStatOriginRequired(0, required: false);
        await cubit.submitSearch();

        final sent = fakes.trade.searches.single.$1.stats.single;
        expect(sent.id, 'explicit.stat_3299347043');
        expect(sent.min, 61);
      });

      test('can be switched back to fractured', () async {
        final cubit = fakes.cubit();
        addTearDown(cubit.close);
        await cubit.openSearchForm();

        cubit
          ..setStatOriginRequired(0, required: false)
          ..setStatOriginRequired(0, required: true);

        expect(
          (cubit.state as OverlaySearchForm).query.stats.single.id,
          'fractured.stat_3299347043',
        );
      });
    });

    test('the origin choice is ignored for a plain modifier', () async {
      final cubit = fakes.cubit();
      addTearDown(cubit.close);
      await cubit.openSearchForm();

      cubit.setStatOriginRequired(0, required: true);

      expect(
        (cubit.state as OverlaySearchForm).query.stats.single.id,
        'explicit.stat_3299347043',
      );
    });

    group('back to the form', () {
      test('returns to the form with the edits kept, with focus', () async {
        final cubit = fakes.cubit(autoHide: const Duration(milliseconds: 10));
        addTearDown(cubit.close);
        await cubit.openSearchForm();
        cubit.setStatMax(0, 75);
        await cubit.submitSearch();
        expect(fakes.window.hasFocus, isFalse);

        cubit.backToSearchForm();
        await Future<void>.delayed(const Duration(milliseconds: 40));

        final form = cubit.state as OverlaySearchForm;
        expect(form.query.stats.single.max, 75);
        expect(fakes.window.hasFocus, isTrue);
      });

      test('a search still running when going back is dropped', () async {
        final search = Completer<TradeSearchResult>();
        fakes.trade.next = (_) => search.future;
        final cubit = fakes.cubit();
        addTearDown(cubit.close);
        await cubit.openSearchForm();

        final submitted = cubit.submitSearch();
        cubit.backToSearchForm();
        search.complete(FakeTradeSearchRepository.sampleResult);
        await submitted;

        expect(cubit.state, isA<OverlaySearchForm>());
      });

      test('the form can be searched again after going back', () async {
        final cubit = fakes.cubit();
        addTearDown(cubit.close);
        await cubit.openSearchForm();
        await cubit.submitSearch();
        cubit
          ..backToSearchForm()
          ..setStatEnabled(0, enabled: false);
        await cubit.submitSearch();

        expect(fakes.trade.searches, hasLength(2));
        expect(fakes.trade.searches.last.$1.stats.single.disabled, isTrue);
      });

      test('is ignored for a direct price check', () async {
        final cubit = fakes.cubit();
        addTearDown(cubit.close);
        await cubit.captureItem();
        final shown = cubit.state;

        cubit.backToSearchForm();

        expect(cubit.state, shown);
        expect(fakes.window.focused, 0);
      });
    });
  });
}
