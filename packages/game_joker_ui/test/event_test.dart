import 'package:flutter_test/flutter_test.dart';
import 'package:game_joker_ui/game_joker_ui.dart';

void main() {
  group('JokerUiEvent.fromWire', () {
    test('splits data.private off the public data', () {
      final e = JokerUiEvent.fromWire(
        eventId: 's-3',
        type: JokerEventType.cardTransferred,
        data: {
          'turnId': 't1',
          'drawerId': 'a',
          'targetId': 'b',
          'private': {'removedCardId': 'c1'},
        },
      );
      expect(e.publicData.containsKey('private'), isFalse);
      expect(e.publicData['drawerId'], 'a');
      expect(e.privateData, {'removedCardId': 'c1'});
    });

    test('no private block means privateData is null', () {
      final e = JokerUiEvent.fromWire(
        eventId: 's-4',
        type: JokerEventType.turnFinished,
        data: {'turnId': 't1'},
      );
      expect(e.privateData, isNull);
    });
  });

  group('JokerEventDeduper', () {
    test('claims an eventId once', () {
      final d = JokerEventDeduper();
      expect(d.claim('s-1'), isTrue);
      expect(d.claim('s-1'), isFalse);
      expect(d.contains('s-1'), isTrue);
      expect(d.claim('s-2'), isTrue);
    });

    test('evicts the oldest ids beyond capacity', () {
      final d = JokerEventDeduper(capacity: 2);
      d.claim('a');
      d.claim('b');
      d.claim('c');
      expect(d.contains('a'), isFalse);
      expect(d.contains('c'), isTrue);
    });
  });
}
