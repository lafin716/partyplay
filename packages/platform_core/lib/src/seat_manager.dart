import 'package:protocol/protocol.dart' show ErrorCode;

/// Thrown when a seating operation is not allowed in the current state.
class SeatingException implements Exception {
  const SeatingException(this.code, [this.message = '']);
  final ErrorCode code;
  final String message;
  @override
  String toString() => 'SeatingException(${code.wire}: $message)';
}

/// Physical seat assignment. Pure Dart, no IO.
///
/// [order] is the circular physical order: `order[i+1]` sits to the LEFT of
/// `order[i]`, and `order.last`'s left neighbour is `order.first`.
/// Seat index == position in [order].
class SeatManager {
  bool _active = false;
  bool _confirmed = false;
  List<String> _roster = const [];
  final List<String> _order = [];

  bool get active => _active;
  bool get confirmed => _confirmed;
  List<String> get order => List.unmodifiable(_order);

  /// Opens seating for [roster]. Clears any previous order.
  void start(Iterable<String> roster) {
    final list = roster.toList(growable: false);
    if (list.isEmpty) {
      throw const SeatingException(ErrorCode.invalidState, 'empty roster');
    }
    if (list.toSet().length != list.length) {
      throw const SeatingException(ErrorCode.invalidState, 'duplicate player');
    }
    _roster = list;
    _order.clear();
    _active = true;
    _confirmed = false;
  }

  /// Appends [playerId] to the circular order (claims the next seat).
  void claim(String playerId) {
    if (!_active) {
      throw const SeatingException(ErrorCode.seatingNotActive);
    }
    if (!_roster.contains(playerId)) {
      throw const SeatingException(ErrorCode.notAllowed, 'not in roster');
    }
    if (_order.contains(playerId)) {
      throw const SeatingException(ErrorCode.alreadySeated);
    }
    _order.add(playerId);
  }

  /// Removes the most recently claimed seat.
  void undo() {
    if (!_active || _order.isEmpty) {
      throw const SeatingException(ErrorCode.invalidState, 'nothing to undo');
    }
    _order.removeLast();
  }

  /// Clears all claimed seats but keeps seating open.
  void reset() {
    if (!_active) {
      throw const SeatingException(ErrorCode.seatingNotActive);
    }
    _order.clear();
  }

  /// Replaces the order with a permutation of the currently claimed seats.
  void reorder(List<String> newOrder) {
    if (!_active) {
      throw const SeatingException(ErrorCode.seatingNotActive);
    }
    final sameSet = newOrder.length == _order.length &&
        newOrder.toSet().length == newOrder.length &&
        newOrder.every(_order.contains);
    if (!sameSet) {
      throw const SeatingException(ErrorCode.invalidSeatOrder);
    }
    _order
      ..clear()
      ..addAll(newOrder);
  }

  /// Closes seating. Requires every roster player to hold exactly one seat.
  void confirm() {
    if (!_active) {
      throw const SeatingException(ErrorCode.seatingNotActive);
    }
    if (_order.length != _roster.length || _order.toSet().length != _roster.length) {
      throw const SeatingException(ErrorCode.invalidState, 'not everyone seated');
    }
    _active = false;
    _confirmed = true;
  }

  /// Drops seating entirely (join / leave / kick / grace expiry).
  void invalidate() {
    _active = false;
    _confirmed = false;
    _roster = const [];
    _order.clear();
  }

  int? seatOf(String playerId) {
    final i = _order.indexOf(playerId);
    return i < 0 ? null : i;
  }

  /// Player to the LEFT (order[i+1], circular). Players for which [skip]
  /// returns true are passed over. Null when no eligible neighbour exists.
  String? leftOf(String playerId, {bool Function(String)? skip}) =>
      _neighbour(playerId, 1, skip);

  /// Player to the RIGHT (order[i-1], circular), same skip semantics.
  String? rightOf(String playerId, {bool Function(String)? skip}) =>
      _neighbour(playerId, -1, skip);

  String? _neighbour(String playerId, int step, bool Function(String)? skip) {
    final i = _order.indexOf(playerId);
    if (i < 0) return null;
    final n = _order.length;
    for (var k = 1; k < n; k++) {
      final candidate = _order[((i + step * k) % n + n) % n];
      if (skip == null || !skip(candidate)) return candidate;
    }
    return null;
  }
}
