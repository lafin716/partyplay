/// A GAME_EVENT as the UI consumes it. The app adapts the wire message into this
/// type; the widgets never touch the transport.
library;

/// Known event type names (game_joker wire values). Anything else is rendered
/// from the snapshot only.
abstract final class JokerEventType {
  static const String gameStarted = 'GAME_STARTED';
  static const String turnStarted = 'TURN_STARTED';
  static const String cardTransferred = 'CARD_TRANSFERRED';
  static const String pairRemoved = 'PAIR_REMOVED';
  static const String handShuffled = 'HAND_SHUFFLED';
  static const String turnFinished = 'TURN_FINISHED';
  static const String playerFinished = 'PLAYER_FINISHED';
  static const String gameFinished = 'GAME_FINISHED';
}

/// One stamped event. [eventId] is `<sessionId>-<n>` and is the dedupe key.
/// [privateData] is the `data.private` part, present only in the copy sent to
/// the entitled player (e.g. the drawn card for the drawer, `removedCardId` for
/// the target).
class JokerUiEvent {
  const JokerUiEvent({
    required this.eventId,
    required this.type,
    this.publicData = const {},
    this.privateData,
  });

  final String eventId;
  final String type;
  final Map<String, dynamic> publicData;
  final Map<String, dynamic>? privateData;

  /// Builds from the wire `data` object, which may carry `private`.
  factory JokerUiEvent.fromWire({
    required String eventId,
    required String type,
    required Map<String, dynamic> data,
  }) {
    final rawPrivate = data['private'];
    final publicData = Map<String, dynamic>.of(data)..remove('private');
    return JokerUiEvent(
      eventId: eventId,
      type: type,
      publicData: Map.unmodifiable(publicData),
      privateData: rawPrivate is Map
          ? Map<String, dynamic>.from(rawPrivate)
          : null,
    );
  }

  @override
  String toString() => 'JokerUiEvent($eventId, $type)';
}
