import 'dart:ui';

import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/core/platform/link_opener.dart';
import 'package:stashofexile2/features/app_update/platform/update_installer.dart';
import 'package:stashofexile2/features/app_update/presentation/update_cubit.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_window.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/price_check_preferences.dart';
import 'package:stashofexile2/features/settings/presentation/settings_cubit.dart';

/// A rare ring as the game copies it (advanced copy).
const sampleRingText = '''
Item Class: Rings
Rarity: Rare
Storm Loop
Gold Ring
--------
Item Level: 80
--------
{ Prefix Modifier "Stout" (Tier: 4) — Life }
+68(60-69) to maximum Life
''';

/// The sample ring with its Life modifier fractured.
const fracturedRingText = '''
Item Class: Rings
Rarity: Rare
Storm Loop
Gold Ring
--------
Item Level: 80
--------
{ Fractured Prefix Modifier "Stout" (Tier: 4) — Life }
+68(60-69) to maximum Life
--------
Fractured Item
''';

/// The league the test cubits search in.
const testLeague = 'Forbidden Rites';

/// An [ItemTextSource] that returns or throws whatever [next] produces.
class FakeItemTextSource implements ItemTextSource {
  /// Creates a source that copies [text].
  new([String text = sampleRingText]) : next = (() async => text);

  /// Produces the next copy's result.
  Future<String> Function() next;

  @override
  Future<String> copyItemText() => next();
}

/// A [StatDataRepository] with the one trade stat and base the sample ring
/// needs, or that throws [error] when set.
class FakeStatDataRepository implements StatDataRepository {
  /// What to throw instead of returning data.
  Exception? error;

  /// The leagues the data lists.
  List<TradeLeague> leagues = const [];

  @override
  Future<StatData> load({bool forceRefresh = false}) async {
    if (error case final error?) throw error;
    return StatData(
      stats: const [
        TradeStat(
          id: 'explicit.stat_3299347043',
          text: '# to maximum Life',
          category: 'explicit',
        ),
        TradeStat(
          id: 'fractured.stat_3299347043',
          text: '# to maximum Life',
          category: 'fractured',
        ),
      ],
      items: const [TradeItemEntry(category: 'accessory', type: 'Gold Ring')],
      leagues: leagues,
      fetchedAt: DateTime.now(),
    );
  }
}

/// A [TradeSearchRepository] that answers with whatever [next] produces and
/// records every query.
class FakeTradeSearchRepository implements TradeSearchRepository {
  /// Creates the repository; by default it finds [sampleResult].
  new() : next = ((_) async => sampleResult);

  /// Produces the next search's result.
  Future<TradeSearchResult> Function(TradeSearchQuery query) next;

  /// Every searched query, with its league.
  final searches = <(TradeSearchQuery, String)>[];

  /// A result with three listings: 2 chaos twice, then 1 divine.
  static const sampleResult = TradeSearchResult(
    league: testLeague,
    queryId: 'q1',
    total: 15,
    listings: [
      TradeListing(
        id: 'a',
        price: ListingPrice(amount: 2, currency: 'chaos'),
      ),
      TradeListing(
        id: 'b',
        price: ListingPrice(amount: 2, currency: 'chaos'),
      ),
      TradeListing(
        id: 'c',
        price: ListingPrice(amount: 1, currency: 'divine'),
      ),
    ],
  );

  @override
  Future<TradeSearchResult> search(
    TradeSearchQuery query, {
    required String league,
    int listingCount = 10,
  }) {
    searches.add((query, league));
    return next(query);
  }
}

/// An [OverlayWindow] that counts calls instead of touching a real window.
class FakeOverlayWindow implements OverlayWindow {
  /// How often the overlay was shown.
  int shown = 0;

  /// How often the overlay was hidden.
  int hidden = 0;

  /// How often the overlay took keyboard focus.
  int focused = 0;

  /// How often the overlay gave focus back (including on hide).
  int released = 0;

  /// Whether the overlay has keyboard focus.
  bool hasFocus = false;

  /// Every `setClickable` value, in order.
  final clickable = <bool>[];

  /// What [cursorInWindow] returns.
  Offset? cursor;

  /// Every move call, in order: `begin`, `move`, `end`.
  final moves = <String>[];

  @override
  void initialize() {}

  @override
  void showNearCursor() => shown++;

  @override
  void hide() {
    hidden++;
    releaseFocus();
  }

  @override
  void takeFocus() {
    focused++;
    hasFocus = true;
  }

  @override
  void releaseFocus() {
    if (!hasFocus) return;
    released++;
    hasFocus = false;
  }

  @override
  void setClickable({required bool clickable}) => this.clickable.add(clickable);

  @override
  Offset? cursorInWindow() => cursor;

  @override
  void beginMove() => moves.add('begin');

  @override
  void moveWithCursor() => moves.add('move');

  @override
  void endMove() => moves.add('end');
}

/// A [LinkOpener] that records the links instead of opening a browser.
class FakeLinkOpener implements LinkOpener {
  /// Every opened link, in order.
  final opened = <Uri>[];

  /// What [open] answers.
  bool succeeds = true;

