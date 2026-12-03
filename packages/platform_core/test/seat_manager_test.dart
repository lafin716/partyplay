import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

void main() {
  late SeatManager seats;
  setUp(() {
    seats = SeatManager();
    seats.start(['a', 'b', 'c']);
  });

  test('claim appends seats in order and rejects duplicates and strangers', () {
    seats.claim('b');
    seats.claim('a');
    expect(seats.order, ['b', 'a']);
    expect(seats.seatOf('a'), 1);
    expect(() => seats.claim('a'),
        throwsA(isA<SeatingException>()
            .having((e) => e.code, 'code', ErrorCode.alreadySeated)));
    expect(() => seats.claim('zz'),
        throwsA(isA<SeatingException>()
            .having((e) => e.code, 'code', ErrorCode.notAllowed)));
  });

  test('claim outside an active seating is SEATING_NOT_ACTIVE', () {
    seats.invalidate();
    expect(() => seats.claim('a'),
        throwsA(isA<SeatingException>()
            .having((e) => e.code, 'code', ErrorCode.seatingNotActive)));
  });

  test('undo removes only the most recent seat; undo on empty fails', () {
    expect(() => seats.undo(), throwsA(isA<SeatingException>()));
    seats.claim('a');
    seats.claim('b');
    seats.undo();
    expect(seats.order, ['a']);
  });

  test('reset clears seats but keeps seating open', () {
    seats.claim('a');
    seats.reset();
    expect(seats.order, isEmpty);
    expect(seats.active, isTrue);
  });

  test('reorder requires a permutation of claimed seats', () {
    seats.claim('a');
    seats.claim('b');
    seats.reorder(['b', 'a']);
    expect(seats.order, ['b', 'a']);
    expect(() => seats.reorder(['a', 'c']),
        throwsA(isA<SeatingException>()
            .having((e) => e.code, 'code', ErrorCode.invalidSeatOrder)));
    expect(() => seats.reorder(['a', 'a']),
        throwsA(isA<SeatingException>()));
  });

  test('confirm requires every roster player seated exactly once', () {
    seats.claim('a');
    seats.claim('b');
    expect(() => seats.confirm(), throwsA(isA<SeatingException>()));
    seats.claim('c');
    seats.confirm();
    expect(seats.confirmed, isTrue);
    expect(seats.active, isFalse);
  });

  test('neighbours are circular: left is order[i+1], right is order[i-1]', () {
    seats.claim('a');
    seats.claim('b');
    seats.claim('c');
    expect(seats.leftOf('a'), 'b');
    expect(seats.leftOf('c'), 'a');
    expect(seats.rightOf('a'), 'c');
    expect(seats.rightOf('b'), 'a');
  });

  test('neighbour lookup skips ineligible players and returns null if none', () {
    seats.claim('a');
    seats.claim('b');
    seats.claim('c');
    expect(seats.leftOf('a', skip: (p) => p == 'b'), 'c');
    expect(seats.leftOf('a', skip: (p) => p != 'a'), isNull);
    expect(seats.leftOf('zz'), isNull);
  });

  test('invalidate drops seating and any confirmed order', () {
    seats.claim('a');
    seats.claim('b');
    seats.claim('c');
    seats.confirm();
    seats.invalidate();
    expect(seats.confirmed, isFalse);
    expect(seats.order, isEmpty);
  });
}
