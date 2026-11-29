import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_page.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';
import 'package:stashofexile2/features/overlay/presentation/search_form_view.dart';

import '../../../helpers/fakes.dart';

void main() {
  group(SearchFormView, () {
    late OverlayFakes fakes;
    late OverlayCubit cubit;

    setUp(() {
      fakes = OverlayFakes();
      cubit = fakes.cubit();
    });

    tearDown(() => cubit.close());

    Future<void> openForm(WidgetTester tester) async {
      // Tall enough for the whole form.
      tester.view
        ..physicalSize = const Size(600, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: cubit,
            child: const Scaffold(body: OverlayPage()),
          ),
        ),
      );
      await cubit.openSearchForm();
      await tester.pump();
    }

    Finder field(String row, String bound) => find.descendant(
      of: find.byKey(Key(row)),
      matching: find.descendant(
        of: find.byKey(Key(bound)),
        matching: find.byType(TextField),
      ),
    );

    Finder check(String row) => find.descendant(
      of: find.byKey(Key(row)),
      matching: find.byType(Checkbox),
    );

    String fieldText(WidgetTester tester, String row, String bound) =>
        tester.widget<TextField>(field(row, bound)).controller!.text;

    bool isChecked(WidgetTester tester, String row) =>
        tester.widget<Checkbox>(check(row)).value!;

    testWidgets('is prefilled from the item', (tester) async {
      await openForm(tester);

      expect(find.text('Storm Loop'), findsOneWidget);
      expect(find.text('Edit search · $testLeague'), findsOneWidget);
      expect(find.text('Base: Gold Ring'), findsOneWidget);
      expect(isChecked(tester, 'base-type'), isTrue);
      expect(find.textContaining('# to maximum Life'), findsOneWidget);
      expect(isChecked(tester, 'stat-0'), isTrue);
      expect(fieldText(tester, 'stat-0', 'min'), '61');
      expect(fieldText(tester, 'stat-0', 'max'), '');
      expect(isChecked(tester, 'item-itemLevel'), isFalse);
      expect(fieldText(tester, 'item-itemLevel', 'min'), '80');
      expect(isChecked(tester, 'item-quality'), isFalse);
      expect(fieldText(tester, 'item-quality', 'min'), '');
      expect(find.text('Any non-unique'), findsOneWidget);
      cubit.hide();
    });

    testWidgets('edits change the search; Enter runs it and shows prices', (
      tester,
    ) async {
      await openForm(tester);

      await tester.enterText(field('stat-0', 'max'), '75');
      await tester.enterText(field('item-quality', 'min'), '12');
      await tester.tap(check('item-itemLevel'));
      await tester.tap(check('base-type'));
      await tester.tap(find.text('Any'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump();

      final (query, _) = fakes.trade.searches.single;
      expect(query.stats.single.min, 61);
      expect(query.stats.single.max, 75);
      expect(query.quality, const RangeFilter(min: 12));
      expect(query.itemLevel, const RangeFilter(min: 80));
      expect(query.type, isNull);
      expect(query.corrupted, isNull);
      expect(find.text('CHEAPEST'), findsOneWidget);
      expect(find.text('1 divine'), findsOneWidget);
      expect(fakes.window.hasFocus, isFalse);
      cubit.hide();
    });

    testWidgets('unchecking a stat sends it switched off', (tester) async {
      await openForm(tester);

      await tester.tap(check('stat-0'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('search')));
      await tester.pump();
      await tester.pump();

      expect(fakes.trade.searches.single.$1.stats.single.disabled, isTrue);
      cubit.hide();
    });

    testWidgets('the rarity can be changed', (tester) async {
      await openForm(tester);

      await tester.tap(find.byKey(const Key('rarity')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rare').last);
      await tester.pumpAndSettle();

      expect(
        (cubit.state as OverlaySearchForm).query.rarity,
        RarityFilter.rare,
      );
      cubit.hide();
    });

    testWidgets('Esc closes the form and gives focus back', (tester) async {
      await openForm(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();

      expect(cubit.state, const OverlayHidden());
      expect(fakes.window.released, 1);
      expect(fakes.trade.searches, isEmpty);
    });

    testWidgets('a fractured modifier has a Fractured toggle', (tester) async {
      fakes.source.next = () async => fracturedRingText;
      await openForm(tester);

      expect(find.byKey(const Key('origin')), findsOneWidget);
      expect(find.text('Fractured'), findsOneWidget);

      await tester.tap(find.byKey(const Key('origin')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('search')));
      await tester.pump();
      await tester.pump();

      expect(
        fakes.trade.searches.single.$1.stats.single.id,
        'explicit.stat_3299347043',
      );
      cubit.hide();
    });

    testWidgets('a plain modifier has no origin toggle', (tester) async {
      await openForm(tester);

      expect(find.byKey(const Key('origin')), findsNothing);
      cubit.hide();
    });

    testWidgets('after searching, Edit filters goes back to the form', (
      tester,
    ) async {
      await openForm(tester);
      await tester.enterText(field('stat-0', 'max'), '75');
      await tester.tap(find.byKey(const Key('search')));
      await tester.pump();
      await tester.pump();
      expect(find.text('1 divine'), findsOneWidget);

      await tester.tap(find.byKey(const Key('back-to-form')));
      await tester.pump();

      expect(find.text('Base: Gold Ring'), findsOneWidget);
      expect(fieldText(tester, 'stat-0', 'max'), '75');
      expect(fakes.window.hasFocus, isTrue);
      cubit.hide();
    });
  });
}
