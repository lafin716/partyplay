import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partyplay/app/providers.dart';
import 'package:partyplay/app/room/error_mapping.dart';
import 'package:partyplay/app/room/room_controller.dart';
import 'package:partyplay/app/room/room_network.dart';
import 'package:partyplay/app/services/credential_store.dart';
import 'package:partyplay/app/services/screen_awake.dart';
import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:transport_core/transport_core.dart';

const _fast = RoomTimings(
  handshakeTimeout: Duration(seconds: 2),
  reconnectBackoffMin: Duration(milliseconds: 20),
  reconnectBackoffMax: Duration(milliseconds: 40),
  tickInterval: Duration(milliseconds: 20),
);

class _Device {
  _Device(this.container, this.creds, this.awake);
  final ProviderContainer container;
  final MemoryCredentialStore creds;
  final NoopScreenAwake awake;

  RoomController get ctrl => container.read(roomControllerProvider.notifier);
  RoomViewState get state => container.read(roomControllerProvider);
}

Future<_Device> _device(MemoryRoomNetwork net, String nick,
    {Duration hostLostAfter = const Duration(seconds: 75)}) async {
  SharedPreferences.setMockInitialValues({
    'profile.nickname': nick,
    'profile.avatar': 3,
  });
  final prefs = await SharedPreferences.getInstance();
  final creds = MemoryCredentialStore();
  final awake = NoopScreenAwake();
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    credentialStoreProvider.overrideWithValue(creds),
    screenAwakeProvider.overrideWithValue(awake),
    roomNetworkProvider.overrideWithValue(net),
    roomTimingsProvider.overrideWithValue(_fast),
    hostLostAfterProvider.overrideWithValue(hostLostAfter),
  ]);
  // Keep the auto-created notifier alive for the whole test.
  c.listen(roomControllerProvider, (_, __) {});
  return _Device(c, creds, awake);
}

