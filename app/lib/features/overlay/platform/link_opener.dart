import 'package:ffi/ffi.dart';
import 'package:logging/logging.dart';
import 'package:win32/win32.dart';

/// Opens web links in the user's browser. A platform service, so the
/// overlay cubit can be tested without starting a browser.
abstract interface class LinkOpener {
  /// Opens [url] in the default browser. Returns whether Windows accepted
  /// the request.
  bool open(Uri url);
}

/// [LinkOpener] through the Windows shell (`ShellExecute` with `open`),
/// which starts the default browser.
class ShellLinkOpener implements LinkOpener {
  /// Creates the opener.
  const new();

  static final _log = Logger('links');

  @override
  bool open(Uri url) {
    if (url.scheme != 'https') {
      _log.warning('Refused to open a non-https link: $url');
      return false;
    }
    return using((arena) {
      final result = ShellExecute(
        null,
        'open'.toPcwstr(allocator: arena),
        url.toString().toPcwstr(allocator: arena),
        null,
        null,
        SW_SHOWNORMAL,
      );
      // ShellExecute reports success with a value above 32.
      final ok = result.address > 32;
      if (!ok) _log.warning('Could not open $url (code ${result.address})');
      return ok;
    });
  }
}
