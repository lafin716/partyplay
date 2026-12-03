import 'dart:async';

/// Runs async tasks strictly one after another (FIFO). Used by RoomHost so
/// every inbound message, tick and admin action sees a consistent state.
class CommandQueue {
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() task) {
    final result = _tail.then((_) => task());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  /// Completes when everything enqueued so far has finished.
  Future<void> get idle => _tail;
}
