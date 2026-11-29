import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

void main() {
  group(tradeSearchPageUrl, () {
    test('links the search page for the league and search id', () {
      expect(
        tradeSearchPageUrl(league: 'Standard', queryId: 'Ab12').toString(),
        'https://www.pathofexile.com/trade2/search/poe2/Standard/Ab12',
      );
    });

    test('encodes spaces and other characters in the league', () {
      expect(
        tradeSearchPageUrl(
          league: 'HC Forbidden Rites',
          queryId: 'x-Y_1',
        ).toString(),
        'https://www.pathofexile.com/trade2/search/poe2/'
        'HC%20Forbidden%20Rites/x-Y_1',
      );
    });
  });
}
