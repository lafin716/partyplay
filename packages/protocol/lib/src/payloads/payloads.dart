import 'package:freezed_annotation/freezed_annotation.dart';

part 'payloads.freezed.dart';
part 'payloads.g.dart';

/// Public profile chosen by the user (no account, no login).
@freezed
abstract class PlayerProfile with _$PlayerProfile {
  const factory PlayerProfile({
    required String nickname,
    required String avatarId,
  }) = _PlayerProfile;

  factory PlayerProfile.fromJson(Map<String, dynamic> json) =>
      _$PlayerProfileFromJson(json);
}

/// JOIN_REQUEST payload.
@freezed
abstract class JoinRequestPayload with _$JoinRequestPayload {
  const factory JoinRequestPayload({
    /// Join token from the QR invite. Ignored when [hostSecret] is valid.
    required String joinToken,
    required PlayerProfile profile,

    /// Random per-install id; lets the host detect the same device scanning
    /// the QR again (no duplicate player is created).
    required String clientInstanceId,

    /// Only the host's own local client knows this; marks it as host player.
    String? hostSecret,
  }) = _JoinRequestPayload;

  factory JoinRequestPayload.fromJson(Map<String, dynamic> json) =>
      _$JoinRequestPayloadFromJson(json);
}

/// JOIN_ACCEPTED / RECONNECT_ACCEPTED payload.
@freezed
abstract class JoinAcceptedPayload with _$JoinAcceptedPayload {
  const factory JoinAcceptedPayload({
    required String playerId,
    required String reconnectToken,
    required bool isHost,
    required RoomSnapshot room,
  }) = _JoinAcceptedPayload;

  factory JoinAcceptedPayload.fromJson(Map<String, dynamic> json) =>
      _$JoinAcceptedPayloadFromJson(json);
}

/// JOIN_REJECTED / RECONNECT_REJECTED / ERROR payload.
@freezed
abstract class ErrorPayload with _$ErrorPayload {
  const factory ErrorPayload({
    /// Wire value of ErrorCode.
    required String code,
    @Default('') String message,

    /// messageId / commandId of the offending message, if any.
    String? relatesTo,
  }) = _ErrorPayload;

  factory ErrorPayload.fromJson(Map<String, dynamic> json) =>
      _$ErrorPayloadFromJson(json);
}

/// RECONNECT_REQUEST payload. roomId/sessionId travel in the envelope.
@freezed
abstract class ReconnectRequestPayload with _$ReconnectRequestPayload {
  const factory ReconnectRequestPayload({
    required String playerId,
    required String reconnectToken,
    required String clientInstanceId,
    @Default(0) int lastReceivedSequence,
    @Default(0) int stateVersion,
  }) = _ReconnectRequestPayload;

  factory ReconnectRequestPayload.fromJson(Map<String, dynamic> json) =>
      _$ReconnectRequestPayloadFromJson(json);
}

enum RoomPhase { lobby, seating, inGame, result }

enum PlayerConnection { connected, reconnecting, disconnected }

@freezed
abstract class PlayerSummary with _$PlayerSummary {
  const factory PlayerSummary({
    required String playerId,
    required String nickname,
    required String avatarId,
    @Default(false) bool isHost,
    @Default(false) bool ready,
    @Default(PlayerConnection.connected) PlayerConnection connection,

    /// Physical seat index once seating is confirmed/claimed, else null.
    int? seatIndex,
  }) = _PlayerSummary;

  factory PlayerSummary.fromJson(Map<String, dynamic> json) =>
      _$PlayerSummaryFromJson(json);
}

/// Seat registration state. [order] is the circular physical order:
/// order[i+1] sits to the LEFT of order[i]; order.last's left is order.first.
@freezed
abstract class SeatingState with _$SeatingState {
  const factory SeatingState({
    @Default(false) bool active,
    @Default(<String>[]) List<String> order,
    @Default(false) bool confirmed,
  }) = _SeatingState;

  factory SeatingState.fromJson(Map<String, dynamic> json) =>
      _$SeatingStateFromJson(json);
}

enum GameSessionStatus { running, paused, finished }

@freezed
abstract class GameSessionSummary with _$GameSessionSummary {
  const factory GameSessionSummary({
    required String sessionId,
    required String gameId,
    required int gameVersion,
    required GameSessionStatus status,

    /// Public (non secret) game state; shape owned by the game module.
    @Default(<String, dynamic>{}) Map<String, dynamic> publicState,

    /// Host-managed animation input lock (epoch ms), if any.
    int? inputLockedUntil,
  }) = _GameSessionSummary;

  factory GameSessionSummary.fromJson(Map<String, dynamic> json) =>
      _$GameSessionSummaryFromJson(json);
}

@freezed
abstract class PauseInfo with _$PauseInfo {
  const factory PauseInfo({
    /// 'player_disconnected' | 'host_background' | 'host_request'
    required String reason,
    @Default(<String>[]) List<String> waitingForPlayerIds,

    /// Epoch ms after which the host may abort the game.
    int? graceDeadline,
  }) = _PauseInfo;

  factory PauseInfo.fromJson(Map<String, dynamic> json) =>
      _$PauseInfoFromJson(json);
}

