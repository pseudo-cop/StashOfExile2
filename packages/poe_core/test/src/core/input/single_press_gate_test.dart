import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

void main() {
  group(SinglePressGate, () {
    const poll = Duration(milliseconds: 5);
    late bool keyDown;
    late SinglePressGate gate;

    setUp(() {
      keyDown = true;
      gate = SinglePressGate(isKeyDown: () => keyDown, pollInterval: poll);
    });

    tearDown(() => gate.dispose());

    test('accepts the first key-down', () {
      expect(gate.tryPress(), isTrue);
      expect(gate.isHeld, isTrue);
    });

    test('rejects auto-repeats while the key is held', () async {
      gate.tryPress();
      await Future<void>.delayed(poll * 4);

      expect(gate.tryPress(), isFalse);
      expect(gate.tryPress(), isFalse);
    });

    test('accepts a new press after the key is released', () async {
      gate.tryPress();
      keyDown = false;
      await Future<void>.delayed(poll * 4);

      expect(gate.isHeld, isFalse);
      keyDown = true;
      expect(gate.tryPress(), isTrue);
    });

    test('dispose opens the gate', () {
      gate
        ..tryPress()
        ..dispose();

      expect(gate.isHeld, isFalse);
    });
  });
}