Future<void> _until(bool Function() cond,
    {Duration timeout = const Duration(seconds: 3)}) async {
  final end = DateTime.now().add(timeout);
  while (!cond()) {
    if (DateTime.now().isAfter(end)) fail('condition not met in $timeout');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  group('mapRoomError', () {
    test('passes host rejection codes through', () {
      expect(mapRoomError(const RoomJoinException(ErrorCode.roomFull)),
          ErrorCode.roomFull);
      expect(
          mapRoomError(
              const RoomJoinException(ErrorCode.protocolVersionMismatch)),
          ErrorCode.protocolVersionMismatch);
    });

    test('decodes wrapped transport failures', () {
      RoomJoinException wrap(TransportFailure f) => RoomJoinException(
          ErrorCode.internal, TransportException(f, 'x').toString());
      expect(mapRoomError(wrap(TransportFailure.timeout)),
          ErrorCode.connectionTimeout);
      expect(mapRoomError(wrap(TransportFailure.refused)),
          ErrorCode.hostUnreachable);
      expect(mapRoomError(wrap(TransportFailure.certificateMismatch)),
          ErrorCode.certificateMismatch);
      expect(mapRoomError(wrap(TransportFailure.permissionDenied)),
          ErrorCode.networkPermissionDenied);
      expect(
          mapRoomError(
              const RoomJoinException(ErrorCode.internal, 'handshake timeout')),
          ErrorCode.connectionTimeout);
    });

    test('bad QR and unknown errors', () {
      expect(mapRoomError(const InviteParseException('nope')),
          ErrorCode.invalidInvite);
      expect(mapRoomError(const FormatException('x')), ErrorCode.invalidInvite);
      expect(mapRoomError(StateError('?')), ErrorCode.internal);
    });
  });

  group('RoomController', () {
    late MemoryRoomNetwork net;
    final devices = <_Device>[];

    setUp(() => net = MemoryRoomNetwork());
    tearDown(() {
      for (final d in devices) {
        d.container.dispose();
      }
      devices.clear();
    });

    Future<_Device> device(String nick, {Duration? hostLostAfter}) async {
      final d = await _device(net, nick,
          hostLostAfter: hostLostAfter ?? const Duration(seconds: 75));
      devices.add(d);
      return d;
    }

    test('host creates a room and joins it through the loopback client',
        () async {
      final host = await device('호스트');
      expect(await host.ctrl.createRoom(), isTrue);
      expect(host.state.stage, RoomStage.active);
      expect(host.state.isHost, isTrue);
      expect(host.state.invite, isNotNull);
      expect(host.state.client.isHost, isTrue);
      expect(host.awake.enabled, isTrue);
      // The host never persists reconnect credentials.
      expect(host.creds.writes, 0);
    });

    test('client joins via QR text, saves credentials, sees both players',
        () async {
      final host = await device('호스트');
      await host.ctrl.createRoom();
      final guest = await device('게스트');
      expect(await guest.ctrl.joinRoom(host.state.invite!.toString()), isTrue);
      expect(guest.state.stage, RoomStage.active);
      expect(guest.state.isHost, isFalse);
      expect(guest.creds.saved, isNotNull);
      expect(guest.creds.saved!.roomId, host.state.invite!.roomId);
      await _until(() => (host.state.client.room?.players.length ?? 0) == 2);
      final names =
          host.state.client.room!.players.map((p) => p.nickname).toSet();
      expect(names, {'호스트', '게스트'});
    });

    test('garbage QR fails with invalidInvite and stays restartable', () async {
      final guest = await device('게스트');
      expect(await guest.ctrl.joinRoom('not a qr'), isFalse);
      expect(guest.state.stage, RoomStage.failed);
      expect(guest.state.error, ErrorCode.invalidInvite);
      expect(guest.creds.saved, isNull);
      guest.ctrl.acknowledge();
      expect(guest.state.stage, RoomStage.none);
    });

    test('a second join while active is ignored (no duplicate connection)',
        () async {
      final host = await device('호스트');
      await host.ctrl.createRoom();
      final guest = await device('게스트');
      final qr = host.state.invite!.toString();
      final results =
          await Future.wait([guest.ctrl.joinRoom(qr), guest.ctrl.joinRoom(qr)]);
      expect(results.where((r) => r).length, 1);
      await _until(() => (host.state.client.room?.players.length ?? 0) == 2);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(host.state.client.room!.players.length, 2);
    });

    test('rotated token: old QR is rejected', () async {
      final host = await device('호스트');
      await host.ctrl.createRoom();
      final oldQr = host.state.invite!.toString();
      host.ctrl.rotateInvite();
      expect(host.state.invite!.toString(), isNot(oldQr));
      final guest = await device('게스트');
      expect(await guest.ctrl.joinRoom(oldQr), isFalse);
      expect(guest.state.error, ErrorCode.invalidJoinToken);
    });

    test('host leaving closes the room for the client and wipes its creds',
        () async {
      final host = await device('호스트');
      await host.ctrl.createRoom();
      final guest = await device('게스트');
      await guest.ctrl.joinRoom(host.state.invite!.toString());
      await host.ctrl.leave();
      expect(host.state.stage, RoomStage.ended);
      expect(host.state.endReason, RoomEndReason.left);
      expect(host.awake.enabled, isFalse);
      await _until(() => guest.state.stage == RoomStage.ended);
      expect(guest.state.endReason, RoomEndReason.closedByHost);
      expect(guest.creds.saved, isNull);
      expect(guest.awake.enabled, isFalse);
      expect(guest.ctrl.client, isNull);
    });

    test('client leaving ends only its own room view', () async {
      final host = await device('호스트');
      await host.ctrl.createRoom();
      final guest = await device('게스트');
      await guest.ctrl.joinRoom(host.state.invite!.toString());
      await _until(() => (host.state.client.room?.players.length ?? 0) == 2);
      await guest.ctrl.leave();
      expect(guest.state.stage, RoomStage.ended);
      expect(guest.state.endReason, RoomEndReason.left);
      expect(guest.creds.saved, isNull);
      await _until(() => host.state.client.room!.players.length == 1);
      expect(host.state.stage, RoomStage.active);
    });

    test('kicked client ends with reason kicked', () async {
      final host = await device('호스트');
      await host.ctrl.createRoom();
      final guest = await device('게스트');
      await guest.ctrl.joinRoom(host.state.invite!.toString());
      await _until(() => (host.state.client.room?.players.length ?? 0) == 2);
      final res = await host.ctrl.client!.kick(guest.state.client.playerId!);
      expect(res.succeeded, isTrue);
      await _until(() => guest.state.stage == RoomStage.ended);
      expect(guest.state.endReason, RoomEndReason.kicked);
    });

    test('resumeSaved restores the seat after an app restart', () async {
      final host = await device('호스트');
      await host.ctrl.createRoom();
      final guest = await device('게스트');
      await guest.ctrl.joinRoom(host.state.invite!.toString());
      final playerId = guest.state.client.playerId;
      final saved = guest.creds.saved!;
      // Simulate the process dying: a fresh container with the same storage.
      guest.container.dispose();
      devices.remove(guest);
      final restarted = await device('게스트');
      restarted.creds.saved = saved;
      expect(await restarted.ctrl.resumeSaved(), isTrue);
      expect(restarted.state.stage, RoomStage.active);
      expect(restarted.state.client.playerId, playerId);
      // Token rotates on resume and the new one is persisted.
      expect(restarted.creds.saved, isNotNull);
      expect(
          restarted.creds.saved!.reconnectToken, isNot(saved.reconnectToken));
    });

    test('resume rejected by the host (bad token) clears saved credentials',
        () async {
      final host = await device('호스트');
      await host.ctrl.createRoom();
      final guest = await device('게스트');
      await guest.ctrl.joinRoom(host.state.invite!.toString());
      final saved = guest.creds.saved!;
      guest.container.dispose();
      devices.remove(guest);
      final restarted = await device('게스트');
      restarted.creds.saved = saved.copyWith(reconnectToken: 'forged-token');
      expect(await restarted.ctrl.resumeSaved(), isFalse);
      expect(restarted.state.stage, RoomStage.failed);
      expect(restarted.state.error, ErrorCode.invalidReconnectToken);
      expect(restarted.creds.saved, isNull);
    });

    test('resume while the host is unreachable keeps credentials', () async {
      final host = await device('호스트');
      await host.ctrl.createRoom();
      final guest = await device('게스트');
      await guest.ctrl.joinRoom(host.state.invite!.toString());
      final saved = guest.creds.saved!;
      guest.container.dispose();
      devices.remove(guest);
      await host.ctrl.leave(); // server is gone: looks like wrong Wi-Fi
      final restarted = await device('게스트');
      restarted.creds.saved = saved;
      expect(await restarted.ctrl.resumeSaved(), isFalse);
      expect(restarted.state.error, ErrorCode.hostUnreachable);
      expect(restarted.creds.saved, isNotNull,
          reason: 'user may retry after switching to the right Wi-Fi');
    });

    test('client gives up after hostLostAfter while reconnecting', () async {
      final host = await device('호스트');
      await host.ctrl.createRoom();
      final guest =
          await device('게스트', hostLostAfter: const Duration(milliseconds: 300));
      await guest.ctrl.joinRoom(host.state.invite!.toString());
      // Host process dies without a goodbye: the socket server just vanishes.
      await net.hosts.single.stopHost();
      await _until(() => guest.state.stage == RoomStage.ended,
          timeout: const Duration(seconds: 5));
      expect(guest.state.endReason, RoomEndReason.hostLost);
      expect(guest.creds.saved, isNull);
    });
  });
}
