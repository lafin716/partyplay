import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/common/room_shell.dart';
import '../../features/create/create_room_screen.dart';
import '../../features/ended/ended_screen.dart';
import '../../features/ended/failed_screen.dart';
import '../../features/game/game_screen.dart';
import '../../features/games/game_select_screen.dart';
import '../../features/games/rules_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/lobby/lobby_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/ready/ready_screen.dart';
import '../../features/result/result_screen.dart';
import '../../features/scan/scan_screen.dart';
import '../../features/seats/seats_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../providers.dart';
import '../room/room_controller.dart';
import 'redirect.dart';
import 'routes.dart';

/// Bridges Riverpod state to go_router: re-runs the redirect whenever the
/// room stage/phase or the profile presence changes.
class _RouterRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

Object _routeKey(RoomViewState s) => (
      s.stage,
      s.client.room?.phase,
      s.client.room?.seating.active,
    );

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.listen(roomControllerProvider, (prev, next) {
    if (prev == null || _routeKey(prev) != _routeKey(next)) refresh.ping();
  });
  ref.listen(settingsProvider.select((s) => s.hasProfile), (_, __) {
    refresh.ping();
  });

  final router = GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) => roomRedirect(
      location: state.matchedLocation,
      room: ref.read(roomControllerProvider),
      hasProfile: ref.read(settingsProvider).hasProfile,
    ),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: Routes.home, builder: (_, __) => const HomeScreen()),
      GoRoute(
        path: Routes.profile,
        builder: (_, s) => ProfileScreen(next: s.uri.queryParameters['next']),
      ),
      GoRoute(
          path: Routes.settings, builder: (_, __) => const SettingsScreen()),
      GoRoute(
          path: Routes.create, builder: (_, __) => const CreateRoomScreen()),
      GoRoute(path: Routes.scan, builder: (_, __) => const ScanScreen()),
      GoRoute(path: Routes.ended, builder: (_, __) => const EndedScreen()),
      GoRoute(path: Routes.failed, builder: (_, __) => const FailedScreen()),
      ShellRoute(
        builder: (_, __, child) => RoomShell(child: child),
        routes: [
          GoRoute(path: Routes.lobby, builder: (_, __) => const LobbyScreen()),
          GoRoute(path: Routes.seats, builder: (_, __) => const SeatsScreen()),
          GoRoute(
              path: Routes.games, builder: (_, __) => const GameSelectScreen()),
          GoRoute(
            path: Routes.rulesPattern,
            builder: (_, s) => RulesScreen(gameId: s.pathParameters['gameId']!),
          ),
          GoRoute(path: Routes.ready, builder: (_, __) => const ReadyScreen()),
          GoRoute(path: Routes.game, builder: (_, __) => const GameScreen()),
          GoRoute(
              path: Routes.result, builder: (_, __) => const ResultScreen()),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
