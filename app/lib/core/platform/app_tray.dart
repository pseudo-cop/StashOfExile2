import 'package:logging/logging.dart';
import 'package:tray_manager/tray_manager.dart';

/// The app's icon in the Windows notification area, with a Quit menu.
///
/// The overlay has no window to close, so the tray is how the user ends the
/// app.
class AppTray {
  /// Creates the tray. Call [show] to add the icon.
  new();

  static final _log = Logger('tray');

  TrayIcon? _icon;
  Menu? _menu;

  /// Adds the icon. [onQuit] runs when the user picks Quit.
  void show({required void Function() onQuit}) {
    final icon = TrayIcon.create();
    final menu = Menu.create();
    final quit = MenuItem.createWithLabelAndType(
      'Quit Stash of Exile 2',
      MenuItemType.normal,
    );
    if (icon == null || menu == null || quit == null) {
      _log.warning('Could not create the tray icon');
      return;
    }

    quit.addListener((event) {
      if (event is MenuItemClickedEvent) onQuit();
    });
    menu.addItem(quit);

    final image = ImageAsset.fromAsset('assets/tray_icon.ico');
    if (image == null) _log.warning('Could not load the tray icon image');
    icon
      ..icon = image
      ..setTooltip('Stash of Exile 2 - Ctrl+D to price check')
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

  /// Removes the icon, so no stale icon is left in the notification area.
  void dispose() {
    _icon
      ?..setVisible(false)
      ..dispose();
    _menu?.dispose();
    _icon = null;
    _menu = null;
  }
}
