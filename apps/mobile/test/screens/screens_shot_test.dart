import 'package:flutter_test/flutter_test.dart';
import 'package:partyplay/app/room/room_controller.dart';
import 'package:partyplay/features/game/game_screen.dart';
import 'package:partyplay/features/result/result_screen.dart';
import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';

import 'shot_helper.dart';

// Fixture players. Ids are opaque strings, as on the wire.
const _players = [
  PlayerSummary(
    playerId: 'p1',
    nickname: '민수',
    avatarId: '1',
    isHost: true,
    ready: true,
    seatIndex: 0,
  ),
  PlayerSummary(
    playerId: 'p2',
    nickname: '지현',
    avatarId: '2',
    ready: true,
    seatIndex: 1,
  ),
  PlayerSummary(
    playerId: 'p3',
    nickname: '태오',
    avatarId: '3',
    ready: true,
    seatIndex: 2,
  ),
];

RoomSnapshot _room({
  RoomPhase phase = RoomPhase.inGame,
  GameSessionSummary? game,
  PauseInfo? pause,
  Map<String, dynamic>? lastResult,
}) =>
    RoomSnapshot(
      roomId: 'r1',
      hostPlayerId: 'p1',
      maxPlayers: 8,
      phase: phase,
      players: _players,
      selectedGameId: 'countdown',
      game: game,
      pause: pause,
      lastResult: lastResult,
      lastResultGameId: lastResult == null ? null : 'countdown',
    );

GameSessionSummary _countdown() => const GameSessionSummary(
      sessionId: 's1',
      gameId: 'countdown',
      gameVersion: 1,
      status: GameSessionStatus.running,
      publicState: {
        'turnId': 't1',
        'phase': 'turn',
        'currentPlayerId': 'p1',
        'counter': 12,
        'maxTake': 3,
        'turnNumber': 4,
        'loserId': null,
        'ranking': <String>[],
      },
    );

GameSessionSummary _joker({String current = 'p1', String target = 'p2'}) =>
    GameSessionSummary(
      sessionId: 's2',
      gameId: 'joker',
      gameVersion: 1,
      status: GameSessionStatus.running,
      publicState: {
        'gameId': 'joker',
        'turnId': 't7',
        'phase': 'PLAYING',
        'currentPlayerId': current,
        'targetPlayerId': target,
        'players': [
          for (final (i, p) in _players.indexed)
            {
              'playerId': p.playerId,
              'seatIndex': i,
              'nickname': p.nickname,
              'cardCount': [5, 6, 4][i],
              'finished': false,
              'finishRank': null,
            },
        ],
        'removedPairs': const [
          {'playerId': 'p2', 'rank': 7, 'suits': ['hearts', 'spades']},
          {'playerId': 'p1', 'rank': 9, 'suits': ['clubs', 'diamonds']},
        ],
        'finishOrder': const <String>[],
        'loserId': null,
        'ranking': const <String>[],
        'acks': const <String>[],
        'rules': const <String, dynamic>{},
      },
    );

Map<String, dynamic> _jokerHand(String me, {bool drawer = false}) => {
      'playerId': me,
      'hand': const [
        {'rank': 2, 'suit': 'spades', 'joker': false},
        {'rank': 5, 'suit': 'diamonds', 'joker': false},
        {'rank': null, 'suit': null, 'joker': true},
        {'rank': 12, 'suit': 'hearts', 'joker': false},
        {'rank': 1, 'suit': 'clubs', 'joker': false},
      ],
      'isCurrentDrawer': drawer,
      'targetHandles':
          drawer ? const ['h1', 'h2', 'h3', 'h4', 'h5', 'h6'] : const <String>[],
    };

RoomViewState _view({
  required String viewer,
  required RoomSnapshot room,
  Map<String, dynamic>? privateView,
}) =>
    RoomViewState(
      stage: RoomStage.active,
      isHost: viewer == 'p1',
      client: RoomClientState(
        status: ConnectionStatus.connected,
        roomId: 'r1',
        playerId: viewer,
        isHost: viewer == 'p1',
        room: room,
        privateView: privateView,
      ),
    );

void main() {
  group('screenshots', skip: shotsEnabled ? false : 'set PP_SHOTS=1', () {
    testWidgets('game_my_turn', (tester) async {
      final state = _view(
        viewer: 'p1',
        room: _room(game: _countdown()),
        privateView: const {
          'playerId': 'p1',
          'isCurrentPlayer': true,
          'allowedAmounts': [1, 2, 3],
        },
      );
      await shootScreen(tester, 'game_my_turn', const GameScreen(), overrides: [
        roomControllerProvider.overrideWith(() => FakeRoomController(state)),
      ]);
    });

    testWidgets('game_other_turn', (tester) async {
      final state = _view(
        viewer: 'p2',
        room: _room(game: _countdown()),
        privateView: const {
          'playerId': 'p2',
          'isCurrentPlayer': false,
          'allowedAmounts': <int>[],
        },
      );
      await shootScreen(tester, 'game_other_turn', const GameScreen(),
          overrides: [
            roomControllerProvider
                .overrideWith(() => FakeRoomController(state)),
          ]);
    });

    testWidgets('game_paused', (tester) async {
      final state = _view(
        viewer: 'p1',
        room: _room(
          game: _countdown(),
          pause: PauseInfo(
            reason: 'player_disconnected',
            waitingForPlayerIds: const ['p3'],
            graceDeadline: DateTime.now().millisecondsSinceEpoch + 30000,
          ),
        ),
        privateView: const {
          'playerId': 'p1',
          'isCurrentPlayer': true,
          'allowedAmounts': [1, 2, 3],
        },
      );
      await shootScreen(tester, 'game_paused', const GameScreen(), overrides: [
        roomControllerProvider.overrideWith(() => FakeRoomController(state)),
      ]);
    });

    testWidgets('joker_my_turn', (tester) async {
      final state = _view(
        viewer: 'p1',
        room: _room(game: _joker()),
        privateView: _jokerHand('p1', drawer: true),
      );
      await shootScreen(tester, 'joker_my_turn', const GameScreen(),
          overrides: [
            roomControllerProvider
                .overrideWith(() => FakeRoomController(state)),
          ]);
    });

    testWidgets('joker_watching', (tester) async {
      final state = _view(
        viewer: 'p3',
        room: _room(game: _joker()),
        privateView: _jokerHand('p3'),
      );
      await shootScreen(tester, 'joker_watching', const GameScreen(),
          overrides: [
            roomControllerProvider
                .overrideWith(() => FakeRoomController(state)),
          ]);
    });

    testWidgets('result', (tester) async {
      final state = _view(
        viewer: 'p1',
        room: _room(
          phase: RoomPhase.result,
          lastResult: const {
            'ranking': ['p1', 'p2', 'p3'],
            'losers': ['p3'],
            'summary': <String, dynamic>{},
          },
        ),
      );
      await shootScreen(tester, 'result', const ResultScreen(), overrides: [
        roomControllerProvider.overrideWith(() => FakeRoomController(state)),
      ]);
    });
  });
}
