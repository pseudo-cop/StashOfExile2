# CLAUDE.md

Project rules for the PoE2 price checker. Read this before making changes.

## Project

A Windows desktop overlay for Path of Exile 2, similar to Awakened PoE Trade / Exiled Exchange 2. The user hovers an item in game, presses a hotkey, and the overlay shows trade prices. The price checker is the first feature; more features come later (currency exchange, crafting helpers, etc.).

- **Platform:** Windows only (Flutter desktop).
- **Language:** Dart. Flutter for the app.
- **The game runs in windowed fullscreen (borderless).** Exclusive fullscreen hides overlays and is not supported.

## Repo layout

Dart workspace:

```
packages/
  poe_core/                      # Pure Dart. NO Flutter imports, ever.
    lib/
      poe_core.dart              # Public API: export only what app needs
      src/
        core/                    # Shared: errors/exceptions, logging, rate limiter, dio setup
        features/
          <feature>/
            domain/              # entities, repository interfaces, use cases
            data/                # DTOs, data sources (dio, drift), repository impls, mappers
    test/                        # Mirrors lib/src structure
app/
  lib/
    core/                        # Theme, DI/composition root, logging handlers, platform services
    features/
      <feature>/
        presentation/            # bloc/cubit, pages, widgets
        (platform/)              # Windows-specific implementations of domain interfaces, if needed
test_data/items/                 # Real in-game item texts used as parser fixtures
```

- Structure is **feature-first**: group by feature (for example `item_parser`, `price_check`, `stat_data`, `settings`), and inside each feature split by Clean Architecture layer.
- `poe_core` holds the `domain` and `data` layers of features. `app` holds the `presentation` layer and anything that needs Flutter or Windows-specific APIs (overlay window, hotkeys, clipboard, Win32 calls).
- `app` depends on `poe_core`. `poe_core` never depends on `app`.
- If code does not need Flutter, it belongs in `poe_core`.
- The `overlay` feature lives only in `app` (it has no domain or data layer worth sharing).

## Architecture

- **State management:** Bloc / Cubit (`flutter_bloc`). UI widgets read state from Blocs and send events or call Cubit methods. No business logic in widgets.
- **Data flow:** hotkey -> copy item -> `poe_core` parser -> query builder -> trade client -> Bloc state -> overlay UI.
- **Overlay:** implemented in Dart by setting Win32 window styles on the Flutter window (`window_manager` for window options, `win32` via FFI for extended styles). No separate overlay framework or process. The overlay must be transparent, always on top, click-through, and must never steal keyboard focus from the game (`WS_EX_NOACTIVATE`, show without activating). The one exception is the search form (below).
  - `window_manager` 0.6 is built on `nativeapi`: use its native API (`WindowManager.instance.getCurrent()`), not the deprecated `legacy.dart` bridge. It sets the overlay styles itself (`isNonActivating`, `isFocusable`, `setIgnoreMouseEvents`, `showInactive`, a transparent `backgroundColor`).
  - `win32` covers what `nativeapi` does not: `SendInput` for the game's copy shortcut, `GetClipboardSequenceNumber`, positioning in physical pixels, and checking the extended styles at startup (logged).
  - The runner (`app/windows/runner/flutter_window.cpp`) does not show the window on the first frame; Dart shows it on the hotkey.
  - Click-through is the default. While the mouse is over the overlay's panel the window accepts clicks (for its close button) and auto-hide is paused; outside the search form it never takes keyboard focus. Click-through keeps forwarding mouse movement (`setIgnoreMouseEvents(true, forward: true)`) so Flutter's `MouseRegion` sees the cursor enter and leave.