/// STATE_SNAPSHOT payload: the full public room state. A client must be able
/// to rebuild its whole screen from the latest snapshot (+ private snapshot).
@freezed
abstract class RoomSnapshot with _$RoomSnapshot {
  const factory RoomSnapshot({
    required String roomId,
    required String hostPlayerId,
    required int maxPlayers,
    required RoomPhase phase,
    @Default(<PlayerSummary>[]) List<PlayerSummary> players,
    @Default(SeatingState()) SeatingState seating,
    String? selectedGameId,
    GameSessionSummary? game,
    PauseInfo? pause,

    /// Result of the last finished game (module defined shape).
    Map<String, dynamic>? lastResult,
    String? lastResultGameId,
  }) = _RoomSnapshot;

  factory RoomSnapshot.fromJson(Map<String, dynamic> json) =>
      _$RoomSnapshotFromJson(json);
}

/// PRIVATE_STATE_SNAPSHOT payload: what only this player may see.
@freezed
abstract class PrivateSnapshotPayload with _$PrivateSnapshotPayload {
  const factory PrivateSnapshotPayload({
    required String sessionId,
    required String gameId,
    required Map<String, dynamic> view,
  }) = _PrivateSnapshotPayload;

  factory PrivateSnapshotPayload.fromJson(Map<String, dynamic> json) =>
      _$PrivateSnapshotPayloadFromJson(json);
}

/// GAME_COMMAND payload (envelope carries commandId / turnId / sessionId).
@freezed
abstract class GameCommandPayload with _$GameCommandPayload {
  const factory GameCommandPayload({
    required String gameId,
    required String type,
    @Default(<String, dynamic>{}) Map<String, dynamic> data,
  }) = _GameCommandPayload;

  factory GameCommandPayload.fromJson(Map<String, dynamic> json) =>
      _$GameCommandPayloadFromJson(json);
}

/// GAME_EVENT payload, already filtered for the recipient.
@freezed
abstract class GameEventPayload with _$GameEventPayload {
  const factory GameEventPayload({
    required String gameId,
    required String eventId,
    required String type,
    @Default(<String, dynamic>{}) Map<String, dynamic> data,
  }) = _GameEventPayload;

  factory GameEventPayload.fromJson(Map<String, dynamic> json) =>
      _$GameEventPayloadFromJson(json);
}

/// SEAT_REORDER payload (host only).
@freezed
abstract class SeatReorderPayload with _$SeatReorderPayload {
  const factory SeatReorderPayload({required List<String> order}) =
      _SeatReorderPayload;

  factory SeatReorderPayload.fromJson(Map<String, dynamic> json) =>
      _$SeatReorderPayloadFromJson(json);
}

/// COMMAND_ACK payload: the host accepted a command (or recognised a retry).
/// [status] is 'accepted' for a first application or 'duplicate' for a retry
/// whose original outcome was already accepted.
@freezed
abstract class CommandAckPayload with _$CommandAckPayload {
  const factory CommandAckPayload({
    required String commandId,
    @Default('accepted') String status,
  }) = _CommandAckPayload;

  factory CommandAckPayload.fromJson(Map<String, dynamic> json) =>
      _$CommandAckPayloadFromJson(json);
}

/// SET_READY payload.
@freezed
abstract class SetReadyPayload with _$SetReadyPayload {
  const factory SetReadyPayload({required bool ready}) = _SetReadyPayload;

  factory SetReadyPayload.fromJson(Map<String, dynamic> json) =>
      _$SetReadyPayloadFromJson(json);
}

/// SELECT_GAME payload (host only).
@freezed
abstract class SelectGamePayload with _$SelectGamePayload {
  const factory SelectGamePayload({required String gameId}) = _SelectGamePayload;

  factory SelectGamePayload.fromJson(Map<String, dynamic> json) =>
      _$SelectGamePayloadFromJson(json);
}

/// KICK_PLAYER payload (host only).
@freezed
abstract class KickPlayerPayload with _$KickPlayerPayload {
  const factory KickPlayerPayload({required String playerId}) =
      _KickPlayerPayload;

  factory KickPlayerPayload.fromJson(Map<String, dynamic> json) =>
      _$KickPlayerPayloadFromJson(json);
}

/// PLAYER_JOINED / PLAYER_LEFT payload. [reason] is set on PLAYER_LEFT:
/// 'left' | 'kicked' | 'timeout' | 'joined_elsewhere'.
@freezed
abstract class PlayerEventPayload with _$PlayerEventPayload {
  const factory PlayerEventPayload({
    required String playerId,
    @Default('') String nickname,
    String? reason,
  }) = _PlayerEventPayload;

  factory PlayerEventPayload.fromJson(Map<String, dynamic> json) =>
      _$PlayerEventPayloadFromJson(json);
}

/// ROOM_CLOSED payload. [reason] is 'host_closed'.
@freezed
abstract class RoomClosedPayload with _$RoomClosedPayload {
  const factory RoomClosedPayload({@Default('host_closed') String reason}) =
      _RoomClosedPayload;

  factory RoomClosedPayload.fromJson(Map<String, dynamic> json) =>
      _$RoomClosedPayloadFromJson(json);
}
