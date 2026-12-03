/// Host-authoritative room layer for PartyPlay.
///
/// Pure Dart. Depends on `protocol`, `transport_core` and `game_core` only.
/// Never references a concrete game module.
library;

export 'src/credentials.dart';
export 'src/room_client.dart';
export 'src/room_host.dart' show RoomHost, kDefaultMaxPlayers;
export 'src/seat_manager.dart';
export 'src/timings.dart';
