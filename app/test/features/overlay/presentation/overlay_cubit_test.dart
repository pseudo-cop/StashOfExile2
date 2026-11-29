import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';

import '../../../helpers/fakes.dart';

void main() {
  group(OverlayCubit, () {
    late FakeItemTextSource source;
    late FakeOverlayWindow window;

    setUp(() {
      source = FakeItemTextSource();
      window = FakeOverlayWindow();
    });

    OverlayCubit build({Duration autoHide = const Duration(seconds: 10)}) =>
        OverlayCubit(
          captureItemText: CaptureItemText(source),
          window: window,
          autoHide: autoHide,
        );

    test('starts hidden', () {
      expect(build().state, const OverlayHidden());
    });

    blocTest<OverlayCubit, OverlayViewState>(
      'shows the captured item text near the cursor',
      build: build,
      act: (cubit) => cubit.captureItem(),
      expect: () => const [
        OverlayCapturing(),
        OverlayShowingItem('Item Class: Rings'),
      ],
      verify: (_) => expect(window.shown, 1),
    );

    blocTest<OverlayCubit, OverlayViewState>(
      'shows a message when nothing was copied',
      setUp: () => source.next = () async => throw const ItemCaptureException(
        .nothingCopied,
        'timed out',
      ),
      build: build,
      act: (cubit) => cubit.captureItem(),
      expect: () => [
        const OverlayCapturing(),
        isA<OverlayFailure>().having(
          (state) => state.message,
          'message',
          contains('Nothing was copied'),
        ),
      ],
      verify: (_) => expect(window.shown, 1),
    );

    blocTest<OverlayCubit, OverlayViewState>(
      'ignores a second press while a capture is running',
      build: build,
      act: (cubit) => Future.wait([cubit.captureItem(), cubit.captureItem()]),
      expect: () => const [
        OverlayCapturing(),
        OverlayShowingItem('Item Class: Rings'),
      ],
      verify: (_) => expect(window.shown, 1),
    );

    blocTest<OverlayCubit, OverlayViewState>(
      'hides itself after autoHide',
      build: () => build(autoHide: const Duration(milliseconds: 10)),
      act: (cubit) => cubit.captureItem(),
      wait: const Duration(milliseconds: 50),
      expect: () => const [
        OverlayCapturing(),
        OverlayShowingItem('Item Class: Rings'),
        OverlayHidden(),
      ],
      verify: (_) => expect(window.hidden, 1),
    );
  });
}
