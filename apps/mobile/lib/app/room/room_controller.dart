import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:transport_nearby/transport_nearby.dart';

import '../providers.dart';
import 'error_mapping.dart';
import 'nearby_channel.dart';
import 'room_network.dart';

/// Where the device is in the room lifecycle (UI-level, not wire-level).
enum RoomStage {
  /// Not in a room.
  none,
  creating,
  joining,

  /// Restoring a saved seat after an app restart.
  resuming,

  /// In a room; see [RoomViewState.client] for connection + room snapshot.
  active,

  /// The room is over for this device (closed by host, kicked, host lost).
  ended,

  /// Create/join/resume failed; see [RoomViewState.error].
  failed,
}

/// Why the room ended for this device.
enum RoomEndReason { left, closedByHost, kicked, hostLost, expired }

class RoomViewState {
  const RoomViewState({
    this.stage = RoomStage.none,
    this.client = const RoomClientState(),
    this.invite,
    this.isHost = false,
    this.error,
    this.endReason,
  });

  final RoomStage stage;
  final RoomClientState client;

  /// The invite to show as QR. Host only.
  final RoomInvite? invite;
  final bool isHost;
  final ErrorCode? error;
  final RoomEndReason? endReason;

  bool get inRoom => stage == RoomStage.active;

  RoomViewState copyWith({
    RoomStage? stage,
    RoomClientState? client,
    RoomInvite? invite,
    bool? isHost,
    ErrorCode? error,
    RoomEndReason? endReason,
    bool clearError = false,
  }) =>
      RoomViewState(
        stage: stage ?? this.stage,
        client: client ?? this.client,
        invite: invite ?? this.invite,
        isHost: isHost ?? this.isHost,
        error: clearError ? null : (error ?? this.error),
        endReason: endReason ?? this.endReason,
      );
}

/// Native Nearby bridge; one per app (single event sink).
final nearbyPlatformProvider =
    Provider<NearbyPlatform>((ref) => MethodChannelNearbyPlatform());

/// Android/iOS: Nearby Connections with LAN WebSocket fallback (ADR-0007).
/// Other platforms (desktop dev runs): LAN WebSocket only.
final roomNetworkProvider = Provider<RoomNetwork>((ref) {
  final mobile = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  return mobile
      ? NearbyRoomNetwork(platform: ref.watch(nearbyPlatformProvider))
      : LanRoomNetwork();
});

/// Timings for the app room layer; tests shorten them.
final roomTimingsProvider = Provider<RoomTimings>((ref) => const RoomTimings());

/// How long a client may stay `reconnecting` before the app declares the host
/// gone. platform_core keeps retrying forever (STATE_SYNC.md: the "room
/// ended" client state is Planned there), so the app enforces the limit.
final hostLostAfterProvider =
    Provider<Duration>((ref) => const Duration(seconds: 75));

/// Owns the RoomHost (when this device hosts) and the RoomClient (always: the
/// host plays through a loopback client, ADR-0003). Screens read [state] and
/// send commands through [client].
class RoomController extends Notifier<RoomViewState> {
  RoomHost? _host;
  RoomClient? _client;
  StreamSubscription<RoomClientState>? _sub;
  StreamSubscription<RoomEventMessage>? _roomEventsSub;
  Timer? _hostLostTimer;
  RoomEndReason? _pendingEndReason;
  int _generation = 0;

  @override
  RoomViewState build() {
    ref.onDispose(() => unawaited(_teardown()));
    return const RoomViewState();
  }

  /// The live client, for sending commands. Null when not in a room.
  RoomClient? get client => _client;

  /// The live host (only on the hosting device).
  RoomHost? get host => _host;

  RoomNetwork get _net => ref.read(roomNetworkProvider);

  PlayerProfile _profile() {
    final s = ref.read(settingsProvider);
    return PlayerProfile(
        nickname: s.nickname.trim(), avatarId: '${s.avatarId}');
  }

  String _instanceId() => ref.read(settingsStoreProvider).clientInstanceId();

