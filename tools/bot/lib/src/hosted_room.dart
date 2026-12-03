import 'dart:async';
import 'dart:math';

import 'package:game_dummy/game_dummy.dart';
import 'package:game_joker/game_joker.dart';
import 'package:game_core/game_core.dart';
import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:transport_core/transport_core.dart';
import 'package:transport_websocket/transport_websocket.dart';

import 'bot_player.dart';
import 'stats.dart';

/// Thrown when a lobby or game step the director expects to succeed does not.
class DirectorStepFailed implements Exception {
  DirectorStepFailed(this.step, this.detail);
  final String step;
  final String detail;
  @override
  String toString() => 'DirectorStepFailed($step): $detail';
}

/// Games bundled with the bot. Same set as apps/mobile providers.
GameRegistry defaultRegistry() =>
    GameRegistry([JokerGameModule(), CountdownGameModule()]);

/// Drops one guest's socket once it has had [afterAcceptedMoves] accepted
/// moves in the first game. Used by the reconnect test and `sim --kill`.
class KillPlan {
  const KillPlan({required this.guestIndex, required this.afterAcceptedMoves});
  final int guestIndex;
  final int afterAcceptedMoves;
}

/// Timing used by tests and sim. Short enough to keep runs fast, same shape as
/// the defaults in RoomTimings.
RoomTimings fastTimings() => const RoomTimings(
      heartbeatInterval: Duration(milliseconds: 400),
      heartbeatTimeout: Duration(seconds: 3),
      tickInterval: Duration(milliseconds: 100),
      handshakeTimeout: Duration(seconds: 3),
      commandTimeout: Duration(seconds: 3),
      reconnectBackoffMin: Duration(milliseconds: 100),
      reconnectBackoffMax: Duration(milliseconds: 400),
    );

/// A RoomHost on a real LAN WebSocket transport, the host's own loopback bot,
/// and the guest bots. Drives lobby -> seating -> game -> result -> lobby.
class HostedRoom {
  HostedRoom._({
    required this.host,
    required this.timings,
    required this.recorder,
    required this.counters,
    required this.log,
    required Random random,
  })  : _random = random;

  final RoomHost host;
  final RoomTimings timings;
  final LatencyRecorder recorder;
  final BotCounters counters;
  final void Function(String line)? log;
  final Random _random;
  final List<BotPlayer> guests = [];
  BotPlayer? hostBot;
  Timer? _hostTimer;

  /// Starts the RoomHost. Its tick timer runs at [RoomTimings.tickInterval].
  static Future<HostedRoom> open({
    required int maxPlayers,
    HostConfig config = const HostConfig(),
    RoomTimings timings = const RoomTimings(),
    LatencyRecorder? recorder,
    BotCounters? counters,
    Random? random,
    void Function(String line)? log,
  }) async {
    final host = RoomHost(
      transport: LanWebSocketHostTransport(),
      registry: defaultRegistry(),
      maxPlayers: maxPlayers,
      timings: timings,
    );
    await host.start(config);
    final room = HostedRoom._(
      host: host,
      timings: timings,
      recorder: recorder ?? LatencyRecorder(),
      counters: counters ?? BotCounters(),
      log: log,
      random: random ?? Random(),
    );
    room._hostTimer = Timer.periodic(timings.tickInterval, (_) => host.tick());
    return room;
  }

  /// The invite as a LAN guest would see it.
  RoomInvite get invite => host.invite;

  /// The host's own player joins through loopback with hostSecret (ADR-0003).
  Future<BotPlayer> joinHost(String name) async {
    final inv = host.invite;
    final loop = RoomInvite(
      protocolVersion: inv.protocolVersion,
      roomId: inv.roomId,
      hosts: const ['127.0.0.1'],
      port: inv.port,
      joinToken: inv.joinToken,
      maxPlayers: inv.maxPlayers,
      secure: inv.secure,
      certFingerprint: inv.certFingerprint,
    );
    final bot = _newBot(name);
    await bot.join(loop, hostSecret: host.hostSecret);
    hostBot = bot;
    return bot;
  }

  /// Joins a guest over a real socket. [invite] is the parsed invite string.
  Future<BotPlayer> joinGuest(RoomInvite invite, String name) async {
    final bot = _newBot(name);
    await bot.join(invite);
    guests.add(bot);
    return bot;
  }

  BotPlayer _newBot(String name) => BotPlayer(
        name: name,
        transport: LanWebSocketClientTransport(),
        timings: timings,
        recorder: recorder,
        counters: counters,
        random: Random(_random.nextInt(1 << 31)),
        log: log,
      );

  List<BotPlayer> get allBots => [if (hostBot != null) hostBot!, ...guests];

