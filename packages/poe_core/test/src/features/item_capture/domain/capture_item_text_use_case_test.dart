import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

class _FakeItemTextSource implements ItemTextSource {
  new(this._result);

  final Future<String> Function() _result;
  int calls = 0;

  @override
  Future<String> copyItemText() {
    calls++;
    return _result();
  }
}

void main() {
  group(CaptureItemText, () {
    test('copies once and returns the text', () async {
      final source = _FakeItemTextSource(() async => 'Item Class: Rings');

      final text = await CaptureItemText(source)();

      expect(text, 'Item Class: Rings');
      expect(source.calls, 1);
    });

    test('normalizes CRLF line endings and trims whitespace', () async {
      final source = _FakeItemTextSource(
        () async => '\r\nItem Class: Rings\r\nRarity: Rare\r\n  ',
      );

      expect(
        await CaptureItemText(source)(),
        'Item Class: Rings\nRarity: Rare',
      );
    });

    test('throws noText when only whitespace was copied', () {
      final source = _FakeItemTextSource(() async => ' \r\n ');

      expect(
        CaptureItemText(source).call,
        throwsA(
          isA<ItemCaptureException>().having(
            (e) => e.reason,
            'reason',
            ItemCaptureFailure.noText,
          ),
        ),
      );
    });

    test('passes source failures through unchanged', () {
      const failure = ItemCaptureException(
        ItemCaptureFailure.nothingCopied,
        'timed out',
      );
      final source = _FakeItemTextSource(() async => throw failure);

      expect(CaptureItemText(source).call, throwsA(same(failure)));
    });
  });
}
