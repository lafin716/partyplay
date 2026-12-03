import 'package:flutter_test/flutter_test.dart';
import 'package:partyplay/app/room/room_controller.dart';
import 'package:partyplay/app/router/redirect.dart';
import 'package:partyplay/app/router/routes.dart';
import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';

RoomViewState _active(RoomPhase? phase) => RoomViewState(
      stage: RoomStage.active,
      client: RoomClientState(
        status: ConnectionStatus.connected,
        roomId: 'r1',
        playerId: 'p1',
        room: phase == null
            ? null
            : RoomSnapshot(
                roomId: 'r1',
                hostPlayerId: 'p1',
                maxPlayers: 8,
                phase: phase,
                players: const [],
              ),
      ),
    );

String? _go(String location, RoomViewState room, {bool hasProfile = true}) =>
    roomRedirect(location: location, room: room, hasProfile: hasProfile);

void main() {
  group('not in a room', () {
    const none = RoomViewState();

    test('room pages and end screens bounce to home', () {
      for (final loc in [Routes.lobby, Routes.game, Routes.ended, Routes.failed]) {
        expect(_go(loc, none), Routes.home, reason: loc);
      }
    });

    test('home, settings, profile stay', () {
      for (final loc in [Routes.home, Routes.settings, Routes.profile]) {
        expect(_go(loc, none), isNull, reason: loc);
      }
    });

    test('create/scan without a profile go to profile first, then back', () {
      expect(_go(Routes.create, none, hasProfile: false),
          '${Routes.profile}?next=${Uri.encodeComponent(Routes.create)}');
      expect(_go(Routes.scan, none, hasProfile: false),
          '${Routes.profile}?next=${Uri.encodeComponent(Routes.scan)}');
      expect(_go(Routes.create, none), isNull);
    });
  });

  test('transient stages pin their own screen', () {
    expect(_go(Routes.home, const RoomViewState(stage: RoomStage.creating)),
        Routes.create);
    expect(_go(Routes.home, const RoomViewState(stage: RoomStage.joining)),
        Routes.scan);
    expect(_go(Routes.scan, const RoomViewState(stage: RoomStage.resuming)),
        Routes.home);
    expect(_go(Routes.lobby, const RoomViewState(stage: RoomStage.ended)),
        Routes.ended);
    expect(_go(Routes.home, const RoomViewState(stage: RoomStage.failed)),
        Routes.failed);
    expect(_go(Routes.ended, const RoomViewState(stage: RoomStage.ended)),
        isNull);
  });

  group('active room follows the host phase', () {
    test('game and result phases move every device', () {
      expect(_go(Routes.lobby, _active(RoomPhase.inGame)), Routes.game);
      expect(_go(Routes.game, _active(RoomPhase.inGame)), isNull);
      expect(_go(Routes.game, _active(RoomPhase.result)), Routes.result);
      expect(_go(Routes.games, _active(RoomPhase.seating)), Routes.seats);
    });

    test('lobby phase: free movement between lobby pages', () {
      final s = _active(RoomPhase.lobby);
      for (final loc in [
        Routes.lobby,
        Routes.seats,
        Routes.games,
        Routes.ready,
        Routes.rules('joker'),
      ]) {
        expect(_go(loc, s), isNull, reason: loc);
      }
    });

    test('lobby phase: leaving game/result or non-room pages returns to lobby',
        () {
      final s = _active(RoomPhase.lobby);
      expect(_go(Routes.game, s), Routes.lobby);
      expect(_go(Routes.result, s), Routes.lobby);
      expect(_go(Routes.home, s), Routes.lobby);
    });

    test('no snapshot yet: stay on lobby pages, otherwise lobby', () {
      expect(_go(Routes.games, _active(null)), isNull);
      expect(_go(Routes.home, _active(null)), Routes.lobby);
    });
  });
}