  /// Creates a room on this device and joins it as the host player.
  Future<bool> createRoom({int maxPlayers = kDefaultMaxPlayers}) async {
    if (!_canStart()) return false;
    final gen = ++_generation;
    state = const RoomViewState(stage: RoomStage.creating, isHost: true);
    final timings = ref.read(roomTimingsProvider);
    final host = RoomHost(
      transport: _net.createHostTransport(),
      registry: ref.read(gameRegistryProvider),
      maxPlayers: maxPlayers,
      timings: timings,
      startTimers: true,
    );
    _host = host;
    try {
      final invite = await host.start(_net.hostConfig());
      if (gen != _generation) return false;
      final client = _newClient();
      await client.join(
        invite: _net.loopbackInvite(invite),
        profile: _profile(),
        clientInstanceId: _instanceId(),
        hostSecret: host.hostSecret,
      );
      if (gen != _generation) return false;
      _activate(client, invite: invite, isHost: true);
      return true;
    } on Object catch (e) {
      if (gen != _generation) return false;
      await _teardown();
      state = RoomViewState(
          stage: RoomStage.failed, isHost: true, error: mapRoomError(e));
      return false;
    }
  }

  /// Joins a room from a scanned QR payload.
  Future<bool> joinRoom(String rawInvite) async {
    if (!_canStart()) return false;
    final gen = ++_generation;
    state = const RoomViewState(stage: RoomStage.joining);
    try {
      final invite = RoomInvite.parse(rawInvite);
      // Release builds refuse plain ws for the LAN route. A Nearby-only
      // invite carries no LAN route; Nearby links are encrypted (UKEY2).
      if (_net.requireSecureInvites && invite.hasLan && !invite.secure) {
        throw const InviteParseException('plain ws invite in release build');
      }
      final store = ref.read(credentialStoreProvider);
      final saved = await store.read();
      if (gen != _generation) return false;
      final client = _newClient();
      // Already a player in this room (e.g. app restarted and the QR is
      // scanned again): take the seat back with the reconnect token. The host
      // refuses a second JOIN from the same device.
      final creds = saved != null && saved.roomId == invite.roomId
          ? await client.resume(saved)
          : await client.join(
              invite: invite,
              profile: _profile(),
              clientInstanceId: _instanceId(),
            );
      if (gen != _generation) return false;
      await store.write(creds);
      _activate(client, isHost: false);
      return true;
    } on Object catch (e) {
      if (gen != _generation) return false;
      await _teardown();
      state = RoomViewState(stage: RoomStage.failed, error: mapRoomError(e));
      return false;
    }
  }

  /// Saved credentials from a previous run, if any (client only).
  Future<RoomCredentials?> savedCredentials() =>
      ref.read(credentialStoreProvider).read();

  /// Tries to take back the saved seat after an app restart.
  Future<bool> resumeSaved() async {
    if (!_canStart()) return false;
    final store = ref.read(credentialStoreProvider);
    final creds = await store.read();
    if (creds == null) return false;
    final gen = ++_generation;
    state = const RoomViewState(stage: RoomStage.resuming);
    try {
      final client = _newClient();
      final next = await client.resume(creds);
      if (gen != _generation) return false;
      await store.write(next);
      _activate(client, isHost: false);
      return true;
    } on Object catch (e) {
      if (gen != _generation) return false;
      await _teardown();
      final code = mapRoomError(e);
      // Only drop credentials when the host said the seat is gone; a
      // timeout may just mean we are on the wrong Wi-Fi right now.
      if (_seatGone(code)) await store.clear();
      state = RoomViewState(stage: RoomStage.failed, error: code);
      return false;
    }
  }

  Future<void> forgetSaved() => ref.read(credentialStoreProvider).clear();

  /// Leaves the room. The host closes it for everyone.
  Future<void> leave() async {
    final c = _client;
    _pendingEndReason = RoomEndReason.left;
    if (_host != null) {
      await _host!.closeRoom();
    } else if (c != null && c.current.status == ConnectionStatus.connected) {
      try {
        await c.leave().timeout(const Duration(seconds: 2));
      } on Object {
        // Leaving locally anyway; the host will time the seat out.
      }
    }
    await _end(RoomEndReason.left);
  }

  /// Issues a fresh join token (host only), e.g. if the QR was photographed.
  void rotateInvite() {
    final h = _host;
    if (h == null) return;
    state = state.copyWith(invite: h.rotateJoinToken());
  }

