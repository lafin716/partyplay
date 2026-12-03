import 'package:game_joker_ui/game_joker_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// Recording feedback double. Extends the abstract class so only the
/// observable calls need overriding.
class RecordingFeedback extends FeedbackService {
  RecordingFeedback();

  final List<Sfx> sounds = [];
  final List<Haptic> haptics = [];
  bool _sound = true;
  bool _haptic = true;

  @override
  bool get soundEnabled => _sound;
  @override
  set soundEnabled(bool value) => _sound = value;
  @override
  bool get hapticsEnabled => _haptic;
  @override
  set hapticsEnabled(bool value) => _haptic = value;

  @override
  Future<void> play(Sfx sfx) async => sounds.add(sfx);

  @override
  Future<void> haptic(Haptic h) async => haptics.add(h);
}

/// Public view with [n] seats (seat i has id `p$i`, nickname `Player$i`).
Map<String, dynamic> publicMap({
  int n = 3,
  String? current = 'p0',
  String? target = 'p1',
  String phase = 'PLAYING',
  List<Map<String, dynamic>> pairs = const [],
  String? loser,
  List<String> ranking = const [],
  String Function(int)? nickname,
}) {
  return {
    'gameId': 'joker',
    'turnId': 't1',
    'phase': phase,
    'currentPlayerId': current,
    'targetPlayerId': target,
    'players': [
      for (var i = 0; i < n; i++)
        {
          'playerId': 'p$i',
          'seatIndex': i,
          'nickname': nickname?.call(i) ?? 'Player$i',
          'cardCount': 5 - (i % 3),
          'finished': false,
          'finishRank': null,
        },
    ],
    'removedPairs': pairs,
    'finishOrder': <String>[],
    'loserId': loser,
    'ranking': ranking,
    'acks': <String>[],
    'rules': <String, dynamic>{},
  };
}

Map<String, dynamic> privateMap({
  String me = 'p0',
  bool drawer = false,
  List<String> handles = const [],
  List<Map<String, dynamic>>? hand,
}) {
  return {
    'playerId': me,
    'hand': hand ??
        [
          {'rank': 2, 'suit': 'spades', 'joker': false},
          {'rank': null, 'suit': null, 'joker': true},
          {'rank': 12, 'suit': 'hearts', 'joker': false},
        ],
    'isCurrentDrawer': drawer,
    'targetHandles': drawer ? handles : <String>[],
  };
}

JokerUiEvent turnStarted(String id, {required String current}) =>
    JokerUiEvent(
      eventId: id,
      type: JokerEventType.turnStarted,
      publicData: {
        'turnId': 't$id',
        'currentPlayerId': current,
        'targetPlayerId': 'p1',
      },
    );
