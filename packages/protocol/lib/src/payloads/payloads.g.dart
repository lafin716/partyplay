// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payloads.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PlayerProfile _$PlayerProfileFromJson(Map<String, dynamic> json) =>
    _PlayerProfile(
      nickname: json['nickname'] as String,
      avatarId: json['avatarId'] as String,
    );

Map<String, dynamic> _$PlayerProfileToJson(_PlayerProfile instance) =>
    <String, dynamic>{
      'nickname': instance.nickname,
      'avatarId': instance.avatarId,
    };

_JoinRequestPayload _$JoinRequestPayloadFromJson(Map<String, dynamic> json) =>
    _JoinRequestPayload(
      joinToken: json['joinToken'] as String,
      profile: PlayerProfile.fromJson(json['profile'] as Map<String, dynamic>),
      clientInstanceId: json['clientInstanceId'] as String,
      hostSecret: json['hostSecret'] as String?,
    );

Map<String, dynamic> _$JoinRequestPayloadToJson(_JoinRequestPayload instance) =>
    <String, dynamic>{
      'joinToken': instance.joinToken,
      'profile': instance.profile.toJson(),
      'clientInstanceId': instance.clientInstanceId,
      if (instance.hostSecret case final value?) 'hostSecret': value,
    };

_JoinAcceptedPayload _$JoinAcceptedPayloadFromJson(Map<String, dynamic> json) =>
    _JoinAcceptedPayload(
      playerId: json['playerId'] as String,
      reconnectToken: json['reconnectToken'] as String,
      isHost: json['isHost'] as bool,
      room: RoomSnapshot.fromJson(json['room'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$JoinAcceptedPayloadToJson(
        _JoinAcceptedPayload instance) =>
    <String, dynamic>{
      'playerId': instance.playerId,
      'reconnectToken': instance.reconnectToken,
      'isHost': instance.isHost,
      'room': instance.room.toJson(),
    };

_ErrorPayload _$ErrorPayloadFromJson(Map<String, dynamic> json) =>
    _ErrorPayload(
      code: json['code'] as String,
      message: json['message'] as String? ?? '',
      relatesTo: json['relatesTo'] as String?,
    );

Map<String, dynamic> _$ErrorPayloadToJson(_ErrorPayload instance) =>
    <String, dynamic>{
      'code': instance.code,
      'message': instance.message,
      if (instance.relatesTo case final value?) 'relatesTo': value,
    };

_ReconnectRequestPayload _$ReconnectRequestPayloadFromJson(
        Map<String, dynamic> json) =>
    _ReconnectRequestPayload(
      playerId: json['playerId'] as String,
      reconnectToken: json['reconnectToken'] as String,
      clientInstanceId: json['clientInstanceId'] as String,
      lastReceivedSequence:
          (json['lastReceivedSequence'] as num?)?.toInt() ?? 0,
      stateVersion: (json['stateVersion'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$ReconnectRequestPayloadToJson(
        _ReconnectRequestPayload instance) =>
    <String, dynamic>{
      'playerId': instance.playerId,
      'reconnectToken': instance.reconnectToken,
      'clientInstanceId': instance.clientInstanceId,
      'lastReceivedSequence': instance.lastReceivedSequence,
      'stateVersion': instance.stateVersion,
    };

_PlayerSummary _$PlayerSummaryFromJson(Map<String, dynamic> json) =>
    _PlayerSummary(
      playerId: json['playerId'] as String,
      nickname: json['nickname'] as String,
      avatarId: json['avatarId'] as String,
      isHost: json['isHost'] as bool? ?? false,
      ready: json['ready'] as bool? ?? false,
      connection:
          $enumDecodeNullable(_$PlayerConnectionEnumMap, json['connection']) ??
              PlayerConnection.connected,
      seatIndex: (json['seatIndex'] as num?)?.toInt(),
    );

Map<String, dynamic> _$PlayerSummaryToJson(_PlayerSummary instance) =>
    <String, dynamic>{
      'playerId': instance.playerId,
      'nickname': instance.nickname,
      'avatarId': instance.avatarId,
      'isHost': instance.isHost,
      'ready': instance.ready,
      'connection': _$PlayerConnectionEnumMap[instance.connection]!,
      if (instance.seatIndex case final value?) 'seatIndex': value,
    };

const _$PlayerConnectionEnumMap = {
  PlayerConnection.connected: 'connected',
  PlayerConnection.reconnecting: 'reconnecting',
  PlayerConnection.disconnected: 'disconnected',
};

_SeatingState _$SeatingStateFromJson(Map<String, dynamic> json) =>
    _SeatingState(
      active: json['active'] as bool? ?? false,
      order:
          (json['order'] as List<dynamic>?)?.map((e) => e as String).toList() ??
              const <String>[],
      confirmed: json['confirmed'] as bool? ?? false,
    );

Map<String, dynamic> _$SeatingStateToJson(_SeatingState instance) =>
    <String, dynamic>{
      'active': instance.active,
      'order': instance.order,
      'confirmed': instance.confirmed,
    };

_GameSessionSummary _$GameSessionSummaryFromJson(Map<String, dynamic> json) =>
    _GameSessionSummary(
      sessionId: json['sessionId'] as String,
      gameId: json['gameId'] as String,
      gameVersion: (json['gameVersion'] as num).toInt(),
      status: $enumDecode(_$GameSessionStatusEnumMap, json['status']),
      publicState: json['publicState'] as Map<String, dynamic>? ??
          const <String, dynamic>{},
      inputLockedUntil: (json['inputLockedUntil'] as num?)?.toInt(),
    );

Map<String, dynamic> _$GameSessionSummaryToJson(_GameSessionSummary instance) =>
    <String, dynamic>{
      'sessionId': instance.sessionId,
      'gameId': instance.gameId,
      'gameVersion': instance.gameVersion,
      'status': _$GameSessionStatusEnumMap[instance.status]!,
      'publicState': instance.publicState,
      if (instance.inputLockedUntil case final value?)
        'inputLockedUntil': value,
    };

const _$GameSessionStatusEnumMap = {
  GameSessionStatus.running: 'running',
  GameSessionStatus.paused: 'paused',
  GameSessionStatus.finished: 'finished',
};

_PauseInfo _$PauseInfoFromJson(Map<String, dynamic> json) => _PauseInfo(
      reason: json['reason'] as String,
      waitingForPlayerIds: (json['waitingForPlayerIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
      graceDeadline: (json['graceDeadline'] as num?)?.toInt(),
    );

Map<String, dynamic> _$PauseInfoToJson(_PauseInfo instance) =>
    <String, dynamic>{
      'reason': instance.reason,
      'waitingForPlayerIds': instance.waitingForPlayerIds,
      if (instance.graceDeadline case final value?) 'graceDeadline': value,
    };

_RoomSnapshot _$RoomSnapshotFromJson(Map<String, dynamic> json) =>
    _RoomSnapshot(
      roomId: json['roomId'] as String,
      hostPlayerId: json['hostPlayerId'] as String,
      maxPlayers: (json['maxPlayers'] as num).toInt(),
      phase: $enumDecode(_$RoomPhaseEnumMap, json['phase']),
      players: (json['players'] as List<dynamic>?)
              ?.map((e) => PlayerSummary.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <PlayerSummary>[],
      seating: json['seating'] == null
          ? const SeatingState()
          : SeatingState.fromJson(json['seating'] as Map<String, dynamic>),
      selectedGameId: json['selectedGameId'] as String?,
      game: json['game'] == null
          ? null
          : GameSessionSummary.fromJson(json['game'] as Map<String, dynamic>),
      pause: json['pause'] == null
          ? null
          : PauseInfo.fromJson(json['pause'] as Map<String, dynamic>),
      lastResult: json['lastResult'] as Map<String, dynamic>?,
      lastResultGameId: json['lastResultGameId'] as String?,
    );

Map<String, dynamic> _$RoomSnapshotToJson(_RoomSnapshot instance) =>
    <String, dynamic>{
      'roomId': instance.roomId,
      'hostPlayerId': instance.hostPlayerId,
      'maxPlayers': instance.maxPlayers,
      'phase': _$RoomPhaseEnumMap[instance.phase]!,
      'players': instance.players.map((e) => e.toJson()).toList(),
      'seating': instance.seating.toJson(),
      if (instance.selectedGameId case final value?) 'selectedGameId': value,
      if (instance.game?.toJson() case final value?) 'game': value,
      if (instance.pause?.toJson() case final value?) 'pause': value,
      if (instance.lastResult case final value?) 'lastResult': value,
      if (instance.lastResultGameId case final value?)
        'lastResultGameId': value,
    };

const _$RoomPhaseEnumMap = {
  RoomPhase.lobby: 'lobby',
  RoomPhase.seating: 'seating',
  RoomPhase.inGame: 'inGame',
  RoomPhase.result: 'result',
};

_PrivateSnapshotPayload _$PrivateSnapshotPayloadFromJson(
        Map<String, dynamic> json) =>
    _PrivateSnapshotPayload(
      sessionId: json['sessionId'] as String,
      gameId: json['gameId'] as String,
      view: json['view'] as Map<String, dynamic>,
    );

Map<String, dynamic> _$PrivateSnapshotPayloadToJson(
        _PrivateSnapshotPayload instance) =>
    <String, dynamic>{
      'sessionId': instance.sessionId,
      'gameId': instance.gameId,
      'view': instance.view,
    };

_GameCommandPayload _$GameCommandPayloadFromJson(Map<String, dynamic> json) =>
    _GameCommandPayload(
      gameId: json['gameId'] as String,
      type: json['type'] as String,
      data: json['data'] as Map<String, dynamic>? ?? const <String, dynamic>{},
    );

Map<String, dynamic> _$GameCommandPayloadToJson(_GameCommandPayload instance) =>
    <String, dynamic>{
      'gameId': instance.gameId,
      'type': instance.type,
      'data': instance.data,
    };

_GameEventPayload _$GameEventPayloadFromJson(Map<String, dynamic> json) =>
    _GameEventPayload(
      gameId: json['gameId'] as String,
      eventId: json['eventId'] as String,
      type: json['type'] as String,
      data: json['data'] as Map<String, dynamic>? ?? const <String, dynamic>{},
    );

Map<String, dynamic> _$GameEventPayloadToJson(_GameEventPayload instance) =>
    <String, dynamic>{
      'gameId': instance.gameId,
      'eventId': instance.eventId,
      'type': instance.type,
      'data': instance.data,
    };

_SeatReorderPayload _$SeatReorderPayloadFromJson(Map<String, dynamic> json) =>
    _SeatReorderPayload(
      order: (json['order'] as List<dynamic>).map((e) => e as String).toList(),
    );

Map<String, dynamic> _$SeatReorderPayloadToJson(_SeatReorderPayload instance) =>
    <String, dynamic>{
      'order': instance.order,
    };

_CommandAckPayload _$CommandAckPayloadFromJson(Map<String, dynamic> json) =>
    _CommandAckPayload(
      commandId: json['commandId'] as String,
      status: json['status'] as String? ?? 'accepted',
    );

Map<String, dynamic> _$CommandAckPayloadToJson(_CommandAckPayload instance) =>
    <String, dynamic>{
      'commandId': instance.commandId,
      'status': instance.status,
    };

_SetReadyPayload _$SetReadyPayloadFromJson(Map<String, dynamic> json) =>
    _SetReadyPayload(
      ready: json['ready'] as bool,
    );

Map<String, dynamic> _$SetReadyPayloadToJson(_SetReadyPayload instance) =>
    <String, dynamic>{
      'ready': instance.ready,
    };

_SelectGamePayload _$SelectGamePayloadFromJson(Map<String, dynamic> json) =>
    _SelectGamePayload(
      gameId: json['gameId'] as String,
    );

Map<String, dynamic> _$SelectGamePayloadToJson(_SelectGamePayload instance) =>
    <String, dynamic>{
      'gameId': instance.gameId,
    };

_KickPlayerPayload _$KickPlayerPayloadFromJson(Map<String, dynamic> json) =>
    _KickPlayerPayload(
      playerId: json['playerId'] as String,
    );

Map<String, dynamic> _$KickPlayerPayloadToJson(_KickPlayerPayload instance) =>
    <String, dynamic>{
      'playerId': instance.playerId,
    };

_PlayerEventPayload _$PlayerEventPayloadFromJson(Map<String, dynamic> json) =>
    _PlayerEventPayload(
      playerId: json['playerId'] as String,
      nickname: json['nickname'] as String? ?? '',
      reason: json['reason'] as String?,
    );

Map<String, dynamic> _$PlayerEventPayloadToJson(_PlayerEventPayload instance) =>
    <String, dynamic>{
      'playerId': instance.playerId,
      'nickname': instance.nickname,
      if (instance.reason case final value?) 'reason': value,
    };

_RoomClosedPayload _$RoomClosedPayloadFromJson(Map<String, dynamic> json) =>
    _RoomClosedPayload(
      reason: json['reason'] as String? ?? 'host_closed',
    );

Map<String, dynamic> _$RoomClosedPayloadToJson(_RoomClosedPayload instance) =>
    <String, dynamic>{
      'reason': instance.reason,
    };
