import 'package:protocol/protocol.dart';

import '../room/room_controller.dart';
import 'routes.dart';

/// Decides where the app must be for the current room state. Pure so it can
/// be unit-tested without widgets. Returns null to stay on [location].
///
/// The room state is authoritative: phase changes pushed by the host
/// (seating started, game started, result) move every device at once.
String? roomRedirect({
  required String location,
  required RoomViewState room,
  required bool hasProfile,
}) {
  switch (room.stage) {
    case RoomStage.none:
      if (Routes.isRoom(location) ||
          location == Routes.ended ||
          location == Routes.failed) {
        return Routes.home;
      }
      if (!hasProfile &&
          (location == Routes.create || location == Routes.scan)) {
        return '${Routes.profile}?next=${Uri.encodeComponent(location)}';
      }
      return null;
    case RoomStage.creating:
      return location == Routes.create ? null : Routes.create;
    case RoomStage.joining:
      return location == Routes.scan ? null : Routes.scan;
    case RoomStage.resuming:
      return location == Routes.home ? null : Routes.home;
    case RoomStage.ended:
      return location == Routes.ended ? null : Routes.ended;
    case RoomStage.failed:
      return location == Routes.failed ? null : Routes.failed;
    case RoomStage.active:
      final target = _activeTarget(location, room.client.room);
      return target == location ? null : target;
  }
}

String _activeTarget(String location, RoomSnapshot? snap) {
  if (snap == null) {
    return Routes.isLobbyPage(location) ? location : Routes.lobby;
  }
  switch (snap.phase) {
    case RoomPhase.inGame:
      return Routes.game;
    case RoomPhase.result:
      return Routes.result;
    case RoomPhase.seating:
      return Routes.seats;
    case RoomPhase.lobby:
      if (location == Routes.game || location == Routes.result) {
        return Routes.lobby;
      }
      return Routes.isLobbyPage(location) ? location : Routes.lobby;
  }
}
