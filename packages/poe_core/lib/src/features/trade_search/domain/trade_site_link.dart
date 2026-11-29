/// The trade website, where a search can be opened in a browser.
const tradeSiteOrigin = 'https://www.pathofexile.com';

/// The trade website's page for a search: the same results, with the
/// site's own filters and whispers.
///
/// [queryId] is the id the search API answered with (`TradeSearchResult.
/// queryId`). The page is `/trade2/search/poe2/{league}/{id}`, as Exiled
/// Exchange 2 opens it; the site sits behind a browser check, so it was not
/// fetched from a test.
Uri tradeSearchPageUrl({required String league, required String queryId}) =>
    Uri.parse(
      '$tradeSiteOrigin/trade2/search/poe2/'
      '${Uri.encodeComponent(league)}/${Uri.encodeComponent(queryId)}',
    );