  /// Back to [RoomStage.none] after the user saw an end/failure screen.
  void acknowledge() {
    if (state.stage == RoomStage.ended || state.stage == RoomStage.failed) {
      state = const RoomViewState();
    }
  }

  /// App came back to the foreground: drive timers now and resync.
  void onResumed() {
    _host?.tick();
    final c = _client;
    if (c == null) return;
    c.tick();
    if (c.current.status == ConnectionStatus.connected) {
      unawaited(c.requestSnapshot());
    }
  }

  // ---------------------------------------------------------------------------

  bool _canStart() =>
      state.stage == RoomStage.none ||
      state.stage == RoomStage.ended ||
      state.stage == RoomStage.failed;

  RoomClient _newClient() {
    final c = RoomClient(
      transport: _net.createClientTransport(),
      timings: ref.read(roomTimingsProvider),
      startTimers: true,
    );
    _client = c;
    return c;
  }

  void _activate(RoomClient client,
      {RoomInvite? invite, required bool isHost}) {
    state = RoomViewState(
      stage: RoomStage.active,
      client: client.current,
      invite: invite,
      isHost: isHost,
    );
    _sub = client.state.listen(_onClientState);
    _roomEventsSub = client.roomEvents.listen((e) {
      if (e.type == MessageType.playerLeft &&
          e.payload['playerId'] == client.current.playerId &&
          e.payload['reason'] == 'kicked') {
        _pendingEndReason = RoomEndReason.kicked;
      }
    });
    unawaited(ref.read(screenAwakeProvider).enable());
  }

  void _onClientState(RoomClientState s) {
    if (state.stage != RoomStage.active) return;
    state = state.copyWith(client: s);
    switch (s.status) {
      case ConnectionStatus.connected:
        _hostLostTimer?.cancel();
        _hostLostTimer = null;
        final creds = _client?.credentials;
        if (!state.isHost && creds != null) {
          unawaited(ref.read(credentialStoreProvider).write(creds));
        }
      case ConnectionStatus.reconnecting:
        if (!state.isHost) {
          _hostLostTimer ??= Timer(ref.read(hostLostAfterProvider),
              () => unawaited(_end(RoomEndReason.hostLost)));
        }
      case ConnectionStatus.closed:
        final reason = _pendingEndReason ??
            (s.lastError == ErrorCode.notAllowed.wire ||
                    s.lastError == kKickedReason
                ? RoomEndReason.kicked
                : RoomEndReason.closedByHost);
        unawaited(_end(reason));
      case ConnectionStatus.failed:
        unawaited(_end(RoomEndReason.expired));
      case ConnectionStatus.idle:
      case ConnectionStatus.connecting:
        break;
    }
  }

  Future<void> _end(RoomEndReason reason) async {
    if (state.stage != RoomStage.active) return;
    _generation++;
    final wasHost = state.isHost;
    final last = state.client;
    state = RoomViewState(
      stage: RoomStage.ended,
      client: last,
      isHost: wasHost,
      endReason: reason,
    );
    await ref.read(credentialStoreProvider).clear();
    await _teardown();
  }

  Future<void> _teardown() async {
    _hostLostTimer?.cancel();
    _hostLostTimer = null;
    _pendingEndReason = null;
    final sub = _sub;
    final evSub = _roomEventsSub;
    final client = _client;
    final host = _host;
    _sub = null;
    _roomEventsSub = null;
    _client = null;
    _host = null;
    await sub?.cancel();
    await evSub?.cancel();
    try {
      await client?.dispose();
    } on Object {
      // best effort
    }
    try {
      await host?.dispose();
    } on Object {
      // best effort
    }
    try {
      await ref.read(screenAwakeProvider).disable();
    } on Object {
      // provider container may be gone during dispose
    }
  }

  static bool _seatGone(ErrorCode c) =>
      c == ErrorCode.roomClosed ||
      c == ErrorCode.unknownPlayer ||
      c == ErrorCode.invalidReconnectToken ||
      c == ErrorCode.reconnectWindowExpired ||
      c == ErrorCode.notAllowed;
}

final roomControllerProvider =
    NotifierProvider<RoomController, RoomViewState>(RoomController.new);