- **Hotkeys** (`OverlayHotkeys`, via `hotkey_manager`): **Ctrl+D** (the original app's price check key) searches the hovered item and shows its prices; **Ctrl+Alt+D** opens the **search form** for it. Windows auto-repeats global hotkeys while held, so every hotkey goes through `SinglePressGate` (poe_core) to keep one action per physical key press. Both capture with one advanced copy; the user's held Ctrl and Alt are reused, so only C is tapped.
- **Search form (Ctrl+Alt+D):** prefilled from the item's built query: stat filters (on/off, min, max), quality, item level and rune sockets (switched-off minimums from the item), corrupted (any/yes/no), rarity and base type for non-uniques. Search (button or Enter) shows the same price view as Ctrl+D; Esc or the close button closes it. **While it is open the overlay takes keyboard focus** (decided with the user, so values can be typed): `OverlayWindow.takeFocus` clears nativeapi's `isNonActivating`/`isFocusable` and calls `focus()`, which remembers the foreground window (the game); `releaseFocus` calls `blur()`, which hands focus back to it, and restores the non-activating flags. Focus goes back on Search, on close, and before any new capture (so the copy reaches the game). The form does not auto-hide; the results after Search do.
- **Logs:** `%LOCALAPPDATA%\StashOfExile2Dart\logs\app.log`, rotated at 1 MB with 3 backups. Kept apart from the original app's `%APPDATA%\StashOfExile2`.
- **Tray:** `AppTray` (`tray_manager`) adds a notification-area icon whose menu has Quit. Quit removes the icon and unregisters the hotkeys before the process exits.
### Clean Architecture rules (per feature)

Dependencies point inward: `presentation -> domain <- data`. The domain layer depends on nothing else.

- **Domain**: pure Dart business rules.
  - *Entities*: immutable freezed classes (for example `ParsedItem`, `Mod`, `PriceResult`).
  - *Repository interfaces*: abstract classes; implementations live in `data`.
  - *Use cases*: one class per action (for example `ParseItemText`, `SearchListings`), with a single public method. Blocs call use cases.
  - No `dio`, `drift`, JSON, or Flutter imports in `domain`.
- **Data**: implements the domain's interfaces.
  - *DTOs*: json_serializable classes that mirror API/DB shapes. Keep them separate from entities and convert with mappers.
  - *Data sources*: remote (dio) and local (drift). Rate limiting and retries belong here, not in use cases.
  - *Repository implementations*: combine data sources, map DTOs to entities, and throw typed exceptions on failure.
- **Presentation** (in `app`): Blocs/Cubits, pages, widgets.
  - Blocs depend on use cases only, never on repositories, data sources, or dio/drift directly.
  - Blocs catch exceptions from use cases and emit explicit error states.
- **Platform services** (hotkey, clipboard copy, overlay window control): define the interface in the feature's `domain`, implement it in `app`. This keeps Win32 and Flutter specifics out of `poe_core`.
- **Cross-feature rules**: one feature may use another feature's public domain API (entities, use cases) but never its `data` or `presentation` internals. Shared, feature-agnostic code goes in `core/`.
- **Naming**: files are `snake_case`; suffix by role (`*_entity` optional, `*_dto.dart`, `*_repository.dart`, `*_repository_impl.dart`, `*_use_case.dart`, `*_bloc.dart`, `*_cubit.dart`).
- **Tests mirror the layers**: use cases get unit tests, data layer tests mock dio and drift, Bloc tests use `bloc_test`.

- **Keep the UI swappable.** The overlay UI receives plain data objects (for example a `PriceResult`), not raw API responses, so the renderer could be replaced later without touching `poe_core`.

## Packages (decided)

| Purpose | Package |
|---|---|
| State management | `flutter_bloc` |
| HTTP | `dio` (use interceptors for rate limiting and retries) |
| Persistence | `drift` (SQLite) for cached trade data, settings, price history |
| Models | `freezed` + `json_serializable` |
| Logging | `logging` |
| Dependency injection | `get_it` (app only) |
| Lints | `very_good_analysis` |
| Overlay window | `window_manager` (^0.6.0) |
| Global hotkeys | `hotkey_manager` (^0.3.0) |
| Win32 calls | `win32` + `ffi` |
| Tray icon | `tray_manager` (^0.8.3) |
| Hashing (update checksums) | `crypto` (poe_core) |

`window_manager` 0.7 and `hotkey_manager` 0.4 need Flutter 3.50; stay on 0.6 / 0.3 until the SDK floor is raised.

**Do not add any dependency (including dev dependencies) without asking first.**

## Code rules

- **Strict lints.** Enable strict analyzer modes (`strict-casts`, `strict-inference`, `strict-raw-types`) on top of `very_good_analysis`. Fix lint warnings; do not silence them with `// ignore:` unless there is a written reason in the same line.
- **Use modern Dart syntax wherever it applies.** For example, dot shorthands (`padding: .all(8)`, `mainAxisAlignment: .center`, `color: .fromARGB(...)`), `new` constructor shorthand (`const new({super.key})`), switch expressions, patterns and records. Run `dart fix --apply` to pick up migrations the analyzer suggests.
- **Models are immutable** (freezed). Never mutate a model in place.
- **Generated code** (`*.freezed.dart`, `*.g.dart`, drift output): never edit by hand. Regenerate with `dart run build_runner build --delete-conflicting-outputs`.
- **Error handling:** `poe_core` throws typed exceptions (for example a rate-limit exception, an API error exception, a parse exception). Blocs catch them and map them to explicit error states. Do not swallow exceptions silently. Do not let raw exceptions reach widgets.
- **Parser must fail soft.** Unknown item sections or unrecognized mod lines are recorded and skipped, not thrown. The game's item text changes between patches.
- **Logging:** use `package:logging` with proper levels. Log to console and to a rotating log file. In `poe_core`, only use `Logger`; the app layer attaches the console and file handlers. Never log secrets (session cookies, tokens).

## Testing

- **Tests are required for all `poe_core` logic**: parser, query builder, trade client, rate limiter, models.
- Parser tests are fixture-driven: each file in `test_data/items/` has an expected-output test, a golden file `test_data/parsed/<name>.json`. After an intended parser change, run `UPDATE_GOLDENS=true dart test test/src/features/item_parser` in `packages/poe_core` and review the golden diff before committing. `dart run tool/parse_fixtures.dart` lists every line the parser did not recognise across all fixtures. When a new item shape breaks the parser, add the item text as a fixture first, then fix the parser. Do not edit or delete existing fixtures except to correct them from a real in-game copy.
- Fixture file names: `<rarity or kind>_<what is notable>.txt`, no `'` or `%` (spell out `pct`).- Collecting fixtures: run the app with `--dart-define=SAVE_CAPTURES=true` (VS Code launch config "app: save captures to test_data/items"). In debug builds only, each Ctrl+D capture is saved unchanged to `test_data/items/new_<rarity>_<name>.txt`, skipping text that is already a fixture. Review and rename the `new_*` files before committing.
- Trade client tests use mocked HTTP responses (no live calls in tests).
- Run `poe_core` tests with plain `dart test`.
- Bloc tests (`bloc_test`) for each Bloc/Cubit that has non-trivial behavior.

## Trade API rules

The trade API is unofficial and undocumented. Treat third-party code and forum posts as hints, and verify against live responses captured from the trade website.

- Known endpoints (verify): `POST /api/trade2/search/poe2/{league}` and `GET /api/trade2/fetch/{hashes}?query={id}`. League list and stat/item data come from the trade `data` endpoints.
- Always send a descriptive `User-Agent`.
- **Respect rate limits.** Read the rate-limit headers from responses and drive the request queue from them. Do not hard-code delays as the only protection. Never retry in a tight loop.
- Cache stat/item data locally (drift) and refresh occasionally instead of fetching it on every search.
- Do not depend on users providing a session cookie (`POESESSID`) for the core price checker. Check whether anonymous requests are enough before adding any cookie-based feature.
- **Verified against the live site (2026-11-29):**
  - Anonymous search works: `POST /api/trade2/search/poe2/{league}` answered 200 with only our `User-Agent`, no cookie. The browser's Cloudflare check applies to the web page, not the API.
  - Request body shape: see `packages/poe_core/test/fixtures/trade_search/` (one request captured from the site itself, one builder request the site accepted). Response: `{id, complexity, result: [≤100 listing ids], total}`.
  - Rate limits come in headers per policy: search (`trade-search-request-limit`), for example `X-Rate-Limit-Ip: 5:10:60,15:60:300,30:300:1800,600:21600:3600` (requests:period s:lockout s), and fetch (`trade-fetch-request-limit`), `12:4:10,16:12:300,50:300:300,1000:21600:1800`; `X-Rate-Limit-Ip-State` has the current counts. `RateLimitInterceptor` (in `createTradeDio`) keeps one `RateLimiter` per policy, follows these headers and `Retry-After`, and fails fast with `TradeRateLimitedException` instead of waiting more than 5 s.
  - Fetch: `GET /api/trade2/fetch/{up to 10 ids}?query={search id}` works anonymously; each result has `listing.price {type, amount, currency}`, `listing.indexed` and `listing.account.online`. Seller names and stash details are not read or stored.
  - Item filters (from `/api/trade2/data/filters`): `type_filters.filters.quality` and `.ilvl` `{min, max}`, `equipment_filters.filters.rune_sockets` `{min, max}`, `misc_filters.filters.corrupted` `{option: "true"|"false"}`; a request with all of them was accepted (`accepted_request_item_filters.json`).
  - Stat values: a "reduced"/"less" roll is stored as a negative value of the "increased"/"more" stat; a range stat (`Adds # to #`) is compared by its average.
  - Standard has few listings; default searches to the current league.
  - Fractured and desecrated modifiers have their own stats (`fractured.stat_…`, `desecrated.stat_…`, same number as the explicit stat). A fractured modifier is also indexed as explicit: `fractured.stat_1050105434 ≥ 40` alone and together with `explicit.stat_1050105434 ≥ 40` both found 4651 listings (2026-11-29). Desecrated hit the 10 000 cap both ways, so it is assumed to work the same. The search form's Fractured/Desecrated toggle switches a filter between the two ids (`StatFilter.origin`).
  - Search page: `https://www.pathofexile.com/trade2/search/poe2/{league}/{search id}` (the format Exiled Exchange 2 opens). Scripted requests get a Cloudflare check, but the link opens the search in a browser (checked in game, 2026-11-29).
  - Listing status (`query.status.option`): `securable` (instant buyout, the site's default), `available`, `online`, `onlineleague` and `any` are all accepted anonymously (checked 2026-11-29); `online` and `onlineleague` return far fewer results. The user picks one in the settings (`ListingStatus`).

## License

- The project is **AGPL-3.0** (`LICENSE`), the same as the original Python StashOfExile2 it rebuilds. Porting code or data from the original is allowed.
- When adding third-party code or data files (for example from RePoE, Exiled Exchange 2, Path of Building PoE2), add an entry with its source and license to `THIRD_PARTY_NOTICES.txt` in the same change. Only use sources whose license is compatible with AGPL-3.0; ask if unsure.

## Game policy constraints

- Only use the clipboard and simulated keypresses to get item data. **Never read game memory, inject into the game process, or automate gameplay actions.**
- One action per keypress. Do not build anything that chains multiple game actions from a single input.
- Check GGG's current third-party tool policy before shipping any new feature that interacts with the game.

## Working agreement for Claude

- Before saying a task is done, run the analyzer (`dart analyze` / `flutter analyze`) and the relevant tests, and report the results. If something fails, say so instead of declaring success.
- Ask before adding any dependency.
- Prefer small, focused changes. Do not refactor unrelated code in the same change.
- When unsure about the game's item text format or trade API behavior, say so and ask for a real sample instead of guessing.

## Roadmap

0. Overlay spike: transparent, click-through, no-focus-steal window shown on a hotkey with clipboard item text. *(Done; tested in game.)*
1. Item parser in `poe_core`, with 30+ real fixtures. *(Done: `ItemTextParser` / `ParseItemText`, 95 fixtures with goldens. Not structured yet: slot-specific effects such as `Shields: …` on runes and idols are plain properties; flask and charm effect lines are kept as text.)*
2. Stat data cache and trade query builder. *(2a done: trade stats, items and leagues downloaded from `/api/trade2/data/*`, cached in SQLite, refreshed after 24 h, offline fallback to the cache. 2b done: `StatMatcher` maps modifier lines to trade stat ids and `BaseTypeResolver` finds an item's base or unique; 221 of 223 fixture modifier lines matched (99.1%), the 2 left have no trade stat. `dart run tool/match_fixtures.dart <copy of cache.db>` reports the coverage. 2c done: `BuildTradeQuery` turns a parsed item into a `TradeSearchQuery`, and `toSearchRequestDto` into the site's request body; `dart run tool/build_queries.dart <cache.db> [fixture]` prints them.)*
3. Trade client with rate limiting. *(Done: `SearchListings` / `TradeSearchRepositoryImpl` search, then fetch the cheapest listings; `dart run tool/price_fixture.dart <cache.db> <fixture> [league]` prices a fixture live.)*
4. Price checker MVP: hotkey -> price in the overlay. *(Done: Ctrl+D shows the item, "Searching…", then grouped prices and the listing count, with messages for non-items, missing trade data, no listings, rate limits and network errors. Ctrl+Alt+D opens the editable search form. Tested in game.)*
5. Daily-use polish: settings, league handling, mod-filter toggles, installer, auto-update. *(Installer done: tagged releases publish a zip and an Inno Setup installer, see Decided. Auto-update done, see Decided. Settings done: the tray's Settings… opens a panel (focus like the search form) with league, listing status, roll match and auto-hide; saved in `cache.db` and applied to the next price check. UI refreshed: shared theme in `app/lib/core/theme/app_theme.dart`, one `OverlayPanel` for every panel; dragging a panel's header moves the overlay window. The search form can search a fractured or desecrated modifier with or without its origin. A finished price check opens on the trade site (`tradeSearchPageUrl`, through `ShellExecute`); one run from the form can go back to the form with the edits kept.)*
6. More features (currency exchange, cheaper price paths like poe.ninja, crafting helpers).

## Decided

- **SDK floor:** Flutter 3.47.9 / Dart 3.13.7 (stable, the versions in use when the project started). Pin `environment.sdk: ^3.13.7` in every package.
- **Version control:** all code lives in git, including every future feature. Conventions (branching, commit message style) and CI are still to be settled.
- **Lints:** `very_good_analysis`, plus `strict-casts`, `strict-inference` and `strict-raw-types` in `analysis_options.yaml`.
- **Generated code is not committed.** `*.g.dart` and `*.freezed.dart` are in `.gitignore`; run `build_runner` after checkout.
- **Database:** drift lives entirely in `poe_core` (`core/database/cache_database.dart`). `sqlite3` 3.x bundles SQLite through build hooks (`sqlite3.dll` ships with the app; `dart test` works too), so no Flutter plugin is needed. The app only opens the file: `%LOCALAPPDATA%\StashOfExile2Dart\cache.db`. Bump `schemaVersion` and add an `onUpgrade` step for every schema change; cache tables may simply be rebuilt, but the `settings` table holds the user's settings and must be kept.
- **Item copy:** the overlay sends the game's advanced copy, **Ctrl+Alt+C**, so every capture carries modifier kinds, tiers, tags and roll ranges whatever the player's settings. The parser targets that format, and stays fail-soft for text without those headers.
- **Trade league:** a setting; until the user picks one, price checks search **Forbidden Rites** (`defaultTradeLeague` in `app/lib/core/config/trade_config.dart`).
- **Settings:** `AppSettings` (poe_core `settings` feature) is stored as one JSON document in the `settings` table; an unreadable document falls back to the defaults. `SettingsCubit` applies each change at once and saves it; `OverlayCubit` reads `PriceCheckPreferences` (mapped in the composition root) at each capture, so features do not import each other's presentation code.
- **Versioning and releases:** the app version is `version:` in `app/pubspec.yaml` (semver, starting at 0.1.0); `appVersion` in `app/lib/core/config/app_info.dart` must match it (a test checks), and the trade User-Agent (`tradeUserAgent`) is built from it. Pushing a tag `v<version>` runs `.github/workflows/release.yml` on a Windows runner: analyze, test, then `app/windows/installer/package.ps1` builds a portable zip and an Inno Setup installer (`app/windows/installer/stashofexile2.iss`, per-user install, fixed `AppId`: never change it) and `SHA256SUMS.txt`, and publishes all three as a GitHub Release whose notes start with the checksums. The workflow fails if the tag and the pubspec version differ. Builds are not code-signed. MSIX is not used for now.
- **Updates:** the `app_update` feature reads `GET https://api.github.com/repos/pseudo-cop/StashOfExile2/releases/latest` (anonymous, 60 requests an hour; checked live 2026-11-29: each asset carries `digest: "sha256:…"`). At startup (setting `checkForUpdates`, default on) and on "Check now" it compares the tag with `appVersion`; a newer release shows in the settings panel and as "Update to x.y.z…" in the tray. Nothing is downloaded without a click. Install downloads the `*-setup.exe` only from this repository's `releases/download/` links, checks its size and SHA-256 (no digest, no install), starts it with `/SILENT /SUPPRESSMSGBOXES /NORESTART /CLOSEAPPLICATIONS /SP-` and quits; the setup starts the new version (its `[Run]` entry runs after silent installs too). A copy not installed with the setup (no `unins000.exe` next to the exe: the portable zip, debug builds) opens the release page instead.
- **Dependency injection:** `get_it`. Registration happens in the composition root in `app/lib/core`; `poe_core` does not depend on `get_it`.

## Open decisions (not yet decided)

- Git branching and commit message conventions, and CI on pull requests (only the release workflow exists).
