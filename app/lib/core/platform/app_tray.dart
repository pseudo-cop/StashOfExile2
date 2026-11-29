import 'package:logging/logging.dart';
import 'package:tray_manager/tray_manager.dart';

/// The app's icon in the Windows notification area, with Settings and Quit.
///
/// The overlay has no window of its own, so the tray is how the user opens
/// the settings and ends the app.
class AppTray {
  /// Creates the tray. Call [show] to add the icon.
  new();

  static final _log = Logger('tray');

  TrayIcon? _icon;
  Menu? _menu;
  MenuItem? _updateItem;

  /// Adds the icon. [onSettings] runs when the user picks Settings, and
  /// [onQuit] when they pick Quit.
  void show({
    required void Function() onSettings,
    required void Function() onQuit,
  }) {
    final icon = TrayIcon.create();
    final menu = Menu.create();
    final settings = MenuItem.createWithLabelAndType(
      'Settings…',
      MenuItemType.normal,
    );
    final quit = MenuItem.createWithLabelAndType(
      'Quit Stash of Exile 2',
      MenuItemType.normal,
    );
    if (icon == null || menu == null || settings == null || quit == null) {
      _log.warning('Could not create the tray icon');
      return;
    }

    settings.addListener((event) {
      if (event is MenuItemClickedEvent) onSettings();
    });
    quit.addListener((event) {
      if (event is MenuItemClickedEvent) onQuit();
    });
    menu
      ..addItem(settings)
      ..addSeparator()
      ..addItem(quit);

    final image = ImageAsset.fromAsset('assets/tray_icon.ico');
    if (image == null) _log.warning('Could not load the tray icon image');
    icon
      ..icon = image
      ..setTooltip(
        'Stash of Exile 2 - Ctrl+D price check, Ctrl+Alt+D edit search',
      )
      ..setContextMenu(menu)
      // Right-click opens the menu natively...
      ..setContextMenuTrigger(ContextMenuTrigger.rightClicked)
      // ...but only once the icon has a listener: nativeapi starts handling
      // the icon's click messages when the first listener is added. Left
      // click opens the same menu.
      ..addListener((event) {
        if (event is TrayIconClickedEvent) icon.openContextMenu();
      })
      ..setVisible(true);
    _icon = icon;
    _menu = menu;
    _log.info('Tray icon shown');
  }

  /// Adds "Update to [version]…" at the top of the menu; [onClick] runs
  /// when it is picked. Shown once: later calls do nothing.
  void showUpdateAvailable(String version, {required void Function() onClick}) {
    final menu = _menu;
    if (menu == null || _updateItem != null) return;
    final item = MenuItem.createWithLabelAndType(
      'Update to $version\u2026',
      MenuItemType.normal,
    );
    if (item == null) return;
    item.addListener((event) {
      if (event is MenuItemClickedEvent) onClick();
    });
    menu
      ..insertItem(0, item)
      ..insertSeparator(1);
    _updateItem = item;
    _icon?.setTooltip('Stash of Exile 2 - version $version is available');
    _log.info('Tray offers the update to $version');
  }

  /// Removes the icon, so no stale icon is left in the notification area.
  void dispose() {
    _icon
      ?..setVisible(false)
      ..dispose();
    _menu?.dispose();
    _icon = null;
    _menu = null;
    _updateItem = null;
  }
}
