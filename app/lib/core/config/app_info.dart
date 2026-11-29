/// The app's version, as in `app/pubspec.yaml` (without the build number).
///
/// A test checks that the two match; raise both together for a release.
const appVersion = '0.2.0';

/// The GitHub repository the app's releases are published in, as
/// `owner/name`. Updates are only downloaded from its releases.
const releaseRepository = 'pseudo-cop/StashOfExile2';

/// The User-Agent sent to the trade site, as GGG asks of tools.
const tradeUserAgent = 'StashOfExile2-Dart/$appVersion';
