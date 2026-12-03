// Real-app LAN play on a simulator/emulator (T12).
//
// Drives the actual PartyPlay UI (real router, real RoomController, real
// LanRoomNetwork sockets) against a headless bot on the other end:
//
//   PP_ROLE=guest  PP_INVITE=<partyplay://...>  -> the app joins a bot host
//   PP_ROLE=host                                -> the app hosts; prints
//                                                  `PP_INVITE_OUT: <uri>` so a
//                                                  script can start a bot guest
//
// See tools/e2e/README.md for the runner scripts. Nothing here is mocked
// except the camera (manual invite entry replaces the QR scan).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:partyplay/app/app.dart';
import 'package:partyplay/app/providers.dart';
import 'package:partyplay/app/room/room_controller.dart';
import 'package:partyplay/app/router/routes.dart';
import 'package:partyplay/features/scan/scan_screen.dart';
import 'package:protocol/protocol.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _role = String.fromEnvironment('PP_ROLE', defaultValue: 'guest');
const _invite = String.fromEnvironment('PP_INVITE');
const _nick = String.fromEnvironment('PP_NICK', defaultValue: '테스트폰');
const _players = int.fromEnvironment('PP_PLAYERS', defaultValue: 2);

late ProviderContainer _container;
RoomViewState get _room => _container.read(roomControllerProvider);

/// Pumps frames until [cond] holds. Never uses pumpAndSettle: the UI has
/// looping animations (pulsing buttons) that never settle.
Future<void> _until(WidgetTester t, String what, bool Function() cond,
    {Duration timeout = const Duration(seconds: 60)}) async {
  final end = DateTime.now().add(timeout);
  while (!cond()) {
    if (DateTime.now().isAfter(end)) {
      fail('timeout waiting for: $what\n'
          'stage=${_room.stage} phase=${_room.client.room?.phase} '
          'error=${_room.error}\nvisible texts: ${_texts(t)}');
    }
    await t.pump(const Duration(milliseconds: 100));
  }
}

List<String> _texts(WidgetTester t) => t
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
    .where((s) => s.isNotEmpty)
    .take(40)
    .toList();

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pump(const Duration(milliseconds: 50));
  await t.tap(f.first, warnIfMissed: false);
  await t.pump(const Duration(milliseconds: 200));
}

/// Taps a widget whose text is exactly [text], or (lobby step cards are
/// numbered, e.g. "3. 준비하기") ends with it.
Future<void> _tapText(WidgetTester t, String text) async {
  Finder f() {
    final exact = find.text(text);
    if (exact.evaluate().isNotEmpty) return exact;
    return find.byWidgetPredicate(
        (w) => w is Text && (w.data?.endsWith('. $text') ?? false));
  }

  await _until(t, 'text "$text"', () => f().evaluate().isNotEmpty);
  await _tap(t, f());
}

bool _seen(String text) => find.text(text).evaluate().isNotEmpty;

/// Claims this device's seat, re-tapping until the host has registered it
/// (a tap during a rebuild can be swallowed).
Future<void> _claimSeat(WidgetTester t) async {
  int? mySeat() {
    final me = _room.client.playerId;
    for (final p in _room.client.room?.players ?? const <PlayerSummary>[]) {
      if (p.playerId == me) return p.seatIndex;
    }
    return null;
  }

  final end = DateTime.now().add(const Duration(seconds: 60));
  while (mySeat() == null) {
    if (DateTime.now().isAfter(end)) {
      fail('seat never registered; texts=${_texts(t)}');
    }
    if (_seen('여기 앉았어요!')) await _tap(t, find.text('여기 앉았어요!'));
    for (var i = 0; i < 15 && mySeat() == null; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }
  // ignore: avoid_print
  print('PP_E2E: seated at ${mySeat()}');
}

Finder get _cardBacks => find.byWidgetPredicate((w) =>
    w.key is ValueKey<String> &&
    (w.key! as ValueKey<String>).value.startsWith('back-'));

Future<void> _launch(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  await prefs.setString('profile.nickname', _nick);
  await prefs.setInt('profile.avatar', 2);
  await prefs.setString('settings.locale', 'ko');
  await prefs.setBool('settings.sound', false);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  _container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    // Simulators have no camera; manual entry carries the same QR text.
    scanCameraEnabledProvider.overrideWithValue(false),
  ]);
  await t.pumpWidget(UncontrolledProviderScope(
      container: _container, child: const PartyPlayApp()));
  // Splash -> home.
  await _until(t, 'home', () => _seen('방 만들기'));
}