  @override
  bool open(Uri url) {
    opened.add(url);
    return succeeds;
  }
}

/// The fakes behind one test cubit, and a factory for it.
class OverlayFakes {
  /// The browser.
  final links = FakeLinkOpener();

  /// The copied item text.
  final source = FakeItemTextSource();

  /// The trade reference data.
  final statData = FakeStatDataRepository();

  /// The trade site.
  final trade = FakeTradeSearchRepository();

  /// The overlay window.
  final window = FakeOverlayWindow();

  /// What the test cubits read as the user's settings; tests may change
  /// it between captures.
  PriceCheckPreferences preferences = const PriceCheckPreferences(
    league: testLeague,
  );

  /// A cubit on these fakes. [autoHide], when given, replaces the
  /// preferences' delay.
  OverlayCubit cubit({Duration? autoHide}) {
    if (autoHide != null) {
      preferences = PriceCheckPreferences(
        league: preferences.league,
        searchOptions: preferences.searchOptions,
        autoHide: autoHide,
      );
    }
    return OverlayCubit(
      captureItemText: CaptureItemText(source),
      preparePriceCheck: PreparePriceCheck(
        loadStatData: LoadStatData(statData),
      ),
      searchListings: SearchListings(trade),
      window: window,
      preferences: () => preferences,
      linkOpener: links,
    );
  }
}

/// A [SettingsRepository] in memory, that counts saves, or throws [error]
/// when set.
class FakeSettingsRepository implements SettingsRepository {
  /// The saved settings; null until something is saved.
  AppSettings? saved;

  /// How often [save] ran.
  int saves = 0;

  /// What to throw instead of loading or saving.
  SettingsStorageException? error;

  @override
  Future<AppSettings> load() async {
    if (error case final error?) throw error;
    return saved ?? const AppSettings();
  }

  @override
  Future<void> save(AppSettings settings) async {
    if (error case final error?) throw error;
    saves++;
    saved = settings;
  }
}

/// The fakes behind one test settings cubit, and a factory for it.
class SettingsFakes {
  /// Where the settings are stored.
  final repository = FakeSettingsRepository();

  /// The trade reference data, for the leagues.
  final statData = FakeStatDataRepository();

  /// A cubit on these fakes; [testLeague] is the default league.
  SettingsCubit cubit() => SettingsCubit(
    loadSettings: LoadSettings(repository),
    saveSettings: SaveSettings(repository),
    loadStatData: LoadStatData(statData),
    defaultLeague: testLeague,
  );
}

/// A release newer than the running app, with a checkable installer.
final sampleRelease = AppRelease(
  version: AppVersion.tryParse('9.0.0')!,
  pageUrl: Uri.parse(
    'https://github.com/pseudo-cop/StashOfExile2/releases/tag/v9.0.0',
  ),
  installer: ReleaseAsset(
    name: 'StashOfExile2-9.0.0-setup.exe',
    url: Uri.parse(
      'https://github.com/pseudo-cop/StashOfExile2/releases/download/v9.0.0/'
      'StashOfExile2-9.0.0-setup.exe',
    ),
    size: 100,
    sha256: 'a' * 64,
  ),
);

/// An [UpdateRepository] with a fixed latest release, whose download
/// reports progress and then returns or throws what [download] produces.
class FakeUpdateRepository implements UpdateRepository {
  /// The latest release; null when none is published.
  AppRelease? latest = sampleRelease;

  /// Thrown by [latestRelease] when set.
  UpdateCheckException? checkError;

  /// Thrown by [download] when set.
  UpdateDownloadException? downloadError;

  /// How often [download] ran.
  int downloads = 0;

  @override
  Future<AppRelease?> latestRelease() async {
    if (checkError case final error?) throw error;
    return latest;
  }

  @override
  Future<String> download(
    ReleaseAsset asset, {
    required String directory,
    DownloadProgress? onProgress,
  }) async {
    downloads++;
    if (downloadError case final error?) throw error;
    onProgress?.call(50, 100);
    onProgress?.call(100, 100);
    return '$directory/${asset.name}';
  }
}

/// An [UpdateInstaller] that records launches instead of running them.
class FakeUpdateInstaller implements UpdateInstaller {
  @override
  bool canInstall = true;

  @override
  String get downloadDirectory => 'downloads';

  /// Whether [launch] succeeds.
  bool launches = true;

  /// Every launched installer path.
  final launched = <String>[];

  @override
  Future<bool> launch(String installerPath) async {
    launched.add(installerPath);
    return launches;
  }
}

/// The fakes behind one test update cubit, and a factory for it.
class UpdateFakes {
  /// Where releases come from.
  final repository = FakeUpdateRepository();

  /// The installer service.
  final installer = FakeUpdateInstaller();

  /// The browser.
  final links = FakeLinkOpener();

  /// How often the app was asked to quit.
  int quits = 0;

  /// A cubit on these fakes, running as version [current].
  UpdateCubit cubit({String current = '0.1.0'}) => UpdateCubit(
    checkForUpdate: CheckForUpdate(repository, currentVersion: current),
    downloadUpdate: DownloadUpdate(repository),
    installer: installer,
    links: links,
    quitApp: () async => quits++,
  );
}
