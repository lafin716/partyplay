import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partyplay/app/providers.dart';
import 'package:partyplay/app/room/room_controller.dart';
import 'package:partyplay/app/services/credential_store.dart';
import 'package:partyplay/features/create/create_room_screen.dart';
import 'package:partyplay/features/ended/ended_screen.dart';
import 'package:partyplay/features/ended/failed_screen.dart';
import 'package:partyplay/features/games/game_select_screen.dart';
import 'package:partyplay/features/games/rules_screen.dart';
import 'package:partyplay/features/home/home_screen.dart';
import 'package:partyplay/features/lobby/lobby_screen.dart';
import 'package:partyplay/features/profile/profile_screen.dart';
import 'package:partyplay/features/ready/ready_screen.dart';
import 'package:partyplay/features/scan/scan_screen.dart';
import 'package:partyplay/features/seats/seats_screen.dart';
import 'package:partyplay/features/settings/settings_screen.dart';
import 'package:partyplay/features/splash/splash_screen.dart';
import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ui_kit/ui_kit.dart';

import 'shot_helper.dart';

List<PlayerSummary> _players({bool ready = false, bool seated = false}) => [
      PlayerSummary(
          playerId: 'p1',
          nickname: '민수',
          avatarId: '1',
          isHost: true,
          ready: ready,
          seatIndex: seated ? 0 : null),
      PlayerSummary(
          playerId: 'p2',
          nickname: '지현',
          avatarId: '2',
          ready: ready,
          seatIndex: seated ? 1 : null),
      PlayerSummary(
          playerId: 'p3',
          nickname: '태오',
          avatarId: '3',
          ready: false,
          seatIndex: seated ? 2 : null),
    ];

RoomSnapshot _room({
  RoomPhase phase = RoomPhase.lobby,
  SeatingState seating = const SeatingState(),
  String? game,
  bool ready = false,
}) =>
    RoomSnapshot(
      roomId: 'r1',
      hostPlayerId: 'p1',
      maxPlayers: 8,
      phase: phase,
      players: _players(ready: ready, seated: seating.confirmed),
      seating: seating,
      selectedGameId: game,
    );

const _invite = RoomInvite(
  protocolVersion: 1,
  roomId: 'r1',
  hosts: ['192.168.0.10'],
  port: 41234,
  joinToken: 'tok_abcdefghijklmnop',
  maxPlayers: 8,
  secure: false,
);

RoomViewState _view(String viewer, RoomSnapshot room) => RoomViewState(
      stage: RoomStage.active,
      isHost: viewer == 'p1',
      invite: viewer == 'p1' ? _invite : null,
      client: RoomClientState(
        status: ConnectionStatus.connected,
        roomId: 'r1',
        playerId: viewer,
        isHost: viewer == 'p1',
        room: room,
      ),
    );

Future<List<Override>> _base(RoomViewState state) async {
  SharedPreferences.setMockInitialValues({
    'profile.nickname': '민수',
    'profile.avatar': 1,
  });
  final prefs = await SharedPreferences.getInstance();
  return [
    sharedPreferencesProvider.overrideWithValue(prefs),
    credentialStoreProvider.overrideWithValue(MemoryCredentialStore()),
    feedbackServiceProvider.overrideWithValue(SilentFeedbackService()),
    scanCameraEnabledProvider.overrideWithValue(false),
    roomControllerProvider.overrideWith(() => FakeRoomController(state)),
  ];
}

void main() {
  group('screenshots (rest)', skip: shotsEnabled ? false : 'set PP_SHOTS=1',
      () {
    Future<void> shot(WidgetTester t, String name, Widget w,
        [RoomViewState state = const RoomViewState()]) async {
      final o = await t.runAsync(() => _base(state));
      await shootScreen(t, name, w, overrides: o!);
    }

    testWidgets('splash', (t) => shot(t, 'splash', const SplashScreen()));
    testWidgets('home', (t) => shot(t, 'home', const HomeScreen()));
    testWidgets('profile', (t) => shot(t, 'profile', const ProfileScreen()));
    testWidgets('settings', (t) => shot(t, 'settings', const SettingsScreen()));
    testWidgets('create', (t) => shot(t, 'create', const CreateRoomScreen()));
    testWidgets('scan', (t) => shot(t, 'scan', const ScanScreen()));
    testWidgets(
        'ended',
        (t) => shot(
            t,
            'ended',
            const EndedScreen(),
            const RoomViewState(
                stage: RoomStage.ended, endReason: RoomEndReason.kicked)));
    testWidgets(
        'failed',
        (t) => shot(
            t,
            'failed',
            const FailedScreen(),
            const RoomViewState(
                stage: RoomStage.failed, error: ErrorCode.hostUnreachable)));

    testWidgets(
        'lobby_host',
        (t) =>
            shot(t, 'lobby_host', const LobbyScreen(), _view('p1', _room())));
    testWidgets(
        'lobby_guest',
        (t) => shot(t, 'lobby_guest', const LobbyScreen(),
            _view('p2', _room(game: 'joker'))));
    testWidgets(
        'seats_registering',
        (t) => shot(
            t,
            'seats_registering',
            const SeatsScreen(),
            _view(
                'p1',
                _room(
                    phase: RoomPhase.seating,
                    seating: const SeatingState(
                        active: true, order: ['p2', 'p1'])))));
    testWidgets(
        'seats_tap',
        (t) => shot(
            t,
            'seats_tap',
            const SeatsScreen(),
            _view(
                'p3',
                _room(
                    phase: RoomPhase.seating,
                    seating:
                        const SeatingState(active: true, order: ['p2'])))));
    testWidgets(
        'seats_confirmed',
        (t) => shot(
            t,
            'seats_confirmed',
            const SeatsScreen(),
            _view(
                'p1',
                _room(
                    seating: const SeatingState(
                        order: ['p1', 'p2', 'p3'], confirmed: true)))));
    testWidgets(
        'games',
        (t) => shot(t, 'games', const GameSelectScreen(),
            _view('p1', _room(game: 'joker'))));
    testWidgets(
        'rules',
        (t) => shot(t, 'rules', const RulesScreen(gameId: 'joker'),
            _view('p1', _room(game: 'joker'))));
    testWidgets(
        'ready',
        (t) => shot(
            t,
            'ready',
            const ReadyScreen(),
            _view(
                'p1',
                _room(
                    game: 'joker',
                    ready: true,
                    seating: const SeatingState(
                        order: ['p1', 'p2', 'p3'], confirmed: true)))));
  });
}
