import 'package:flutter_test/flutter_test.dart';
import 'package:stashofexile2/main.dart';

void main() {
  testWidgets('StashOfExileApp renders the placeholder title', (tester) async {
    await tester.pumpWidget(const StashOfExileApp());

    expect(find.text('Stash of Exile 2'), findsOneWidget);
  });
}
