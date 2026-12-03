/// Route paths. Room routes live under `/room/` and are only reachable while
/// [RoomStage.active]; the router redirect enforces that (router.dart).
abstract final class Routes {
  static const splash = '/splash';
  static const home = '/';
  static const profile = '/profile';
  static const settings = '/settings';
  static const create = '/create';
  static const scan = '/scan';
  static const ended = '/ended';
  static const failed = '/failed';

  static const lobby = '/room/lobby';
  static const seats = '/room/seats';
  static const games = '/room/games';
  static const rulesPattern = '/room/rules/:gameId';
  static String rules(String gameId) =>
      '/room/rules/${Uri.encodeComponent(gameId)}';
  static const ready = '/room/ready';
  static const game = '/room/game';
  static const result = '/room/result';

  static bool isRoom(String location) => location.startsWith('/room/');

  /// Lobby-phase pages the user may move between freely.
  static bool isLobbyPage(String location) =>
      location == lobby ||
      location == seats ||
      location == games ||
      location == ready ||
      location.startsWith('/room/rules/');
}
