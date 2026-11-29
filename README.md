# StashOfExile2 (Dart rebuild)

A Windows desktop companion and overlay for **Path of Exile 2**, rebuilt in Dart and Flutter.

> **Status: early development (0.1.0).** The price check overlay works; everything else from the original app is still to come. For the full app, use the current [StashOfExile2](https://github.com/StashOfExile/StashOfExile2) release.

## Install

Download the latest version from [Releases](https://github.com/pseudo-cop/StashOfExile2/releases):

- **`StashOfExile2-<version>-setup.exe`**: the installer. It installs for your Windows user only (no administrator rights), adds a Start menu entry and an uninstaller.
- **`StashOfExile2-<version>-windows-x64.zip`**: the portable version. Unzip it anywhere and run `stashofexile2.exe`.

Each release lists the files' SHA-256 checksums in its notes and in `SHA256SUMS.txt`. To check a download, run `Get-FileHash .\StashOfExile2-<version>-setup.exe` in PowerShell and compare the result.

The builds are not code-signed yet, so Windows SmartScreen may warn the first time: choose **More info**, then **Run anyway**.

**Updates:** from 0.2.0 on, the app checks for a new version when it starts (you can turn this off in Settings). When one is out, the tray menu shows **Update to x.y.z…** and the settings show an **Install** button: the app downloads the installer, checks it against the release's SHA-256, closes and installs it, and starts again. Nothing is downloaded until you click. The portable version opens the download page instead.

Using it: run Path of Exile 2 in windowed fullscreen, hover an item and press **Ctrl+D** for its prices, or **Ctrl+Alt+D** to adjust the search before it runs. The app lives in the notification area (tray): its menu has **Settings…** (league, which listings to include, how closely modifier rolls must match, how long prices stay up) and **Quit**. Logs and the trade data cache are in `%LOCALAPPDATA%\StashOfExile2Dart`.

## What this is

[StashOfExile2](https://github.com/StashOfExile/StashOfExile2) is an existing Python app for Path of Exile 2: price checks, bulk pricing, exchange rates, helpers over the game, league planning and a searchable copy of the game's data. This repository rebuilds it from the ground up in Dart, with a cleaner architecture, a tested core library and a Flutter UI.

The rebuild starts with a few features and adds the rest of the original app over time.

### First features

1. **Price check overlay.** Hover an item in game, press a hotkey, and see trade prices in an overlay that never takes focus from the game.
2. **Exchange rates.** Currency rates and a converter.
3. **Cheaper price paths.** Use poe.ninja data where it is enough, instead of a trade search.
4. **Crafting helpers.**

### Later, from the original app

- Bulk pricing, favorites and market insights
- Mod Lab: rating mods by base
- Stash wealth and stash search (regex) strings
- League tools: League Plan, Map Profit, Farming Strategies, Calendar, Patch Notes
- Codex: Game Search, Map Library
- Overlay helpers: session timer, notes, Ritual, Expedition, Breach, Campaign helper, trade whispers and more

The [roadmap](CLAUDE.md#roadmap) has the order of work.

## Game policy

The rebuild keeps the original app's strict reading of GGG's third-party tool policy:

- Item data comes only from the clipboard, after the game's own item copy, triggered by one key press.
- One key press is one action. Nothing chains game actions or plays the game for you.
- The app never reads game memory, injects into the game process, or changes the game client.
- Trade site requests respect its rate limits and send a descriptive User-Agent.

## Requirements

- Windows 10 or 11
- Path of Exile 2 in **windowed fullscreen** (borderless). Exclusive fullscreen hides overlays.
- For development: Flutter 3.47.9 or newer (Dart 3.13.7 or newer), and Visual Studio with the "Desktop development with C++" workload

## Repository layout

This is a [Dart workspace](https://dart.dev/tools/pub/workspaces):

| Path | Contents |
|---|---|
| `packages/poe_core/` | Pure Dart core: item parser, trade query builder, trade client, rate limiter, models. No Flutter. |
| `app/` | Flutter Windows app: overlay window, hotkeys, clipboard, UI. |
| `test_data/items/` | Real in-game item texts, used as parser test fixtures. |

## Development

From the repository root:

```sh
flutter pub get                 # resolve the whole workspace
dart analyze app packages/poe_core
```

Run the app:

```sh
cd app
flutter run -d windows
```

Tests:

```sh
cd packages/poe_core && dart test
cd app && flutter test
```

The running app has a tray icon; right-click it and choose **Quit** to stop the app.

### Collecting item fixtures

The parser is tested against real item texts in `test_data/items/`. To collect them, run the app with capture saving on:

```sh
cd app
flutter run -d windows --dart-define=SAVE_CAPTURES=true
```

or pick the **app: save captures to test_data/items** launch configuration in VS Code. In game, hover an item and press **Ctrl+D**: the text is saved unchanged as `test_data/items/new_<rarity>_<name>.txt` (items that are already saved are skipped). Rename the `new_*` files to describe what is notable about each item, then commit them. Capture saving only works in debug builds.

Generated code (`*.g.dart`, `*.freezed.dart`) is not committed. After checkout, or after changing a model, run this in the package that holds the models:

```sh
dart run build_runner build --delete-conflicting-outputs
```

### Releasing

The version lives in `app/pubspec.yaml` (`version: 0.1.0+1`). To publish a release:

1. Raise the version in `app/pubspec.yaml` and `appVersion` in `app/lib/core/config/app_info.dart` (a test checks they match), and merge that to `main`.
2. Tag `main` and push the tag:

   ```sh
   git tag v0.1.0
   git push origin v0.1.0
   ```

The [Release workflow](.github/workflows/release.yml) then analyzes, tests, builds the zip and the installer, and publishes a GitHub Release with both and `SHA256SUMS.txt`; the notes start with the checksums, followed by the merged pull requests. The tag must match the pubspec version. To build the packages locally (needs [Inno Setup 6](https://jrsoftware.org/isinfo.php) for the installer; `-SkipInstaller` makes only the zip):

```powershell
./app/windows/installer/package.ps1
```

They are written to `dist/`.

Project rules, architecture and the roadmap are in [CLAUDE.md](CLAUDE.md).

## License

The code is free software under the **GNU Affero General Public License v3.0** ([LICENSE](LICENSE)), the same license as the original [StashOfExile2](https://github.com/StashOfExile/StashOfExile2). You can use, change and share it. Anything made from it must stay under the same license, with its source, including a changed version that people use over a network.

Third-party code and data keep their own licenses, listed in [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt). Game data belongs to Grinding Gear Games and isn't covered by this license.

This product isn't affiliated with or endorsed by Grinding Gear Games in any way. Path of Exile 2 is a trademark of Grinding Gear Games.