  /// Waits until [cond] is true or [timeout] passes.
  static Future<void> waitFor(
    bool Function() cond, {
    required String what,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final end = DateTime.now().add(timeout);
    while (!cond()) {
      if (DateTime.now().isAfter(end)) {
        throw DirectorStepFailed('wait', 'timed out waiting for $what');
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  static void _expectOk(CommandResult r, String step) {
    if (!r.succeeded) {
      throw DirectorStepFailed(
        step,
        '${r.errorCode?.wire ?? r.status.name}: ${r.message}',
      );
    }
  }

  /// Plays [games] full games back to back in this room. Each game is
  /// ready -> select -> seat (join order) -> confirm -> start -> play ->
  /// ACK -> returnToLobby. Returns the number of games whose final snapshots
  /// matched the host.
  Future<GameRunResult> playGames({
    required String gameId,
    required int games,
    required int expectedPlayers,
    KillPlan? kill,
    Duration gameTimeout = const Duration(minutes: 10),
    Duration lobbyTimeout = const Duration(seconds: 60),
  }) async {
    final hb = hostBot;
    if (hb == null) throw StateError('host has not joined');
    var matched = 0;
    final mismatches = <String>[];
    var kills = 0;
    var ko = kill;

    await waitFor(
      () => host.snapshot.players.length == expectedPlayers,
      what: '$expectedPlayers players in the lobby',
    );

    for (var g = 1; g <= games; g++) {
      final everyone = allBots; // in-process bots; remote guests drive themselves
      // Lobby: in-process bots ready up. Remote guests (autoLobby) ready up on their own.
      for (final b in everyone) {
        if (!b.autoLobby) {
          _expectOk(await b.client.setReady(true), 'setReady');
        }
      }
      await waitFor(
        () => host.snapshot.players.every((p) => p.ready),
        what: 'all players ready',
        timeout: lobbyTimeout,
      );
      _expectOk(await hb.client.selectGame(gameId), 'selectGame');
      _expectOk(await hb.client.startSeatAssignment(), 'startSeatAssignment');
      // Each seat is claimed by its own client (claimSeat is self-only). Remote
      // guests do this via autoLobby. Then the host reorders to join order.
      for (final b in everyone) {
        if (!b.autoLobby) {
          _expectOk(await b.client.claimSeat(), 'claimSeat');
        }
      }
      final playerCount = host.snapshot.players.length;
      await waitFor(
        () => host.snapshot.seating.order.length == playerCount,
        what: 'all $playerCount seats claimed',
        timeout: lobbyTimeout,
      );
      final joinOrder = [for (final p in host.snapshot.players) p.playerId];
      _expectOk(await hb.client.reorderSeats(joinOrder), 'reorderSeats');
      _expectOk(await hb.client.confirmSeats(), 'confirmSeats');
      _expectOk(await hb.client.startGame(), 'startGame');

      // Play. Bots act from state events and the tick timer.
      final watcher = Timer.periodic(const Duration(milliseconds: 50), (_) {
        final k = ko;
        if (k == null || kills > 0) return;
        final guest = guests.length > k.guestIndex ? guests[k.guestIndex] : null;
        if (guest == null) return;
        if (guest.counters.movesAccepted >= k.afterAcceptedMoves) {
          kills++;
          log?.call('[kill] dropping socket of ${guest.name}');
          unawaited(guest.dropLink());
        }
      });
      try {
        await waitFor(
          () => host.snapshot.phase == RoomPhase.result,
          what: 'game $g result',
          timeout: gameTimeout,
        );
      } finally {
        watcher.cancel();
      }
      ko = null; // kill plan applies to the first game only

      for (final b in everyone) {
        await b.acknowledgeResult(gameId);
      }
      _expectOk(await hb.client.returnToLobby(), 'returnToLobby');
      await _settle(everyone);
      final mismatch = _compareSnapshots(everyone);
      if (mismatch == null) {
        matched++;
      } else {
        mismatches.add('game $g: $mismatch');
      }
    }
    return GameRunResult(
      gamesPlayed: games,
      snapshotsMatched: matched,
      mismatches: mismatches,
      kills: kills,
    );
  }

  /// Waits until every client has caught up with the host's stateVersion.
  Future<void> _settle(List<BotPlayer> bots) async {
    await waitFor(
      () => bots.every((b) => b.client.current.stateVersion == host.stateVersion),
      what: 'clients to reach stateVersion ${host.stateVersion}',
      timeout: const Duration(seconds: 15),
    );
  }

  /// Null when every client's public snapshot equals the host's.
  String? _compareSnapshots(List<BotPlayer> bots) {
    final want = canonicalJson(host.snapshot.toJson());
    for (final b in bots) {
      final got = b.room;
      if (got == null) return '${b.name} has no snapshot';
      if (canonicalJson(got.toJson()) != want) {
        return '${b.name} snapshot differs from host';
      }
    }
    return null;
  }

  /// Disposes bots, then the host (which closes the room).
  Future<void> dispose() async {
    _hostTimer?.cancel();
    for (final b in allBots) {
      await b.dispose();
    }
    await host.dispose();
  }
}

class GameRunResult {
  const GameRunResult({
    required this.gamesPlayed,
    required this.snapshotsMatched,
    required this.mismatches,
    required this.kills,
  });

  final int gamesPlayed;
  final int snapshotsMatched;
  final List<String> mismatches;
  final int kills;
}