/// Plays Joker from this device until the result screen: on our turn pick
/// the first card back and draw.
Future<void> _playJokerToResult(WidgetTester t) async {
  await _until(t, 'game screen', () => _room.client.room?.phase == RoomPhase.inGame,
      timeout: const Duration(seconds: 90));
  var draws = 0;
  final end = DateTime.now().add(const Duration(minutes: 8));
  // A bot host may move the room straight on to the next game after the
  // result, so catch the result phase on every state change, not by polling.
  Map<String, dynamic>? seenResult;
  final sub = _container.listen<RoomViewState>(roomControllerProvider, (_, n) {
    final r = n.client.room;
    if (r?.phase == RoomPhase.result && r?.lastResult != null) {
      seenResult ??= r!.lastResult;
    }
  }, fireImmediately: true);
  bool finished() => seenResult != null;

  while (!finished()) {
    if (DateTime.now().isAfter(end)) {
      fail('game did not finish; draws=$draws texts=${_texts(t)}');
    }
    final pv = _room.client.privateView;
    final myTurn = pv?['isCurrentDrawer'] == true &&
        _room.client.room?.pause == null;
    if (myTurn && _cardBacks.evaluate().isNotEmpty) {
      await _tap(t, _cardBacks);
      if (_seen('뽑기')) {
        final before = _room.client.room?.game?.publicState['turnId'];
        await _tap(t, find.text('뽑기'));
        // Wait for the host to move the turn on (or the game to end).
        final turnEnd = DateTime.now().add(const Duration(seconds: 10));
        while (_room.client.room?.game?.publicState['turnId'] == before &&
            _room.client.room?.phase == RoomPhase.inGame &&
            DateTime.now().isBefore(turnEnd)) {
          await t.pump(const Duration(milliseconds: 100));
        }
        draws++;
      }
    }
    await t.pump(const Duration(milliseconds: 150));
  }
  // ignore: avoid_print
  sub.close();
  final r = _room.client.room!;
  final ranking = (seenResult!['ranking'] as List?)?.cast<String>() ?? [];
  // ignore: avoid_print
  print('PP_E2E: game finished, my draws=$draws phase=${r.phase} '
      'rankedPlayers=${ranking.length} meRanked='
      '${ranking.contains(_room.client.playerId)}');
  expect(ranking, contains(_room.client.playerId));
  if (_room.isHost) {
    // We host: the room stays on the result until we act.
    await _until(t, 'result screen', () => _seen('한 판 더'),
        timeout: const Duration(seconds: 20));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('guest: join a LAN host by invite and play Joker to the end',
      skip: _role != 'guest', (t) async {
    expect(_invite, isNotEmpty, reason: 'pass --dart-define=PP_INVITE=...');
    await _launch(t);

    await _tapText(t, 'QR로 참가하기');
    await _until(t, 'manual invite field',
        () => find.byType(TextField).evaluate().isNotEmpty);
    await t.enterText(find.byType(TextField).first, _invite);
    await t.pump(const Duration(milliseconds: 200));
    await _tapText(t, '참가하기');
    await _until(t, 'joined', () => _room.stage == RoomStage.active,
        timeout: const Duration(seconds: 20));
    expect(_room.isHost, isFalse);
    // ignore: avoid_print
    print('PP_E2E: joined room as ${_room.client.playerId != null}');

    // Ready up from the lobby's ready step.
    await _tapText(t, '준비하기');
    await _tapText(t, '준비 완료');
    // The bot host starts seating once everyone is ready -> seats screen.
    await _until(t, 'seating', () => _seen('여기 앉았어요!'),
        timeout: const Duration(seconds: 60));
    await _claimSeat(t);

    await _playJokerToResult(t);
    await _container.read(roomControllerProvider.notifier).leave();
    await t.pump(const Duration(milliseconds: 300));
  }, timeout: const Timeout(Duration(minutes: 12)));

  testWidgets('host: open a LAN room, let a bot join, play Joker to the end',
      skip: _role != 'host', (t) async {
    await _launch(t);

    await _tapText(t, '방 만들기');
    await _tapText(t, '방 열기');
    await _until(t, 'room open', () => _room.stage == RoomStage.active,
        timeout: const Duration(seconds: 20));
    // The runner script reads this line and starts the bot guest(s).
    // ignore: avoid_print
    print('PP_INVITE_OUT: ${_room.invite}');

    await _until(t, 'players joined',
        () => (_room.client.room?.players.length ?? 0) >= _players,
        timeout: const Duration(seconds: 120));

    // Pick Joker.
    await _tapText(t, '게임 고르기');
    await _tapText(t, '이 게임으로');
    await _until(t, 'game selected',
        () => _room.client.room?.selectedGameId != null);
    // ignore: avoid_print
    print('PP_E2E: selected ${_room.client.room?.selectedGameId}');

    // Seats: start registration, claim mine, wait for the bot, confirm.
    await _tapText(t, '자리 정하기');
    await _tapText(t, '자리 정하기 시작');
    await _until(t, 'seat button', () => _seen('여기 앉았어요!'));
    await _claimSeat(t);
    await _until(t, 'all seated', () => _seen('이 순서로 확정') &&
        (_room.client.room?.players.every((p) => p.seatIndex != null) ??
            false));
    await _tapText(t, '이 순서로 확정');
    await _until(t, 'back in lobby',
        () => _room.client.room?.phase == RoomPhase.lobby);

    // Ready and start.
    // Back to the lobby hub (same as the app bar back button).
    GoRouter.of(t.element(find.byType(Scaffold).first)).go(Routes.lobby);
    await t.pump(const Duration(milliseconds: 500));
    await _tapText(t, '준비하기');
    await _tapText(t, '준비 완료');
    await _until(t, 'everyone ready',
        () => _room.client.room?.players.every((p) => p.ready) ?? false);
    await _tapText(t, '게임 시작');

    await _playJokerToResult(t);
    await _container.read(roomControllerProvider.notifier).leave();
    await t.pump(const Duration(milliseconds: 300));
  }, timeout: const Timeout(Duration(minutes: 12)));
}
