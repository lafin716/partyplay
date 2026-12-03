import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partyplay/app/providers.dart';
import 'package:partyplay/app/room/room_controller.dart';
import 'package:partyplay/app/room/room_network.dart';
import 'package:partyplay/app/services/credential_store.dart';
import 'package:partyplay/app/services/screen_awake.dart';
import 'package:platform_core/platform_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shared fixture for T09 widget tests: real RoomController + RoomHost/RoomClient
/// over MemoryRoomNetwork. Mirrors test/app/room_controller_test.dart.
const fastTimings = RoomTimings(
  handshakeTimeout: Duration(seconds: 2),
  reconnectBackoffMin: Duration(milliseconds: 20),
  reconnectBackoffMax: Duration(milliseconds: 40),
  tickInterval: Duration(milliseconds: 20),
);

/// Host side of the pause test: a silent link is noticed after 300ms.
const pauseHostTimings = RoomTimings(
  handshakeTimeout: Duration(seconds: 2),
  heartbeatInterval: Duration(milliseconds: 50),
  heartbeatTimeout: Duration(milliseconds: 300),
  reconnectBackoffMin: Duration(milliseconds: 20),
  reconnectBackoffMax: Duration(milliseconds: 40),
  tickInterval: Duration(milliseconds: 20),
);

class Device {
  Device(this.container, this.creds);

  final ProviderContainer container;
  final MemoryCredentialStore creds;

  RoomController get ctrl => container.read(roomControllerProvider.notifier);
  RoomViewState get state => container.read(roomControllerProvider);
}

Future<Device> makeDevice(
  MemoryRoomNetwork net,
  String nick, {
  RoomTimings timings = fastTimings,
}) async {
  SharedPreferences.setMockInitialValues({
    'profile.nickname': nick,
    'profile.avatar': 3,
  });
  final prefs = await SharedPreferences.getInstance();
  final creds = MemoryCredentialStore();
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    credentialStoreProvider.overrideWithValue(creds),
    screenAwakeProvider.overrideWithValue(NoopScreenAwake()),
    roomNetworkProvider.overrideWithValue(net),
    roomTimingsProvider.overrideWithValue(timings),
    hostLostAfterProvider.overrideWithValue(const Duration(seconds: 75)),
  ]);
  c.listen(roomControllerProvider, (_, __) {});
  return Device(c, creds);
}

/// Polls real time; call inside `tester.runAsync` (or a plain async test).
Future<void> until(bool Function() cond,
    {Duration timeout = const Duration(seconds: 5)}) async {
  final end = DateTime.now().add(timeout);
  while (!cond()) {
    if (DateTime.now().isAfter(end)) fail('condition not met in $timeout');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

/// Host + guest seated, ready, and the countdown game started.
/// Returns (host, guest).
Future<(Device, Device)> startCountdownRoom(
  MemoryRoomNetwork net, {
  RoomTimings hostTimings = fastTimings,
  RoomTimings guestTimings = fastTimings,
}) async {
  final host = await makeDevice(net, '호스트', timings: hostTimings);
  expect(await host.ctrl.createRoom(), isTrue);
  final guest = await makeDevice(net, '게스트', timings: guestTimings);
  expect(await guest.ctrl.joinRoom(host.state.invite!.toString()), isTrue);
  await until(() => (host.state.client.room?.players.length ?? 0) == 2);

  final hc = host.ctrl.client!;
  final gc = guest.ctrl.client!;
  expect((await hc.selectGame('countdown')).succeeded, isTrue);
  expect((await hc.startSeatAssignment()).succeeded, isTrue);
  expect((await hc.claimSeat()).succeeded, isTrue);
  expect((await gc.claimSeat()).succeeded, isTrue);
  expect((await hc.confirmSeats()).succeeded, isTrue);
  expect((await hc.setReady(true)).succeeded, isTrue);
  expect((await gc.setReady(true)).succeeded, isTrue);
  final res = await hc.startGame();
  expect(res.status, CommandStatus.accepted, reason: '${res.errorCode}');
  await until(() =>
      host.state.client.room?.game != null &&
      guest.state.client.room?.game != null);
  return (host, guest);
}

/// The device whose private view currently allows a TAKE, if any.
Device? currentTaker(Device a, Device b) {
  for (final d in [a, b]) {
    final allowed = d.state.client.privateView?['allowedAmounts'];
    if (allowed is List && allowed.isNotEmpty) return d;
  }
  return null;
}

int countdownCounter(Device d) =>
    (d.state.client.room!.game!.publicState['counter'] as num).toInt();

/// Sends the smallest allowed TAKE through the device's own client (no UI).
/// Returns the result; callers decide whether a stale-turn rejection matters.
Future<CommandResult> takeFirst(Device d) async {
  final client = d.ctrl.client!;
  final game = d.state.client.room!.game!;
  final allowed =
      (d.state.client.privateView!['allowedAmounts'] as List).cast<num>();
  return client.sendGameCommand(
    gameId: 'countdown',
    type: 'TAKE',
    data: {'amount': allowed.first.toInt()},
    turnId: game.publicState['turnId'] as String?,
  );
}
