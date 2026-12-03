// dart format width=80
// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'payloads.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PlayerProfile {
  String get nickname;
  String get avatarId;

  /// Create a copy of PlayerProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PlayerProfileCopyWith<PlayerProfile> get copyWith =>
      _$PlayerProfileCopyWithImpl<PlayerProfile>(
          this as PlayerProfile, _$identity);

  /// Serializes this PlayerProfile to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PlayerProfile &&
            (identical(other.nickname, nickname) ||
                other.nickname == nickname) &&
            (identical(other.avatarId, avatarId) ||
                other.avatarId == avatarId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, nickname, avatarId);

  @override
  String toString() {
    return 'PlayerProfile(nickname: $nickname, avatarId: $avatarId)';
  }
}

/// @nodoc
abstract mixin class $PlayerProfileCopyWith<$Res> {
  factory $PlayerProfileCopyWith(
          PlayerProfile value, $Res Function(PlayerProfile) _then) =
      _$PlayerProfileCopyWithImpl;
  @useResult
  $Res call({String nickname, String avatarId});
}

/// @nodoc
class _$PlayerProfileCopyWithImpl<$Res>
    implements $PlayerProfileCopyWith<$Res> {
  _$PlayerProfileCopyWithImpl(this._self, this._then);

  final PlayerProfile _self;
  final $Res Function(PlayerProfile) _then;

  /// Create a copy of PlayerProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? nickname = null,
    Object? avatarId = null,
  }) {
    return _then(_self.copyWith(
      nickname: null == nickname
          ? _self.nickname
          : nickname // ignore: cast_nullable_to_non_nullable
              as String,
      avatarId: null == avatarId
          ? _self.avatarId
          : avatarId // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _PlayerProfile implements PlayerProfile {
  const _PlayerProfile({required this.nickname, required this.avatarId});
  factory _PlayerProfile.fromJson(Map<String, dynamic> json) =>
      _$PlayerProfileFromJson(json);

  @override
  final String nickname;
  @override
  final String avatarId;

  /// Create a copy of PlayerProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$PlayerProfileCopyWith<_PlayerProfile> get copyWith =>
      __$PlayerProfileCopyWithImpl<_PlayerProfile>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$PlayerProfileToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _PlayerProfile &&
            (identical(other.nickname, nickname) ||
                other.nickname == nickname) &&
            (identical(other.avatarId, avatarId) ||
                other.avatarId == avatarId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, nickname, avatarId);

  @override
  String toString() {
    return 'PlayerProfile(nickname: $nickname, avatarId: $avatarId)';
  }
}

/// @nodoc
abstract mixin class _$PlayerProfileCopyWith<$Res>
    implements $PlayerProfileCopyWith<$Res> {
  factory _$PlayerProfileCopyWith(
          _PlayerProfile value, $Res Function(_PlayerProfile) _then) =
      __$PlayerProfileCopyWithImpl;
  @override
  @useResult
  $Res call({String nickname, String avatarId});
}

/// @nodoc
class __$PlayerProfileCopyWithImpl<$Res>
    implements _$PlayerProfileCopyWith<$Res> {
  __$PlayerProfileCopyWithImpl(this._self, this._then);

  final _PlayerProfile _self;
  final $Res Function(_PlayerProfile) _then;

  /// Create a copy of PlayerProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? nickname = null,
    Object? avatarId = null,
  }) {
    return _then(_PlayerProfile(
      nickname: null == nickname
          ? _self.nickname
          : nickname // ignore: cast_nullable_to_non_nullable
              as String,
      avatarId: null == avatarId
          ? _self.avatarId
          : avatarId // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
mixin _$JoinRequestPayload {
  /// Join token from the QR invite. Ignored when [hostSecret] is valid.
  String get joinToken;
  PlayerProfile get profile;

  /// Random per-install id; lets the host detect the same device scanning
  /// the QR again (no duplicate player is created).
  String get clientInstanceId;

  /// Only the host's own local client knows this; marks it as host player.
  String? get hostSecret;

  /// Create a copy of JoinRequestPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $JoinRequestPayloadCopyWith<JoinRequestPayload> get copyWith =>
      _$JoinRequestPayloadCopyWithImpl<JoinRequestPayload>(
          this as JoinRequestPayload, _$identity);

  /// Serializes this JoinRequestPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is JoinRequestPayload &&
            (identical(other.joinToken, joinToken) ||
                other.joinToken == joinToken) &&
            (identical(other.profile, profile) || other.profile == profile) &&
            (identical(other.clientInstanceId, clientInstanceId) ||
                other.clientInstanceId == clientInstanceId) &&
            (identical(other.hostSecret, hostSecret) ||
                other.hostSecret == hostSecret));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType, joinToken, profile, clientInstanceId, hostSecret);

  @override
  String toString() {
    return 'JoinRequestPayload(joinToken: $joinToken, profile: $profile, clientInstanceId: $clientInstanceId, hostSecret: $hostSecret)';
  }
}

/// @nodoc
abstract mixin class $JoinRequestPayloadCopyWith<$Res> {
  factory $JoinRequestPayloadCopyWith(
          JoinRequestPayload value, $Res Function(JoinRequestPayload) _then) =
      _$JoinRequestPayloadCopyWithImpl;
  @useResult
  $Res call(
      {String joinToken,
      PlayerProfile profile,
      String clientInstanceId,
      String? hostSecret});

  $PlayerProfileCopyWith<$Res> get profile;
}

/// @nodoc
class _$JoinRequestPayloadCopyWithImpl<$Res>
    implements $JoinRequestPayloadCopyWith<$Res> {
  _$JoinRequestPayloadCopyWithImpl(this._self, this._then);

  final JoinRequestPayload _self;
  final $Res Function(JoinRequestPayload) _then;

  /// Create a copy of JoinRequestPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? joinToken = null,
    Object? profile = null,
    Object? clientInstanceId = null,
    Object? hostSecret = freezed,
  }) {
    return _then(_self.copyWith(
      joinToken: null == joinToken
          ? _self.joinToken
          : joinToken // ignore: cast_nullable_to_non_nullable
              as String,
      profile: null == profile
          ? _self.profile
          : profile // ignore: cast_nullable_to_non_nullable
              as PlayerProfile,
      clientInstanceId: null == clientInstanceId
          ? _self.clientInstanceId
          : clientInstanceId // ignore: cast_nullable_to_non_nullable
              as String,
      hostSecret: freezed == hostSecret
          ? _self.hostSecret
          : hostSecret // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }

  /// Create a copy of JoinRequestPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PlayerProfileCopyWith<$Res> get profile {
    return $PlayerProfileCopyWith<$Res>(_self.profile, (value) {
      return _then(_self.copyWith(profile: value));
    });
  }
}

/// @nodoc
@JsonSerializable()
class _JoinRequestPayload implements JoinRequestPayload {
  const _JoinRequestPayload(
      {required this.joinToken,
      required this.profile,
      required this.clientInstanceId,
      this.hostSecret});
  factory _JoinRequestPayload.fromJson(Map<String, dynamic> json) =>
      _$JoinRequestPayloadFromJson(json);

  /// Join token from the QR invite. Ignored when [hostSecret] is valid.
  @override
  final String joinToken;
  @override
  final PlayerProfile profile;

  /// Random per-install id; lets the host detect the same device scanning
  /// the QR again (no duplicate player is created).
  @override
  final String clientInstanceId;

  /// Only the host's own local client knows this; marks it as host player.
  @override
  final String? hostSecret;

  /// Create a copy of JoinRequestPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$JoinRequestPayloadCopyWith<_JoinRequestPayload> get copyWith =>
      __$JoinRequestPayloadCopyWithImpl<_JoinRequestPayload>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$JoinRequestPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _JoinRequestPayload &&
            (identical(other.joinToken, joinToken) ||
                other.joinToken == joinToken) &&
            (identical(other.profile, profile) || other.profile == profile) &&
            (identical(other.clientInstanceId, clientInstanceId) ||
                other.clientInstanceId == clientInstanceId) &&
            (identical(other.hostSecret, hostSecret) ||
                other.hostSecret == hostSecret));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType, joinToken, profile, clientInstanceId, hostSecret);

  @override
  String toString() {
    return 'JoinRequestPayload(joinToken: $joinToken, profile: $profile, clientInstanceId: $clientInstanceId, hostSecret: $hostSecret)';
  }
}

/// @nodoc
abstract mixin class _$JoinRequestPayloadCopyWith<$Res>
    implements $JoinRequestPayloadCopyWith<$Res> {
  factory _$JoinRequestPayloadCopyWith(
          _JoinRequestPayload value, $Res Function(_JoinRequestPayload) _then) =
      __$JoinRequestPayloadCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String joinToken,
      PlayerProfile profile,
      String clientInstanceId,
      String? hostSecret});

  @override
  $PlayerProfileCopyWith<$Res> get profile;
}

/// @nodoc
class __$JoinRequestPayloadCopyWithImpl<$Res>
    implements _$JoinRequestPayloadCopyWith<$Res> {
  __$JoinRequestPayloadCopyWithImpl(this._self, this._then);

  final _JoinRequestPayload _self;
  final $Res Function(_JoinRequestPayload) _then;

  /// Create a copy of JoinRequestPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? joinToken = null,
    Object? profile = null,
    Object? clientInstanceId = null,
    Object? hostSecret = freezed,
  }) {
    return _then(_JoinRequestPayload(
      joinToken: null == joinToken
          ? _self.joinToken
          : joinToken // ignore: cast_nullable_to_non_nullable
              as String,
      profile: null == profile
          ? _self.profile
          : profile // ignore: cast_nullable_to_non_nullable
              as PlayerProfile,
      clientInstanceId: null == clientInstanceId
          ? _self.clientInstanceId
          : clientInstanceId // ignore: cast_nullable_to_non_nullable
              as String,
      hostSecret: freezed == hostSecret
          ? _self.hostSecret
          : hostSecret // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }

  /// Create a copy of JoinRequestPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PlayerProfileCopyWith<$Res> get profile {
    return $PlayerProfileCopyWith<$Res>(_self.profile, (value) {
      return _then(_self.copyWith(profile: value));
    });
  }
}

/// @nodoc
mixin _$JoinAcceptedPayload {
  String get playerId;
  String get reconnectToken;
  bool get isHost;
  RoomSnapshot get room;

  /// Create a copy of JoinAcceptedPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $JoinAcceptedPayloadCopyWith<JoinAcceptedPayload> get copyWith =>
      _$JoinAcceptedPayloadCopyWithImpl<JoinAcceptedPayload>(
          this as JoinAcceptedPayload, _$identity);

  /// Serializes this JoinAcceptedPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is JoinAcceptedPayload &&
            (identical(other.playerId, playerId) ||
                other.playerId == playerId) &&
            (identical(other.reconnectToken, reconnectToken) ||
                other.reconnectToken == reconnectToken) &&
            (identical(other.isHost, isHost) || other.isHost == isHost) &&
            (identical(other.room, room) || other.room == room));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, playerId, reconnectToken, isHost, room);

  @override
  String toString() {
    return 'JoinAcceptedPayload(playerId: $playerId, reconnectToken: $reconnectToken, isHost: $isHost, room: $room)';
  }
}

/// @nodoc
abstract mixin class $JoinAcceptedPayloadCopyWith<$Res> {
  factory $JoinAcceptedPayloadCopyWith(
          JoinAcceptedPayload value, $Res Function(JoinAcceptedPayload) _then) =
      _$JoinAcceptedPayloadCopyWithImpl;
  @useResult
  $Res call(
      {String playerId, String reconnectToken, bool isHost, RoomSnapshot room});

  $RoomSnapshotCopyWith<$Res> get room;
}

/// @nodoc
class _$JoinAcceptedPayloadCopyWithImpl<$Res>
    implements $JoinAcceptedPayloadCopyWith<$Res> {
  _$JoinAcceptedPayloadCopyWithImpl(this._self, this._then);

  final JoinAcceptedPayload _self;
  final $Res Function(JoinAcceptedPayload) _then;

  /// Create a copy of JoinAcceptedPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? playerId = null,
    Object? reconnectToken = null,
    Object? isHost = null,
    Object? room = null,
  }) {
    return _then(_self.copyWith(
      playerId: null == playerId
          ? _self.playerId
          : playerId // ignore: cast_nullable_to_non_nullable
              as String,
      reconnectToken: null == reconnectToken
          ? _self.reconnectToken
          : reconnectToken // ignore: cast_nullable_to_non_nullable
              as String,
      isHost: null == isHost
          ? _self.isHost
          : isHost // ignore: cast_nullable_to_non_nullable
              as bool,
      room: null == room
          ? _self.room
          : room // ignore: cast_nullable_to_non_nullable
              as RoomSnapshot,
    ));
  }

  /// Create a copy of JoinAcceptedPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RoomSnapshotCopyWith<$Res> get room {
    return $RoomSnapshotCopyWith<$Res>(_self.room, (value) {
      return _then(_self.copyWith(room: value));
    });
  }
}

/// @nodoc
@JsonSerializable()
class _JoinAcceptedPayload implements JoinAcceptedPayload {
  const _JoinAcceptedPayload(
      {required this.playerId,
      required this.reconnectToken,
      required this.isHost,
      required this.room});
  factory _JoinAcceptedPayload.fromJson(Map<String, dynamic> json) =>
      _$JoinAcceptedPayloadFromJson(json);

  @override
  final String playerId;
  @override
  final String reconnectToken;
  @override
  final bool isHost;
  @override
  final RoomSnapshot room;

  /// Create a copy of JoinAcceptedPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$JoinAcceptedPayloadCopyWith<_JoinAcceptedPayload> get copyWith =>
      __$JoinAcceptedPayloadCopyWithImpl<_JoinAcceptedPayload>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$JoinAcceptedPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _JoinAcceptedPayload &&
            (identical(other.playerId, playerId) ||
                other.playerId == playerId) &&
            (identical(other.reconnectToken, reconnectToken) ||
                other.reconnectToken == reconnectToken) &&
            (identical(other.isHost, isHost) || other.isHost == isHost) &&
            (identical(other.room, room) || other.room == room));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, playerId, reconnectToken, isHost, room);

  @override
  String toString() {
    return 'JoinAcceptedPayload(playerId: $playerId, reconnectToken: $reconnectToken, isHost: $isHost, room: $room)';
  }
}

/// @nodoc
abstract mixin class _$JoinAcceptedPayloadCopyWith<$Res>
    implements $JoinAcceptedPayloadCopyWith<$Res> {
  factory _$JoinAcceptedPayloadCopyWith(_JoinAcceptedPayload value,
          $Res Function(_JoinAcceptedPayload) _then) =
      __$JoinAcceptedPayloadCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String playerId, String reconnectToken, bool isHost, RoomSnapshot room});

  @override
  $RoomSnapshotCopyWith<$Res> get room;
}

/// @nodoc
class __$JoinAcceptedPayloadCopyWithImpl<$Res>
    implements _$JoinAcceptedPayloadCopyWith<$Res> {
  __$JoinAcceptedPayloadCopyWithImpl(this._self, this._then);

  final _JoinAcceptedPayload _self;
  final $Res Function(_JoinAcceptedPayload) _then;

  /// Create a copy of JoinAcceptedPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? playerId = null,
    Object? reconnectToken = null,
    Object? isHost = null,
    Object? room = null,
  }) {
    return _then(_JoinAcceptedPayload(
      playerId: null == playerId
          ? _self.playerId
          : playerId // ignore: cast_nullable_to_non_nullable
              as String,
      reconnectToken: null == reconnectToken
          ? _self.reconnectToken
          : reconnectToken // ignore: cast_nullable_to_non_nullable
              as String,
      isHost: null == isHost
          ? _self.isHost
          : isHost // ignore: cast_nullable_to_non_nullable
              as bool,
      room: null == room
          ? _self.room
          : room // ignore: cast_nullable_to_non_nullable
              as RoomSnapshot,
    ));
  }

  /// Create a copy of JoinAcceptedPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RoomSnapshotCopyWith<$Res> get room {
    return $RoomSnapshotCopyWith<$Res>(_self.room, (value) {
      return _then(_self.copyWith(room: value));
    });
  }
}

/// @nodoc
mixin _$ErrorPayload {
  /// Wire value of ErrorCode.
  String get code;
  String get message;

  /// messageId / commandId of the offending message, if any.
  String? get relatesTo;

  /// Create a copy of ErrorPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ErrorPayloadCopyWith<ErrorPayload> get copyWith =>
      _$ErrorPayloadCopyWithImpl<ErrorPayload>(
          this as ErrorPayload, _$identity);

  /// Serializes this ErrorPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ErrorPayload &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.relatesTo, relatesTo) ||
                other.relatesTo == relatesTo));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, code, message, relatesTo);

  @override
  String toString() {
    return 'ErrorPayload(code: $code, message: $message, relatesTo: $relatesTo)';
  }
}

/// @nodoc
abstract mixin class $ErrorPayloadCopyWith<$Res> {
  factory $ErrorPayloadCopyWith(
          ErrorPayload value, $Res Function(ErrorPayload) _then) =
      _$ErrorPayloadCopyWithImpl;
  @useResult
  $Res call({String code, String message, String? relatesTo});
}

/// @nodoc
class _$ErrorPayloadCopyWithImpl<$Res> implements $ErrorPayloadCopyWith<$Res> {
  _$ErrorPayloadCopyWithImpl(this._self, this._then);

  final ErrorPayload _self;
  final $Res Function(ErrorPayload) _then;

  /// Create a copy of ErrorPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? code = null,
    Object? message = null,
    Object? relatesTo = freezed,
  }) {
    return _then(_self.copyWith(
      code: null == code
          ? _self.code
          : code // ignore: cast_nullable_to_non_nullable
              as String,
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
      relatesTo: freezed == relatesTo
          ? _self.relatesTo
          : relatesTo // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _ErrorPayload implements ErrorPayload {
  const _ErrorPayload({required this.code, this.message = '', this.relatesTo});
  factory _ErrorPayload.fromJson(Map<String, dynamic> json) =>
      _$ErrorPayloadFromJson(json);

  /// Wire value of ErrorCode.
  @override
  final String code;
  @override
  @JsonKey()
  final String message;

  /// messageId / commandId of the offending message, if any.
  @override
  final String? relatesTo;

  /// Create a copy of ErrorPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ErrorPayloadCopyWith<_ErrorPayload> get copyWith =>
      __$ErrorPayloadCopyWithImpl<_ErrorPayload>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$ErrorPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ErrorPayload &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.relatesTo, relatesTo) ||
                other.relatesTo == relatesTo));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, code, message, relatesTo);

  @override
  String toString() {
    return 'ErrorPayload(code: $code, message: $message, relatesTo: $relatesTo)';
  }
}

/// @nodoc
abstract mixin class _$ErrorPayloadCopyWith<$Res>
    implements $ErrorPayloadCopyWith<$Res> {
  factory _$ErrorPayloadCopyWith(
          _ErrorPayload value, $Res Function(_ErrorPayload) _then) =
      __$ErrorPayloadCopyWithImpl;
  @override
  @useResult
  $Res call({String code, String message, String? relatesTo});
}

/// @nodoc
class __$ErrorPayloadCopyWithImpl<$Res>
    implements _$ErrorPayloadCopyWith<$Res> {
  __$ErrorPayloadCopyWithImpl(this._self, this._then);

  final _ErrorPayload _self;
  final $Res Function(_ErrorPayload) _then;

  /// Create a copy of ErrorPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? code = null,
    Object? message = null,
    Object? relatesTo = freezed,
  }) {
    return _then(_ErrorPayload(
      code: null == code
          ? _self.code
          : code // ignore: cast_nullable_to_non_nullable
              as String,
      message: null == message
          ? _self.message
          : message // ignore: cast_nullable_to_non_nullable
              as String,
      relatesTo: freezed == relatesTo
          ? _self.relatesTo
          : relatesTo // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
mixin _$ReconnectRequestPayload {
  String get playerId;
  String get reconnectToken;
  String get clientInstanceId;
  int get lastReceivedSequence;
  int get stateVersion;

  /// Create a copy of ReconnectRequestPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ReconnectRequestPayloadCopyWith<ReconnectRequestPayload> get copyWith =>
      _$ReconnectRequestPayloadCopyWithImpl<ReconnectRequestPayload>(
          this as ReconnectRequestPayload, _$identity);

  /// Serializes this ReconnectRequestPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ReconnectRequestPayload &&
            (identical(other.playerId, playerId) ||
                other.playerId == playerId) &&
            (identical(other.reconnectToken, reconnectToken) ||
                other.reconnectToken == reconnectToken) &&
            (identical(other.clientInstanceId, clientInstanceId) ||
                other.clientInstanceId == clientInstanceId) &&
            (identical(other.lastReceivedSequence, lastReceivedSequence) ||
                other.lastReceivedSequence == lastReceivedSequence) &&
            (identical(other.stateVersion, stateVersion) ||
                other.stateVersion == stateVersion));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, playerId, reconnectToken,
      clientInstanceId, lastReceivedSequence, stateVersion);

  @override
  String toString() {
    return 'ReconnectRequestPayload(playerId: $playerId, reconnectToken: $reconnectToken, clientInstanceId: $clientInstanceId, lastReceivedSequence: $lastReceivedSequence, stateVersion: $stateVersion)';
  }
}

/// @nodoc
abstract mixin class $ReconnectRequestPayloadCopyWith<$Res> {
  factory $ReconnectRequestPayloadCopyWith(ReconnectRequestPayload value,
          $Res Function(ReconnectRequestPayload) _then) =
      _$ReconnectRequestPayloadCopyWithImpl;
  @useResult
  $Res call(
      {String playerId,
      String reconnectToken,
      String clientInstanceId,
      int lastReceivedSequence,
      int stateVersion});
}

/// @nodoc
class _$ReconnectRequestPayloadCopyWithImpl<$Res>
    implements $ReconnectRequestPayloadCopyWith<$Res> {
  _$ReconnectRequestPayloadCopyWithImpl(this._self, this._then);

  final ReconnectRequestPayload _self;
  final $Res Function(ReconnectRequestPayload) _then;

  /// Create a copy of ReconnectRequestPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? playerId = null,
    Object? reconnectToken = null,
    Object? clientInstanceId = null,
    Object? lastReceivedSequence = null,
    Object? stateVersion = null,
  }) {
    return _then(_self.copyWith(
      playerId: null == playerId
          ? _self.playerId
          : playerId // ignore: cast_nullable_to_non_nullable
              as String,
      reconnectToken: null == reconnectToken
          ? _self.reconnectToken
          : reconnectToken // ignore: cast_nullable_to_non_nullable
              as String,
      clientInstanceId: null == clientInstanceId
          ? _self.clientInstanceId
          : clientInstanceId // ignore: cast_nullable_to_non_nullable
              as String,
      lastReceivedSequence: null == lastReceivedSequence
          ? _self.lastReceivedSequence
          : lastReceivedSequence // ignore: cast_nullable_to_non_nullable
              as int,
      stateVersion: null == stateVersion
          ? _self.stateVersion
          : stateVersion // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _ReconnectRequestPayload implements ReconnectRequestPayload {
  const _ReconnectRequestPayload(
      {required this.playerId,
      required this.reconnectToken,
      required this.clientInstanceId,
      this.lastReceivedSequence = 0,
      this.stateVersion = 0});
  factory _ReconnectRequestPayload.fromJson(Map<String, dynamic> json) =>
      _$ReconnectRequestPayloadFromJson(json);

  @override
  final String playerId;
  @override
  final String reconnectToken;
  @override
  final String clientInstanceId;
  @override
  @JsonKey()
  final int lastReceivedSequence;
  @override
  @JsonKey()
  final int stateVersion;

  /// Create a copy of ReconnectRequestPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ReconnectRequestPayloadCopyWith<_ReconnectRequestPayload> get copyWith =>
      __$ReconnectRequestPayloadCopyWithImpl<_ReconnectRequestPayload>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$ReconnectRequestPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ReconnectRequestPayload &&
            (identical(other.playerId, playerId) ||
                other.playerId == playerId) &&
            (identical(other.reconnectToken, reconnectToken) ||
                other.reconnectToken == reconnectToken) &&
            (identical(other.clientInstanceId, clientInstanceId) ||
                other.clientInstanceId == clientInstanceId) &&
            (identical(other.lastReceivedSequence, lastReceivedSequence) ||
                other.lastReceivedSequence == lastReceivedSequence) &&
            (identical(other.stateVersion, stateVersion) ||
                other.stateVersion == stateVersion));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, playerId, reconnectToken,
      clientInstanceId, lastReceivedSequence, stateVersion);

  @override
  String toString() {
    return 'ReconnectRequestPayload(playerId: $playerId, reconnectToken: $reconnectToken, clientInstanceId: $clientInstanceId, lastReceivedSequence: $lastReceivedSequence, stateVersion: $stateVersion)';
  }
}

/// @nodoc
abstract mixin class _$ReconnectRequestPayloadCopyWith<$Res>
    implements $ReconnectRequestPayloadCopyWith<$Res> {
  factory _$ReconnectRequestPayloadCopyWith(_ReconnectRequestPayload value,
          $Res Function(_ReconnectRequestPayload) _then) =
      __$ReconnectRequestPayloadCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String playerId,
      String reconnectToken,
      String clientInstanceId,
      int lastReceivedSequence,
      int stateVersion});
}

/// @nodoc
class __$ReconnectRequestPayloadCopyWithImpl<$Res>
    implements _$ReconnectRequestPayloadCopyWith<$Res> {
  __$ReconnectRequestPayloadCopyWithImpl(this._self, this._then);

  final _ReconnectRequestPayload _self;
  final $Res Function(_ReconnectRequestPayload) _then;

  /// Create a copy of ReconnectRequestPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? playerId = null,
    Object? reconnectToken = null,
    Object? clientInstanceId = null,
    Object? lastReceivedSequence = null,
    Object? stateVersion = null,
  }) {
    return _then(_ReconnectRequestPayload(
      playerId: null == playerId
          ? _self.playerId
          : playerId // ignore: cast_nullable_to_non_nullable
              as String,
      reconnectToken: null == reconnectToken
          ? _self.reconnectToken
          : reconnectToken // ignore: cast_nullable_to_non_nullable
              as String,
      clientInstanceId: null == clientInstanceId
          ? _self.clientInstanceId
          : clientInstanceId // ignore: cast_nullable_to_non_nullable
              as String,
      lastReceivedSequence: null == lastReceivedSequence
          ? _self.lastReceivedSequence
          : lastReceivedSequence // ignore: cast_nullable_to_non_nullable
              as int,
      stateVersion: null == stateVersion
          ? _self.stateVersion
          : stateVersion // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// @nodoc
mixin _$PlayerSummary {
  String get playerId;
  String get nickname;
  String get avatarId;
  bool get isHost;
  bool get ready;
  PlayerConnection get connection;

  /// Physical seat index once seating is confirmed/claimed, else null.
  int? get seatIndex;

  /// Create a copy of PlayerSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PlayerSummaryCopyWith<PlayerSummary> get copyWith =>
      _$PlayerSummaryCopyWithImpl<PlayerSummary>(
          this as PlayerSummary, _$identity);

  /// Serializes this PlayerSummary to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PlayerSummary &&
            (identical(other.playerId, playerId) ||
                other.playerId == playerId) &&
            (identical(other.nickname, nickname) ||
                other.nickname == nickname) &&
            (identical(other.avatarId, avatarId) ||
                other.avatarId == avatarId) &&
            (identical(other.isHost, isHost) || other.isHost == isHost) &&
            (identical(other.ready, ready) || other.ready == ready) &&
            (identical(other.connection, connection) ||
                other.connection == connection) &&
            (identical(other.seatIndex, seatIndex) ||
                other.seatIndex == seatIndex));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, playerId, nickname, avatarId,
      isHost, ready, connection, seatIndex);

  @override
  String toString() {
    return 'PlayerSummary(playerId: $playerId, nickname: $nickname, avatarId: $avatarId, isHost: $isHost, ready: $ready, connection: $connection, seatIndex: $seatIndex)';
  }
}

/// @nodoc
abstract mixin class $PlayerSummaryCopyWith<$Res> {
  factory $PlayerSummaryCopyWith(
          PlayerSummary value, $Res Function(PlayerSummary) _then) =
      _$PlayerSummaryCopyWithImpl;
  @useResult
  $Res call(
      {String playerId,
      String nickname,
      String avatarId,
      bool isHost,
      bool ready,
      PlayerConnection connection,
      int? seatIndex});
}

/// @nodoc
class _$PlayerSummaryCopyWithImpl<$Res>
    implements $PlayerSummaryCopyWith<$Res> {
  _$PlayerSummaryCopyWithImpl(this._self, this._then);

  final PlayerSummary _self;
  final $Res Function(PlayerSummary) _then;

  /// Create a copy of PlayerSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? playerId = null,
    Object? nickname = null,
    Object? avatarId = null,
    Object? isHost = null,
    Object? ready = null,
    Object? connection = null,
    Object? seatIndex = freezed,
  }) {
    return _then(_self.copyWith(
      playerId: null == playerId
          ? _self.playerId
          : playerId // ignore: cast_nullable_to_non_nullable
              as String,
      nickname: null == nickname
          ? _self.nickname
          : nickname // ignore: cast_nullable_to_non_nullable
              as String,
      avatarId: null == avatarId
          ? _self.avatarId
          : avatarId // ignore: cast_nullable_to_non_nullable
              as String,
      isHost: null == isHost
          ? _self.isHost
          : isHost // ignore: cast_nullable_to_non_nullable
              as bool,
      ready: null == ready
          ? _self.ready
          : ready // ignore: cast_nullable_to_non_nullable
              as bool,
      connection: null == connection
          ? _self.connection
          : connection // ignore: cast_nullable_to_non_nullable
              as PlayerConnection,
      seatIndex: freezed == seatIndex
          ? _self.seatIndex
          : seatIndex // ignore: cast_nullable_to_non_nullable
              as int?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _PlayerSummary implements PlayerSummary {
  const _PlayerSummary(
      {required this.playerId,
      required this.nickname,
      required this.avatarId,
      this.isHost = false,
      this.ready = false,
      this.connection = PlayerConnection.connected,
      this.seatIndex});
  factory _PlayerSummary.fromJson(Map<String, dynamic> json) =>
      _$PlayerSummaryFromJson(json);

  @override
  final String playerId;
  @override
  final String nickname;
  @override
  final String avatarId;
  @override
  @JsonKey()
  final bool isHost;
  @override
  @JsonKey()
  final bool ready;
  @override
  @JsonKey()
  final PlayerConnection connection;

  /// Physical seat index once seating is confirmed/claimed, else null.
  @override
  final int? seatIndex;

  /// Create a copy of PlayerSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$PlayerSummaryCopyWith<_PlayerSummary> get copyWith =>
      __$PlayerSummaryCopyWithImpl<_PlayerSummary>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$PlayerSummaryToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _PlayerSummary &&
            (identical(other.playerId, playerId) ||
                other.playerId == playerId) &&
            (identical(other.nickname, nickname) ||
                other.nickname == nickname) &&
            (identical(other.avatarId, avatarId) ||
                other.avatarId == avatarId) &&
            (identical(other.isHost, isHost) || other.isHost == isHost) &&
            (identical(other.ready, ready) || other.ready == ready) &&
            (identical(other.connection, connection) ||
                other.connection == connection) &&
            (identical(other.seatIndex, seatIndex) ||
                other.seatIndex == seatIndex));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, playerId, nickname, avatarId,
      isHost, ready, connection, seatIndex);

  @override
  String toString() {
    return 'PlayerSummary(playerId: $playerId, nickname: $nickname, avatarId: $avatarId, isHost: $isHost, ready: $ready, connection: $connection, seatIndex: $seatIndex)';
  }
}

/// @nodoc
abstract mixin class _$PlayerSummaryCopyWith<$Res>
    implements $PlayerSummaryCopyWith<$Res> {
  factory _$PlayerSummaryCopyWith(
          _PlayerSummary value, $Res Function(_PlayerSummary) _then) =
      __$PlayerSummaryCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String playerId,
      String nickname,
      String avatarId,
      bool isHost,
      bool ready,
      PlayerConnection connection,
      int? seatIndex});
}

/// @nodoc
class __$PlayerSummaryCopyWithImpl<$Res>
    implements _$PlayerSummaryCopyWith<$Res> {
  __$PlayerSummaryCopyWithImpl(this._self, this._then);

  final _PlayerSummary _self;
  final $Res Function(_PlayerSummary) _then;

  /// Create a copy of PlayerSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? playerId = null,
    Object? nickname = null,
    Object? avatarId = null,
    Object? isHost = null,
    Object? ready = null,
    Object? connection = null,
    Object? seatIndex = freezed,
  }) {
    return _then(_PlayerSummary(
      playerId: null == playerId
          ? _self.playerId
          : playerId // ignore: cast_nullable_to_non_nullable
              as String,
      nickname: null == nickname
          ? _self.nickname
          : nickname // ignore: cast_nullable_to_non_nullable
              as String,
      avatarId: null == avatarId
          ? _self.avatarId
          : avatarId // ignore: cast_nullable_to_non_nullable
              as String,
      isHost: null == isHost
          ? _self.isHost
          : isHost // ignore: cast_nullable_to_non_nullable
              as bool,
      ready: null == ready
          ? _self.ready
          : ready // ignore: cast_nullable_to_non_nullable
              as bool,
      connection: null == connection
          ? _self.connection
          : connection // ignore: cast_nullable_to_non_nullable
              as PlayerConnection,
      seatIndex: freezed == seatIndex
          ? _self.seatIndex
          : seatIndex // ignore: cast_nullable_to_non_nullable
              as int?,
    ));
  }
}

/// @nodoc
mixin _$SeatingState {
  bool get active;
  List<String> get order;
  bool get confirmed;

  /// Create a copy of SeatingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SeatingStateCopyWith<SeatingState> get copyWith =>
      _$SeatingStateCopyWithImpl<SeatingState>(
          this as SeatingState, _$identity);

  /// Serializes this SeatingState to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SeatingState &&
            (identical(other.active, active) || other.active == active) &&
            const DeepCollectionEquality().equals(other.order, order) &&
            (identical(other.confirmed, confirmed) ||
                other.confirmed == confirmed));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, active,
      const DeepCollectionEquality().hash(order), confirmed);

  @override
  String toString() {
    return 'SeatingState(active: $active, order: $order, confirmed: $confirmed)';
  }
}

/// @nodoc
abstract mixin class $SeatingStateCopyWith<$Res> {
  factory $SeatingStateCopyWith(
          SeatingState value, $Res Function(SeatingState) _then) =
      _$SeatingStateCopyWithImpl;
  @useResult
  $Res call({bool active, List<String> order, bool confirmed});
}

/// @nodoc
class _$SeatingStateCopyWithImpl<$Res> implements $SeatingStateCopyWith<$Res> {
  _$SeatingStateCopyWithImpl(this._self, this._then);

  final SeatingState _self;
  final $Res Function(SeatingState) _then;

  /// Create a copy of SeatingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? active = null,
    Object? order = null,
    Object? confirmed = null,
  }) {
    return _then(_self.copyWith(
      active: null == active
          ? _self.active
          : active // ignore: cast_nullable_to_non_nullable
              as bool,
      order: null == order
          ? _self.order
          : order // ignore: cast_nullable_to_non_nullable
              as List<String>,
      confirmed: null == confirmed
          ? _self.confirmed
          : confirmed // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _SeatingState implements SeatingState {
  const _SeatingState(
      {this.active = false,
      final List<String> order = const <String>[],
      this.confirmed = false})
      : _order = order;
  factory _SeatingState.fromJson(Map<String, dynamic> json) =>
      _$SeatingStateFromJson(json);

  @override
  @JsonKey()
  final bool active;
  final List<String> _order;
  @override
  @JsonKey()
  List<String> get order {
    if (_order is EqualUnmodifiableListView) return _order;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_order);
  }

  @override
  @JsonKey()
  final bool confirmed;

  /// Create a copy of SeatingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$SeatingStateCopyWith<_SeatingState> get copyWith =>
      __$SeatingStateCopyWithImpl<_SeatingState>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$SeatingStateToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _SeatingState &&
            (identical(other.active, active) || other.active == active) &&
            const DeepCollectionEquality().equals(other._order, _order) &&
            (identical(other.confirmed, confirmed) ||
                other.confirmed == confirmed));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, active,
      const DeepCollectionEquality().hash(_order), confirmed);

  @override
  String toString() {
    return 'SeatingState(active: $active, order: $order, confirmed: $confirmed)';
  }
}

/// @nodoc
abstract mixin class _$SeatingStateCopyWith<$Res>
    implements $SeatingStateCopyWith<$Res> {
  factory _$SeatingStateCopyWith(
          _SeatingState value, $Res Function(_SeatingState) _then) =
      __$SeatingStateCopyWithImpl;
  @override
  @useResult
  $Res call({bool active, List<String> order, bool confirmed});
}

/// @nodoc
class __$SeatingStateCopyWithImpl<$Res>
    implements _$SeatingStateCopyWith<$Res> {
  __$SeatingStateCopyWithImpl(this._self, this._then);

  final _SeatingState _self;
  final $Res Function(_SeatingState) _then;

  /// Create a copy of SeatingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? active = null,
    Object? order = null,
    Object? confirmed = null,
  }) {
    return _then(_SeatingState(
      active: null == active
          ? _self.active
          : active // ignore: cast_nullable_to_non_nullable
              as bool,
      order: null == order
          ? _self._order
          : order // ignore: cast_nullable_to_non_nullable
              as List<String>,
      confirmed: null == confirmed
          ? _self.confirmed
          : confirmed // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// @nodoc
mixin _$GameSessionSummary {
  String get sessionId;
  String get gameId;
  int get gameVersion;
  GameSessionStatus get status;

  /// Public (non secret) game state; shape owned by the game module.
  Map<String, dynamic> get publicState;

  /// Host-managed animation input lock (epoch ms), if any.
  int? get inputLockedUntil;

  /// Create a copy of GameSessionSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $GameSessionSummaryCopyWith<GameSessionSummary> get copyWith =>
      _$GameSessionSummaryCopyWithImpl<GameSessionSummary>(
          this as GameSessionSummary, _$identity);

  /// Serializes this GameSessionSummary to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is GameSessionSummary &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.gameId, gameId) || other.gameId == gameId) &&
            (identical(other.gameVersion, gameVersion) ||
                other.gameVersion == gameVersion) &&
            (identical(other.status, status) || other.status == status) &&
            const DeepCollectionEquality()
                .equals(other.publicState, publicState) &&
            (identical(other.inputLockedUntil, inputLockedUntil) ||
                other.inputLockedUntil == inputLockedUntil));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      sessionId,
      gameId,
      gameVersion,
      status,
      const DeepCollectionEquality().hash(publicState),
      inputLockedUntil);

  @override
  String toString() {
    return 'GameSessionSummary(sessionId: $sessionId, gameId: $gameId, gameVersion: $gameVersion, status: $status, publicState: $publicState, inputLockedUntil: $inputLockedUntil)';
  }
}

/// @nodoc
abstract mixin class $GameSessionSummaryCopyWith<$Res> {
  factory $GameSessionSummaryCopyWith(
          GameSessionSummary value, $Res Function(GameSessionSummary) _then) =
      _$GameSessionSummaryCopyWithImpl;
  @useResult
  $Res call(
      {String sessionId,
      String gameId,
      int gameVersion,
      GameSessionStatus status,
      Map<String, dynamic> publicState,
      int? inputLockedUntil});
}

/// @nodoc
class _$GameSessionSummaryCopyWithImpl<$Res>
    implements $GameSessionSummaryCopyWith<$Res> {
  _$GameSessionSummaryCopyWithImpl(this._self, this._then);

  final GameSessionSummary _self;
  final $Res Function(GameSessionSummary) _then;

  /// Create a copy of GameSessionSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? sessionId = null,
    Object? gameId = null,
    Object? gameVersion = null,
    Object? status = null,
    Object? publicState = null,
    Object? inputLockedUntil = freezed,
  }) {
    return _then(_self.copyWith(
      sessionId: null == sessionId
          ? _self.sessionId
          : sessionId // ignore: cast_nullable_to_non_nullable
              as String,
      gameId: null == gameId
          ? _self.gameId
          : gameId // ignore: cast_nullable_to_non_nullable
              as String,
      gameVersion: null == gameVersion
          ? _self.gameVersion
          : gameVersion // ignore: cast_nullable_to_non_nullable
              as int,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as GameSessionStatus,
      publicState: null == publicState
          ? _self.publicState
          : publicState // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>,
      inputLockedUntil: freezed == inputLockedUntil
          ? _self.inputLockedUntil
          : inputLockedUntil // ignore: cast_nullable_to_non_nullable
              as int?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _GameSessionSummary implements GameSessionSummary {
  const _GameSessionSummary(
      {required this.sessionId,
      required this.gameId,
      required this.gameVersion,
      required this.status,
      final Map<String, dynamic> publicState = const <String, dynamic>{},
      this.inputLockedUntil})
      : _publicState = publicState;
  factory _GameSessionSummary.fromJson(Map<String, dynamic> json) =>
      _$GameSessionSummaryFromJson(json);

  @override
  final String sessionId;
  @override
  final String gameId;
  @override
  final int gameVersion;
  @override
  final GameSessionStatus status;

  /// Public (non secret) game state; shape owned by the game module.
  final Map<String, dynamic> _publicState;

  /// Public (non secret) game state; shape owned by the game module.
  @override
  @JsonKey()
  Map<String, dynamic> get publicState {
    if (_publicState is EqualUnmodifiableMapView) return _publicState;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_publicState);
  }

  /// Host-managed animation input lock (epoch ms), if any.
  @override
  final int? inputLockedUntil;

  /// Create a copy of GameSessionSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$GameSessionSummaryCopyWith<_GameSessionSummary> get copyWith =>
      __$GameSessionSummaryCopyWithImpl<_GameSessionSummary>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$GameSessionSummaryToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _GameSessionSummary &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.gameId, gameId) || other.gameId == gameId) &&
            (identical(other.gameVersion, gameVersion) ||
                other.gameVersion == gameVersion) &&
            (identical(other.status, status) || other.status == status) &&
            const DeepCollectionEquality()
                .equals(other._publicState, _publicState) &&
            (identical(other.inputLockedUntil, inputLockedUntil) ||
                other.inputLockedUntil == inputLockedUntil));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      sessionId,
      gameId,
      gameVersion,
      status,
      const DeepCollectionEquality().hash(_publicState),
      inputLockedUntil);

  @override
  String toString() {
    return 'GameSessionSummary(sessionId: $sessionId, gameId: $gameId, gameVersion: $gameVersion, status: $status, publicState: $publicState, inputLockedUntil: $inputLockedUntil)';
  }
}

/// @nodoc
abstract mixin class _$GameSessionSummaryCopyWith<$Res>
    implements $GameSessionSummaryCopyWith<$Res> {
  factory _$GameSessionSummaryCopyWith(
          _GameSessionSummary value, $Res Function(_GameSessionSummary) _then) =
      __$GameSessionSummaryCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String sessionId,
      String gameId,
      int gameVersion,
      GameSessionStatus status,
      Map<String, dynamic> publicState,
      int? inputLockedUntil});
}

/// @nodoc
class __$GameSessionSummaryCopyWithImpl<$Res>
    implements _$GameSessionSummaryCopyWith<$Res> {
  __$GameSessionSummaryCopyWithImpl(this._self, this._then);

  final _GameSessionSummary _self;
  final $Res Function(_GameSessionSummary) _then;

  /// Create a copy of GameSessionSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? sessionId = null,
    Object? gameId = null,
    Object? gameVersion = null,
    Object? status = null,
    Object? publicState = null,
    Object? inputLockedUntil = freezed,
  }) {
    return _then(_GameSessionSummary(
      sessionId: null == sessionId
          ? _self.sessionId
          : sessionId // ignore: cast_nullable_to_non_nullable
              as String,
      gameId: null == gameId
          ? _self.gameId
          : gameId // ignore: cast_nullable_to_non_nullable
              as String,
      gameVersion: null == gameVersion
          ? _self.gameVersion
          : gameVersion // ignore: cast_nullable_to_non_nullable
              as int,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as GameSessionStatus,
      publicState: null == publicState
          ? _self._publicState
          : publicState // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>,
      inputLockedUntil: freezed == inputLockedUntil
          ? _self.inputLockedUntil
          : inputLockedUntil // ignore: cast_nullable_to_non_nullable
              as int?,
    ));
  }
}

/// @nodoc
mixin _$PauseInfo {
  /// 'player_disconnected' | 'host_background' | 'host_request'
  String get reason;
  List<String> get waitingForPlayerIds;

  /// Epoch ms after which the host may abort the game.
  int? get graceDeadline;

  /// Create a copy of PauseInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PauseInfoCopyWith<PauseInfo> get copyWith =>
      _$PauseInfoCopyWithImpl<PauseInfo>(this as PauseInfo, _$identity);

  /// Serializes this PauseInfo to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PauseInfo &&
            (identical(other.reason, reason) || other.reason == reason) &&
            const DeepCollectionEquality()
                .equals(other.waitingForPlayerIds, waitingForPlayerIds) &&
            (identical(other.graceDeadline, graceDeadline) ||
                other.graceDeadline == graceDeadline));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, reason,
      const DeepCollectionEquality().hash(waitingForPlayerIds), graceDeadline);

  @override
  String toString() {
    return 'PauseInfo(reason: $reason, waitingForPlayerIds: $waitingForPlayerIds, graceDeadline: $graceDeadline)';
  }
}

/// @nodoc
abstract mixin class $PauseInfoCopyWith<$Res> {
  factory $PauseInfoCopyWith(PauseInfo value, $Res Function(PauseInfo) _then) =
      _$PauseInfoCopyWithImpl;
  @useResult
  $Res call(
      {String reason, List<String> waitingForPlayerIds, int? graceDeadline});
}

/// @nodoc
class _$PauseInfoCopyWithImpl<$Res> implements $PauseInfoCopyWith<$Res> {
  _$PauseInfoCopyWithImpl(this._self, this._then);

  final PauseInfo _self;
  final $Res Function(PauseInfo) _then;

  /// Create a copy of PauseInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? reason = null,
    Object? waitingForPlayerIds = null,
    Object? graceDeadline = freezed,
  }) {
    return _then(_self.copyWith(
      reason: null == reason
          ? _self.reason
          : reason // ignore: cast_nullable_to_non_nullable
              as String,
      waitingForPlayerIds: null == waitingForPlayerIds
          ? _self.waitingForPlayerIds
          : waitingForPlayerIds // ignore: cast_nullable_to_non_nullable
              as List<String>,
      graceDeadline: freezed == graceDeadline
          ? _self.graceDeadline
          : graceDeadline // ignore: cast_nullable_to_non_nullable
              as int?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _PauseInfo implements PauseInfo {
  const _PauseInfo(
      {required this.reason,
      final List<String> waitingForPlayerIds = const <String>[],
      this.graceDeadline})
      : _waitingForPlayerIds = waitingForPlayerIds;
  factory _PauseInfo.fromJson(Map<String, dynamic> json) =>
      _$PauseInfoFromJson(json);

  /// 'player_disconnected' | 'host_background' | 'host_request'
  @override
  final String reason;
  final List<String> _waitingForPlayerIds;
  @override
  @JsonKey()
  List<String> get waitingForPlayerIds {
    if (_waitingForPlayerIds is EqualUnmodifiableListView)
      return _waitingForPlayerIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_waitingForPlayerIds);
  }

  /// Epoch ms after which the host may abort the game.
  @override
  final int? graceDeadline;

  /// Create a copy of PauseInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$PauseInfoCopyWith<_PauseInfo> get copyWith =>
      __$PauseInfoCopyWithImpl<_PauseInfo>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$PauseInfoToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _PauseInfo &&
            (identical(other.reason, reason) || other.reason == reason) &&
            const DeepCollectionEquality()
                .equals(other._waitingForPlayerIds, _waitingForPlayerIds) &&
            (identical(other.graceDeadline, graceDeadline) ||
                other.graceDeadline == graceDeadline));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, reason,
      const DeepCollectionEquality().hash(_waitingForPlayerIds), graceDeadline);

  @override
  String toString() {
    return 'PauseInfo(reason: $reason, waitingForPlayerIds: $waitingForPlayerIds, graceDeadline: $graceDeadline)';
  }
}

/// @nodoc
abstract mixin class _$PauseInfoCopyWith<$Res>
    implements $PauseInfoCopyWith<$Res> {
  factory _$PauseInfoCopyWith(
          _PauseInfo value, $Res Function(_PauseInfo) _then) =
      __$PauseInfoCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String reason, List<String> waitingForPlayerIds, int? graceDeadline});
}

/// @nodoc
class __$PauseInfoCopyWithImpl<$Res> implements _$PauseInfoCopyWith<$Res> {
  __$PauseInfoCopyWithImpl(this._self, this._then);

  final _PauseInfo _self;
  final $Res Function(_PauseInfo) _then;

  /// Create a copy of PauseInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? reason = null,
    Object? waitingForPlayerIds = null,
    Object? graceDeadline = freezed,
  }) {
    return _then(_PauseInfo(
      reason: null == reason
          ? _self.reason
          : reason // ignore: cast_nullable_to_non_nullable
              as String,
      waitingForPlayerIds: null == waitingForPlayerIds
          ? _self._waitingForPlayerIds
          : waitingForPlayerIds // ignore: cast_nullable_to_non_nullable
              as List<String>,
      graceDeadline: freezed == graceDeadline
          ? _self.graceDeadline
          : graceDeadline // ignore: cast_nullable_to_non_nullable
              as int?,
    ));
  }
}

/// @nodoc
mixin _$RoomSnapshot {
  String get roomId;
  String get hostPlayerId;
  int get maxPlayers;
  RoomPhase get phase;
  List<PlayerSummary> get players;
  SeatingState get seating;
  String? get selectedGameId;
  GameSessionSummary? get game;
  PauseInfo? get pause;

  /// Result of the last finished game (module defined shape).
  Map<String, dynamic>? get lastResult;
  String? get lastResultGameId;

  /// Create a copy of RoomSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RoomSnapshotCopyWith<RoomSnapshot> get copyWith =>
      _$RoomSnapshotCopyWithImpl<RoomSnapshot>(
          this as RoomSnapshot, _$identity);

  /// Serializes this RoomSnapshot to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RoomSnapshot &&
            (identical(other.roomId, roomId) || other.roomId == roomId) &&
            (identical(other.hostPlayerId, hostPlayerId) ||
                other.hostPlayerId == hostPlayerId) &&
            (identical(other.maxPlayers, maxPlayers) ||
                other.maxPlayers == maxPlayers) &&
            (identical(other.phase, phase) || other.phase == phase) &&
            const DeepCollectionEquality().equals(other.players, players) &&
            (identical(other.seating, seating) || other.seating == seating) &&
            (identical(other.selectedGameId, selectedGameId) ||
                other.selectedGameId == selectedGameId) &&
            (identical(other.game, game) || other.game == game) &&
            (identical(other.pause, pause) || other.pause == pause) &&
            const DeepCollectionEquality()
                .equals(other.lastResult, lastResult) &&
            (identical(other.lastResultGameId, lastResultGameId) ||
                other.lastResultGameId == lastResultGameId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      roomId,
      hostPlayerId,
      maxPlayers,
      phase,
      const DeepCollectionEquality().hash(players),
      seating,
      selectedGameId,
      game,
      pause,
      const DeepCollectionEquality().hash(lastResult),
      lastResultGameId);

  @override
  String toString() {
    return 'RoomSnapshot(roomId: $roomId, hostPlayerId: $hostPlayerId, maxPlayers: $maxPlayers, phase: $phase, players: $players, seating: $seating, selectedGameId: $selectedGameId, game: $game, pause: $pause, lastResult: $lastResult, lastResultGameId: $lastResultGameId)';
  }
}

/// @nodoc
abstract mixin class $RoomSnapshotCopyWith<$Res> {
  factory $RoomSnapshotCopyWith(
          RoomSnapshot value, $Res Function(RoomSnapshot) _then) =
      _$RoomSnapshotCopyWithImpl;
  @useResult
  $Res call(
      {String roomId,
      String hostPlayerId,
      int maxPlayers,
      RoomPhase phase,
      List<PlayerSummary> players,
      SeatingState seating,
      String? selectedGameId,
      GameSessionSummary? game,
      PauseInfo? pause,
      Map<String, dynamic>? lastResult,
      String? lastResultGameId});

  $SeatingStateCopyWith<$Res> get seating;
  $GameSessionSummaryCopyWith<$Res>? get game;
  $PauseInfoCopyWith<$Res>? get pause;
}

/// @nodoc
class _$RoomSnapshotCopyWithImpl<$Res> implements $RoomSnapshotCopyWith<$Res> {
  _$RoomSnapshotCopyWithImpl(this._self, this._then);

  final RoomSnapshot _self;
  final $Res Function(RoomSnapshot) _then;

  /// Create a copy of RoomSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? roomId = null,
    Object? hostPlayerId = null,
    Object? maxPlayers = null,
    Object? phase = null,
    Object? players = null,
    Object? seating = null,
    Object? selectedGameId = freezed,
    Object? game = freezed,
    Object? pause = freezed,
    Object? lastResult = freezed,
    Object? lastResultGameId = freezed,
  }) {
    return _then(_self.copyWith(
      roomId: null == roomId
          ? _self.roomId
          : roomId // ignore: cast_nullable_to_non_nullable
              as String,
      hostPlayerId: null == hostPlayerId
          ? _self.hostPlayerId
          : hostPlayerId // ignore: cast_nullable_to_non_nullable
              as String,
      maxPlayers: null == maxPlayers
          ? _self.maxPlayers
          : maxPlayers // ignore: cast_nullable_to_non_nullable
              as int,
      phase: null == phase
          ? _self.phase
          : phase // ignore: cast_nullable_to_non_nullable
              as RoomPhase,
      players: null == players
          ? _self.players
          : players // ignore: cast_nullable_to_non_nullable
              as List<PlayerSummary>,
      seating: null == seating
          ? _self.seating
          : seating // ignore: cast_nullable_to_non_nullable
              as SeatingState,
      selectedGameId: freezed == selectedGameId
          ? _self.selectedGameId
          : selectedGameId // ignore: cast_nullable_to_non_nullable
              as String?,
      game: freezed == game
          ? _self.game
          : game // ignore: cast_nullable_to_non_nullable
              as GameSessionSummary?,
      pause: freezed == pause
          ? _self.pause
          : pause // ignore: cast_nullable_to_non_nullable
              as PauseInfo?,
      lastResult: freezed == lastResult
          ? _self.lastResult
          : lastResult // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
      lastResultGameId: freezed == lastResultGameId
          ? _self.lastResultGameId
          : lastResultGameId // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }

  /// Create a copy of RoomSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $SeatingStateCopyWith<$Res> get seating {
    return $SeatingStateCopyWith<$Res>(_self.seating, (value) {
      return _then(_self.copyWith(seating: value));
    });
  }

  /// Create a copy of RoomSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $GameSessionSummaryCopyWith<$Res>? get game {
    if (_self.game == null) {
      return null;
    }

    return $GameSessionSummaryCopyWith<$Res>(_self.game!, (value) {
      return _then(_self.copyWith(game: value));
    });
  }

  /// Create a copy of RoomSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PauseInfoCopyWith<$Res>? get pause {
    if (_self.pause == null) {
      return null;
    }

    return $PauseInfoCopyWith<$Res>(_self.pause!, (value) {
      return _then(_self.copyWith(pause: value));
    });
  }
}

/// @nodoc
@JsonSerializable()
class _RoomSnapshot implements RoomSnapshot {
  const _RoomSnapshot(
      {required this.roomId,
      required this.hostPlayerId,
      required this.maxPlayers,
      required this.phase,
      final List<PlayerSummary> players = const <PlayerSummary>[],
      this.seating = const SeatingState(),
      this.selectedGameId,
      this.game,
      this.pause,
      final Map<String, dynamic>? lastResult,
      this.lastResultGameId})
      : _players = players,
        _lastResult = lastResult;
  factory _RoomSnapshot.fromJson(Map<String, dynamic> json) =>
      _$RoomSnapshotFromJson(json);

  @override
  final String roomId;
  @override
  final String hostPlayerId;
  @override
  final int maxPlayers;
  @override
  final RoomPhase phase;
  final List<PlayerSummary> _players;
  @override
  @JsonKey()
  List<PlayerSummary> get players {
    if (_players is EqualUnmodifiableListView) return _players;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_players);
  }

  @override
  @JsonKey()
  final SeatingState seating;
  @override
  final String? selectedGameId;
  @override
  final GameSessionSummary? game;
  @override
  final PauseInfo? pause;

  /// Result of the last finished game (module defined shape).
  final Map<String, dynamic>? _lastResult;

  /// Result of the last finished game (module defined shape).
  @override
  Map<String, dynamic>? get lastResult {
    final value = _lastResult;
    if (value == null) return null;
    if (_lastResult is EqualUnmodifiableMapView) return _lastResult;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  final String? lastResultGameId;

  /// Create a copy of RoomSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RoomSnapshotCopyWith<_RoomSnapshot> get copyWith =>
      __$RoomSnapshotCopyWithImpl<_RoomSnapshot>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$RoomSnapshotToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RoomSnapshot &&
            (identical(other.roomId, roomId) || other.roomId == roomId) &&
            (identical(other.hostPlayerId, hostPlayerId) ||
                other.hostPlayerId == hostPlayerId) &&
            (identical(other.maxPlayers, maxPlayers) ||
                other.maxPlayers == maxPlayers) &&
            (identical(other.phase, phase) || other.phase == phase) &&
            const DeepCollectionEquality().equals(other._players, _players) &&
            (identical(other.seating, seating) || other.seating == seating) &&
            (identical(other.selectedGameId, selectedGameId) ||
                other.selectedGameId == selectedGameId) &&
            (identical(other.game, game) || other.game == game) &&
            (identical(other.pause, pause) || other.pause == pause) &&
            const DeepCollectionEquality()
                .equals(other._lastResult, _lastResult) &&
            (identical(other.lastResultGameId, lastResultGameId) ||
                other.lastResultGameId == lastResultGameId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      roomId,
      hostPlayerId,
      maxPlayers,
      phase,
      const DeepCollectionEquality().hash(_players),
      seating,
      selectedGameId,
      game,
      pause,
      const DeepCollectionEquality().hash(_lastResult),
      lastResultGameId);

  @override
  String toString() {
    return 'RoomSnapshot(roomId: $roomId, hostPlayerId: $hostPlayerId, maxPlayers: $maxPlayers, phase: $phase, players: $players, seating: $seating, selectedGameId: $selectedGameId, game: $game, pause: $pause, lastResult: $lastResult, lastResultGameId: $lastResultGameId)';
  }
}

/// @nodoc
abstract mixin class _$RoomSnapshotCopyWith<$Res>
    implements $RoomSnapshotCopyWith<$Res> {
  factory _$RoomSnapshotCopyWith(
          _RoomSnapshot value, $Res Function(_RoomSnapshot) _then) =
      __$RoomSnapshotCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String roomId,
      String hostPlayerId,
      int maxPlayers,
      RoomPhase phase,
      List<PlayerSummary> players,
      SeatingState seating,
      String? selectedGameId,
      GameSessionSummary? game,
      PauseInfo? pause,
      Map<String, dynamic>? lastResult,
      String? lastResultGameId});

  @override
  $SeatingStateCopyWith<$Res> get seating;
  @override
  $GameSessionSummaryCopyWith<$Res>? get game;
  @override
  $PauseInfoCopyWith<$Res>? get pause;
}

/// @nodoc
class __$RoomSnapshotCopyWithImpl<$Res>
    implements _$RoomSnapshotCopyWith<$Res> {
  __$RoomSnapshotCopyWithImpl(this._self, this._then);

  final _RoomSnapshot _self;
  final $Res Function(_RoomSnapshot) _then;

  /// Create a copy of RoomSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? roomId = null,
    Object? hostPlayerId = null,
    Object? maxPlayers = null,
    Object? phase = null,
    Object? players = null,
    Object? seating = null,
    Object? selectedGameId = freezed,
    Object? game = freezed,
    Object? pause = freezed,
    Object? lastResult = freezed,
    Object? lastResultGameId = freezed,
  }) {
    return _then(_RoomSnapshot(
      roomId: null == roomId
          ? _self.roomId
          : roomId // ignore: cast_nullable_to_non_nullable
              as String,
      hostPlayerId: null == hostPlayerId
          ? _self.hostPlayerId
          : hostPlayerId // ignore: cast_nullable_to_non_nullable
              as String,
      maxPlayers: null == maxPlayers
          ? _self.maxPlayers
          : maxPlayers // ignore: cast_nullable_to_non_nullable
              as int,
      phase: null == phase
          ? _self.phase
          : phase // ignore: cast_nullable_to_non_nullable
              as RoomPhase,
      players: null == players
          ? _self._players
          : players // ignore: cast_nullable_to_non_nullable
              as List<PlayerSummary>,
      seating: null == seating
          ? _self.seating
          : seating // ignore: cast_nullable_to_non_nullable
              as SeatingState,
      selectedGameId: freezed == selectedGameId
          ? _self.selectedGameId
          : selectedGameId // ignore: cast_nullable_to_non_nullable
              as String?,
      game: freezed == game
          ? _self.game
          : game // ignore: cast_nullable_to_non_nullable
              as GameSessionSummary?,
      pause: freezed == pause
          ? _self.pause
          : pause // ignore: cast_nullable_to_non_nullable
              as PauseInfo?,
      lastResult: freezed == lastResult
          ? _self._lastResult
          : lastResult // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>?,
      lastResultGameId: freezed == lastResultGameId
          ? _self.lastResultGameId
          : lastResultGameId // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }

  /// Create a copy of RoomSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $SeatingStateCopyWith<$Res> get seating {
    return $SeatingStateCopyWith<$Res>(_self.seating, (value) {
      return _then(_self.copyWith(seating: value));
    });
  }

  /// Create a copy of RoomSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $GameSessionSummaryCopyWith<$Res>? get game {
    if (_self.game == null) {
      return null;
    }

    return $GameSessionSummaryCopyWith<$Res>(_self.game!, (value) {
      return _then(_self.copyWith(game: value));
    });
  }

  /// Create a copy of RoomSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PauseInfoCopyWith<$Res>? get pause {
    if (_self.pause == null) {
      return null;
    }

    return $PauseInfoCopyWith<$Res>(_self.pause!, (value) {
      return _then(_self.copyWith(pause: value));
    });
  }
}

/// @nodoc
mixin _$PrivateSnapshotPayload {
  String get sessionId;
  String get gameId;
  Map<String, dynamic> get view;

  /// Create a copy of PrivateSnapshotPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PrivateSnapshotPayloadCopyWith<PrivateSnapshotPayload> get copyWith =>
      _$PrivateSnapshotPayloadCopyWithImpl<PrivateSnapshotPayload>(
          this as PrivateSnapshotPayload, _$identity);

  /// Serializes this PrivateSnapshotPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PrivateSnapshotPayload &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.gameId, gameId) || other.gameId == gameId) &&
            const DeepCollectionEquality().equals(other.view, view));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, sessionId, gameId,
      const DeepCollectionEquality().hash(view));

  @override
  String toString() {
    return 'PrivateSnapshotPayload(sessionId: $sessionId, gameId: $gameId, view: $view)';
  }
}

/// @nodoc
abstract mixin class $PrivateSnapshotPayloadCopyWith<$Res> {
  factory $PrivateSnapshotPayloadCopyWith(PrivateSnapshotPayload value,
          $Res Function(PrivateSnapshotPayload) _then) =
      _$PrivateSnapshotPayloadCopyWithImpl;
  @useResult
  $Res call({String sessionId, String gameId, Map<String, dynamic> view});
}

/// @nodoc
class _$PrivateSnapshotPayloadCopyWithImpl<$Res>
    implements $PrivateSnapshotPayloadCopyWith<$Res> {
  _$PrivateSnapshotPayloadCopyWithImpl(this._self, this._then);

  final PrivateSnapshotPayload _self;
  final $Res Function(PrivateSnapshotPayload) _then;

  /// Create a copy of PrivateSnapshotPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? sessionId = null,
    Object? gameId = null,
    Object? view = null,
  }) {
    return _then(_self.copyWith(
      sessionId: null == sessionId
          ? _self.sessionId
          : sessionId // ignore: cast_nullable_to_non_nullable
              as String,
      gameId: null == gameId
          ? _self.gameId
          : gameId // ignore: cast_nullable_to_non_nullable
              as String,
      view: null == view
          ? _self.view
          : view // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _PrivateSnapshotPayload implements PrivateSnapshotPayload {
  const _PrivateSnapshotPayload(
      {required this.sessionId,
      required this.gameId,
      required final Map<String, dynamic> view})
      : _view = view;
  factory _PrivateSnapshotPayload.fromJson(Map<String, dynamic> json) =>
      _$PrivateSnapshotPayloadFromJson(json);

  @override
  final String sessionId;
  @override
  final String gameId;
  final Map<String, dynamic> _view;
  @override
  Map<String, dynamic> get view {
    if (_view is EqualUnmodifiableMapView) return _view;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_view);
  }

  /// Create a copy of PrivateSnapshotPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$PrivateSnapshotPayloadCopyWith<_PrivateSnapshotPayload> get copyWith =>
      __$PrivateSnapshotPayloadCopyWithImpl<_PrivateSnapshotPayload>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$PrivateSnapshotPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _PrivateSnapshotPayload &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.gameId, gameId) || other.gameId == gameId) &&
            const DeepCollectionEquality().equals(other._view, _view));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, sessionId, gameId,
      const DeepCollectionEquality().hash(_view));

  @override
  String toString() {
    return 'PrivateSnapshotPayload(sessionId: $sessionId, gameId: $gameId, view: $view)';
  }
}

/// @nodoc
abstract mixin class _$PrivateSnapshotPayloadCopyWith<$Res>
    implements $PrivateSnapshotPayloadCopyWith<$Res> {
  factory _$PrivateSnapshotPayloadCopyWith(_PrivateSnapshotPayload value,
          $Res Function(_PrivateSnapshotPayload) _then) =
      __$PrivateSnapshotPayloadCopyWithImpl;
  @override
  @useResult
  $Res call({String sessionId, String gameId, Map<String, dynamic> view});
}

/// @nodoc
class __$PrivateSnapshotPayloadCopyWithImpl<$Res>
    implements _$PrivateSnapshotPayloadCopyWith<$Res> {
  __$PrivateSnapshotPayloadCopyWithImpl(this._self, this._then);

  final _PrivateSnapshotPayload _self;
  final $Res Function(_PrivateSnapshotPayload) _then;

  /// Create a copy of PrivateSnapshotPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? sessionId = null,
    Object? gameId = null,
    Object? view = null,
  }) {
    return _then(_PrivateSnapshotPayload(
      sessionId: null == sessionId
          ? _self.sessionId
          : sessionId // ignore: cast_nullable_to_non_nullable
              as String,
      gameId: null == gameId
          ? _self.gameId
          : gameId // ignore: cast_nullable_to_non_nullable
              as String,
      view: null == view
          ? _self._view
          : view // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>,
    ));
  }
}

/// @nodoc
mixin _$GameCommandPayload {
  String get gameId;
  String get type;
  Map<String, dynamic> get data;

  /// Create a copy of GameCommandPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $GameCommandPayloadCopyWith<GameCommandPayload> get copyWith =>
      _$GameCommandPayloadCopyWithImpl<GameCommandPayload>(
          this as GameCommandPayload, _$identity);

  /// Serializes this GameCommandPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is GameCommandPayload &&
            (identical(other.gameId, gameId) || other.gameId == gameId) &&
            (identical(other.type, type) || other.type == type) &&
            const DeepCollectionEquality().equals(other.data, data));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType, gameId, type, const DeepCollectionEquality().hash(data));

  @override
  String toString() {
    return 'GameCommandPayload(gameId: $gameId, type: $type, data: $data)';
  }
}

/// @nodoc
abstract mixin class $GameCommandPayloadCopyWith<$Res> {
  factory $GameCommandPayloadCopyWith(
          GameCommandPayload value, $Res Function(GameCommandPayload) _then) =
      _$GameCommandPayloadCopyWithImpl;
  @useResult
  $Res call({String gameId, String type, Map<String, dynamic> data});
}

/// @nodoc
class _$GameCommandPayloadCopyWithImpl<$Res>
    implements $GameCommandPayloadCopyWith<$Res> {
  _$GameCommandPayloadCopyWithImpl(this._self, this._then);

  final GameCommandPayload _self;
  final $Res Function(GameCommandPayload) _then;

  /// Create a copy of GameCommandPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? gameId = null,
    Object? type = null,
    Object? data = null,
  }) {
    return _then(_self.copyWith(
      gameId: null == gameId
          ? _self.gameId
          : gameId // ignore: cast_nullable_to_non_nullable
              as String,
      type: null == type
          ? _self.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      data: null == data
          ? _self.data
          : data // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _GameCommandPayload implements GameCommandPayload {
  const _GameCommandPayload(
      {required this.gameId,
      required this.type,
      final Map<String, dynamic> data = const <String, dynamic>{}})
      : _data = data;
  factory _GameCommandPayload.fromJson(Map<String, dynamic> json) =>
      _$GameCommandPayloadFromJson(json);

  @override
  final String gameId;
  @override
  final String type;
  final Map<String, dynamic> _data;
  @override
  @JsonKey()
  Map<String, dynamic> get data {
    if (_data is EqualUnmodifiableMapView) return _data;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_data);
  }

  /// Create a copy of GameCommandPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$GameCommandPayloadCopyWith<_GameCommandPayload> get copyWith =>
      __$GameCommandPayloadCopyWithImpl<_GameCommandPayload>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$GameCommandPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _GameCommandPayload &&
            (identical(other.gameId, gameId) || other.gameId == gameId) &&
            (identical(other.type, type) || other.type == type) &&
            const DeepCollectionEquality().equals(other._data, _data));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
      runtimeType, gameId, type, const DeepCollectionEquality().hash(_data));

  @override
  String toString() {
    return 'GameCommandPayload(gameId: $gameId, type: $type, data: $data)';
  }
}

/// @nodoc
abstract mixin class _$GameCommandPayloadCopyWith<$Res>
    implements $GameCommandPayloadCopyWith<$Res> {
  factory _$GameCommandPayloadCopyWith(
          _GameCommandPayload value, $Res Function(_GameCommandPayload) _then) =
      __$GameCommandPayloadCopyWithImpl;
  @override
  @useResult
  $Res call({String gameId, String type, Map<String, dynamic> data});
}

/// @nodoc
class __$GameCommandPayloadCopyWithImpl<$Res>
    implements _$GameCommandPayloadCopyWith<$Res> {
  __$GameCommandPayloadCopyWithImpl(this._self, this._then);

  final _GameCommandPayload _self;
  final $Res Function(_GameCommandPayload) _then;

  /// Create a copy of GameCommandPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? gameId = null,
    Object? type = null,
    Object? data = null,
  }) {
    return _then(_GameCommandPayload(
      gameId: null == gameId
          ? _self.gameId
          : gameId // ignore: cast_nullable_to_non_nullable
              as String,
      type: null == type
          ? _self.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      data: null == data
          ? _self._data
          : data // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>,
    ));
  }
}

/// @nodoc
mixin _$GameEventPayload {
  String get gameId;
  String get eventId;
  String get type;
  Map<String, dynamic> get data;

  /// Create a copy of GameEventPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $GameEventPayloadCopyWith<GameEventPayload> get copyWith =>
      _$GameEventPayloadCopyWithImpl<GameEventPayload>(
          this as GameEventPayload, _$identity);

  /// Serializes this GameEventPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is GameEventPayload &&
            (identical(other.gameId, gameId) || other.gameId == gameId) &&
            (identical(other.eventId, eventId) || other.eventId == eventId) &&
            (identical(other.type, type) || other.type == type) &&
            const DeepCollectionEquality().equals(other.data, data));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, gameId, eventId, type,
      const DeepCollectionEquality().hash(data));

  @override
  String toString() {
    return 'GameEventPayload(gameId: $gameId, eventId: $eventId, type: $type, data: $data)';
  }
}

/// @nodoc
abstract mixin class $GameEventPayloadCopyWith<$Res> {
  factory $GameEventPayloadCopyWith(
          GameEventPayload value, $Res Function(GameEventPayload) _then) =
      _$GameEventPayloadCopyWithImpl;
  @useResult
  $Res call(
      {String gameId, String eventId, String type, Map<String, dynamic> data});
}

/// @nodoc
class _$GameEventPayloadCopyWithImpl<$Res>
    implements $GameEventPayloadCopyWith<$Res> {
  _$GameEventPayloadCopyWithImpl(this._self, this._then);

  final GameEventPayload _self;
  final $Res Function(GameEventPayload) _then;

  /// Create a copy of GameEventPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? gameId = null,
    Object? eventId = null,
    Object? type = null,
    Object? data = null,
  }) {
    return _then(_self.copyWith(
      gameId: null == gameId
          ? _self.gameId
          : gameId // ignore: cast_nullable_to_non_nullable
              as String,
      eventId: null == eventId
          ? _self.eventId
          : eventId // ignore: cast_nullable_to_non_nullable
              as String,
      type: null == type
          ? _self.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      data: null == data
          ? _self.data
          : data // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _GameEventPayload implements GameEventPayload {
  const _GameEventPayload(
      {required this.gameId,
      required this.eventId,
      required this.type,
      final Map<String, dynamic> data = const <String, dynamic>{}})
      : _data = data;
  factory _GameEventPayload.fromJson(Map<String, dynamic> json) =>
      _$GameEventPayloadFromJson(json);

  @override
  final String gameId;
  @override
  final String eventId;
  @override
  final String type;
  final Map<String, dynamic> _data;
  @override
  @JsonKey()
  Map<String, dynamic> get data {
    if (_data is EqualUnmodifiableMapView) return _data;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_data);
  }

  /// Create a copy of GameEventPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$GameEventPayloadCopyWith<_GameEventPayload> get copyWith =>
      __$GameEventPayloadCopyWithImpl<_GameEventPayload>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$GameEventPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _GameEventPayload &&
            (identical(other.gameId, gameId) || other.gameId == gameId) &&
            (identical(other.eventId, eventId) || other.eventId == eventId) &&
            (identical(other.type, type) || other.type == type) &&
            const DeepCollectionEquality().equals(other._data, _data));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, gameId, eventId, type,
      const DeepCollectionEquality().hash(_data));

  @override
  String toString() {
    return 'GameEventPayload(gameId: $gameId, eventId: $eventId, type: $type, data: $data)';
  }
}

/// @nodoc
abstract mixin class _$GameEventPayloadCopyWith<$Res>
    implements $GameEventPayloadCopyWith<$Res> {
  factory _$GameEventPayloadCopyWith(
          _GameEventPayload value, $Res Function(_GameEventPayload) _then) =
      __$GameEventPayloadCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String gameId, String eventId, String type, Map<String, dynamic> data});
}

/// @nodoc
class __$GameEventPayloadCopyWithImpl<$Res>
    implements _$GameEventPayloadCopyWith<$Res> {
  __$GameEventPayloadCopyWithImpl(this._self, this._then);

  final _GameEventPayload _self;
  final $Res Function(_GameEventPayload) _then;

  /// Create a copy of GameEventPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? gameId = null,
    Object? eventId = null,
    Object? type = null,
    Object? data = null,
  }) {
    return _then(_GameEventPayload(
      gameId: null == gameId
          ? _self.gameId
          : gameId // ignore: cast_nullable_to_non_nullable
              as String,
      eventId: null == eventId
          ? _self.eventId
          : eventId // ignore: cast_nullable_to_non_nullable
              as String,
      type: null == type
          ? _self.type
          : type // ignore: cast_nullable_to_non_nullable
              as String,
      data: null == data
          ? _self._data
          : data // ignore: cast_nullable_to_non_nullable
              as Map<String, dynamic>,
    ));
  }
}

/// @nodoc
mixin _$SeatReorderPayload {
  List<String> get order;

  /// Create a copy of SeatReorderPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SeatReorderPayloadCopyWith<SeatReorderPayload> get copyWith =>
      _$SeatReorderPayloadCopyWithImpl<SeatReorderPayload>(
          this as SeatReorderPayload, _$identity);

  /// Serializes this SeatReorderPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SeatReorderPayload &&
            const DeepCollectionEquality().equals(other.order, order));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, const DeepCollectionEquality().hash(order));

  @override
  String toString() {
    return 'SeatReorderPayload(order: $order)';
  }
}

/// @nodoc
abstract mixin class $SeatReorderPayloadCopyWith<$Res> {
  factory $SeatReorderPayloadCopyWith(
          SeatReorderPayload value, $Res Function(SeatReorderPayload) _then) =
      _$SeatReorderPayloadCopyWithImpl;
  @useResult
  $Res call({List<String> order});
}

/// @nodoc
class _$SeatReorderPayloadCopyWithImpl<$Res>
    implements $SeatReorderPayloadCopyWith<$Res> {
  _$SeatReorderPayloadCopyWithImpl(this._self, this._then);

  final SeatReorderPayload _self;
  final $Res Function(SeatReorderPayload) _then;

  /// Create a copy of SeatReorderPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? order = null,
  }) {
    return _then(_self.copyWith(
      order: null == order
          ? _self.order
          : order // ignore: cast_nullable_to_non_nullable
              as List<String>,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _SeatReorderPayload implements SeatReorderPayload {
  const _SeatReorderPayload({required final List<String> order})
      : _order = order;
  factory _SeatReorderPayload.fromJson(Map<String, dynamic> json) =>
      _$SeatReorderPayloadFromJson(json);

  final List<String> _order;
  @override
  List<String> get order {
    if (_order is EqualUnmodifiableListView) return _order;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_order);
  }

  /// Create a copy of SeatReorderPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$SeatReorderPayloadCopyWith<_SeatReorderPayload> get copyWith =>
      __$SeatReorderPayloadCopyWithImpl<_SeatReorderPayload>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$SeatReorderPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _SeatReorderPayload &&
            const DeepCollectionEquality().equals(other._order, _order));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, const DeepCollectionEquality().hash(_order));

  @override
  String toString() {
    return 'SeatReorderPayload(order: $order)';
  }
}

/// @nodoc
abstract mixin class _$SeatReorderPayloadCopyWith<$Res>
    implements $SeatReorderPayloadCopyWith<$Res> {
  factory _$SeatReorderPayloadCopyWith(
          _SeatReorderPayload value, $Res Function(_SeatReorderPayload) _then) =
      __$SeatReorderPayloadCopyWithImpl;
  @override
  @useResult
  $Res call({List<String> order});
}

/// @nodoc
class __$SeatReorderPayloadCopyWithImpl<$Res>
    implements _$SeatReorderPayloadCopyWith<$Res> {
  __$SeatReorderPayloadCopyWithImpl(this._self, this._then);

  final _SeatReorderPayload _self;
  final $Res Function(_SeatReorderPayload) _then;

  /// Create a copy of SeatReorderPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? order = null,
  }) {
    return _then(_SeatReorderPayload(
      order: null == order
          ? _self._order
          : order // ignore: cast_nullable_to_non_nullable
              as List<String>,
    ));
  }
}

/// @nodoc
mixin _$CommandAckPayload {
  String get commandId;
  String get status;

  /// Create a copy of CommandAckPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $CommandAckPayloadCopyWith<CommandAckPayload> get copyWith =>
      _$CommandAckPayloadCopyWithImpl<CommandAckPayload>(
          this as CommandAckPayload, _$identity);

  /// Serializes this CommandAckPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is CommandAckPayload &&
            (identical(other.commandId, commandId) ||
                other.commandId == commandId) &&
            (identical(other.status, status) || other.status == status));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, commandId, status);

  @override
  String toString() {
    return 'CommandAckPayload(commandId: $commandId, status: $status)';
  }
}

/// @nodoc
abstract mixin class $CommandAckPayloadCopyWith<$Res> {
  factory $CommandAckPayloadCopyWith(
          CommandAckPayload value, $Res Function(CommandAckPayload) _then) =
      _$CommandAckPayloadCopyWithImpl;
  @useResult
  $Res call({String commandId, String status});
}

/// @nodoc
class _$CommandAckPayloadCopyWithImpl<$Res>
    implements $CommandAckPayloadCopyWith<$Res> {
  _$CommandAckPayloadCopyWithImpl(this._self, this._then);

  final CommandAckPayload _self;
  final $Res Function(CommandAckPayload) _then;

  /// Create a copy of CommandAckPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? commandId = null,
    Object? status = null,
  }) {
    return _then(_self.copyWith(
      commandId: null == commandId
          ? _self.commandId
          : commandId // ignore: cast_nullable_to_non_nullable
              as String,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _CommandAckPayload implements CommandAckPayload {
  const _CommandAckPayload({required this.commandId, this.status = 'accepted'});
  factory _CommandAckPayload.fromJson(Map<String, dynamic> json) =>
      _$CommandAckPayloadFromJson(json);

  @override
  final String commandId;
  @override
  @JsonKey()
  final String status;

  /// Create a copy of CommandAckPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$CommandAckPayloadCopyWith<_CommandAckPayload> get copyWith =>
      __$CommandAckPayloadCopyWithImpl<_CommandAckPayload>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$CommandAckPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _CommandAckPayload &&
            (identical(other.commandId, commandId) ||
                other.commandId == commandId) &&
            (identical(other.status, status) || other.status == status));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, commandId, status);

  @override
  String toString() {
    return 'CommandAckPayload(commandId: $commandId, status: $status)';
  }
}

/// @nodoc
abstract mixin class _$CommandAckPayloadCopyWith<$Res>
    implements $CommandAckPayloadCopyWith<$Res> {
  factory _$CommandAckPayloadCopyWith(
          _CommandAckPayload value, $Res Function(_CommandAckPayload) _then) =
      __$CommandAckPayloadCopyWithImpl;
  @override
  @useResult
  $Res call({String commandId, String status});
}

/// @nodoc
class __$CommandAckPayloadCopyWithImpl<$Res>
    implements _$CommandAckPayloadCopyWith<$Res> {
  __$CommandAckPayloadCopyWithImpl(this._self, this._then);

  final _CommandAckPayload _self;
  final $Res Function(_CommandAckPayload) _then;

  /// Create a copy of CommandAckPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? commandId = null,
    Object? status = null,
  }) {
    return _then(_CommandAckPayload(
      commandId: null == commandId
          ? _self.commandId
          : commandId // ignore: cast_nullable_to_non_nullable
              as String,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
mixin _$SetReadyPayload {
  bool get ready;

  /// Create a copy of SetReadyPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SetReadyPayloadCopyWith<SetReadyPayload> get copyWith =>
      _$SetReadyPayloadCopyWithImpl<SetReadyPayload>(
          this as SetReadyPayload, _$identity);

  /// Serializes this SetReadyPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SetReadyPayload &&
            (identical(other.ready, ready) || other.ready == ready));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, ready);

  @override
  String toString() {
    return 'SetReadyPayload(ready: $ready)';
  }
}

/// @nodoc
abstract mixin class $SetReadyPayloadCopyWith<$Res> {
  factory $SetReadyPayloadCopyWith(
          SetReadyPayload value, $Res Function(SetReadyPayload) _then) =
      _$SetReadyPayloadCopyWithImpl;
  @useResult
  $Res call({bool ready});
}

/// @nodoc
class _$SetReadyPayloadCopyWithImpl<$Res>
    implements $SetReadyPayloadCopyWith<$Res> {
  _$SetReadyPayloadCopyWithImpl(this._self, this._then);

  final SetReadyPayload _self;
  final $Res Function(SetReadyPayload) _then;

  /// Create a copy of SetReadyPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? ready = null,
  }) {
    return _then(_self.copyWith(
      ready: null == ready
          ? _self.ready
          : ready // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _SetReadyPayload implements SetReadyPayload {
  const _SetReadyPayload({required this.ready});
  factory _SetReadyPayload.fromJson(Map<String, dynamic> json) =>
      _$SetReadyPayloadFromJson(json);

  @override
  final bool ready;

  /// Create a copy of SetReadyPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$SetReadyPayloadCopyWith<_SetReadyPayload> get copyWith =>
      __$SetReadyPayloadCopyWithImpl<_SetReadyPayload>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$SetReadyPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _SetReadyPayload &&
            (identical(other.ready, ready) || other.ready == ready));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, ready);

  @override
  String toString() {
    return 'SetReadyPayload(ready: $ready)';
  }
}

/// @nodoc
abstract mixin class _$SetReadyPayloadCopyWith<$Res>
    implements $SetReadyPayloadCopyWith<$Res> {
  factory _$SetReadyPayloadCopyWith(
          _SetReadyPayload value, $Res Function(_SetReadyPayload) _then) =
      __$SetReadyPayloadCopyWithImpl;
  @override
  @useResult
  $Res call({bool ready});
}

/// @nodoc
class __$SetReadyPayloadCopyWithImpl<$Res>
    implements _$SetReadyPayloadCopyWith<$Res> {
  __$SetReadyPayloadCopyWithImpl(this._self, this._then);

  final _SetReadyPayload _self;
  final $Res Function(_SetReadyPayload) _then;

  /// Create a copy of SetReadyPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? ready = null,
  }) {
    return _then(_SetReadyPayload(
      ready: null == ready
          ? _self.ready
          : ready // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// @nodoc
mixin _$SelectGamePayload {
  String get gameId;

  /// Create a copy of SelectGamePayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SelectGamePayloadCopyWith<SelectGamePayload> get copyWith =>
      _$SelectGamePayloadCopyWithImpl<SelectGamePayload>(
          this as SelectGamePayload, _$identity);

  /// Serializes this SelectGamePayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SelectGamePayload &&
            (identical(other.gameId, gameId) || other.gameId == gameId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, gameId);

  @override
  String toString() {
    return 'SelectGamePayload(gameId: $gameId)';
  }
}

/// @nodoc
abstract mixin class $SelectGamePayloadCopyWith<$Res> {
  factory $SelectGamePayloadCopyWith(
          SelectGamePayload value, $Res Function(SelectGamePayload) _then) =
      _$SelectGamePayloadCopyWithImpl;
  @useResult
  $Res call({String gameId});
}

/// @nodoc
class _$SelectGamePayloadCopyWithImpl<$Res>
    implements $SelectGamePayloadCopyWith<$Res> {
  _$SelectGamePayloadCopyWithImpl(this._self, this._then);

  final SelectGamePayload _self;
  final $Res Function(SelectGamePayload) _then;

  /// Create a copy of SelectGamePayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? gameId = null,
  }) {
    return _then(_self.copyWith(
      gameId: null == gameId
          ? _self.gameId
          : gameId // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _SelectGamePayload implements SelectGamePayload {
  const _SelectGamePayload({required this.gameId});
  factory _SelectGamePayload.fromJson(Map<String, dynamic> json) =>
      _$SelectGamePayloadFromJson(json);

  @override
  final String gameId;

  /// Create a copy of SelectGamePayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$SelectGamePayloadCopyWith<_SelectGamePayload> get copyWith =>
      __$SelectGamePayloadCopyWithImpl<_SelectGamePayload>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$SelectGamePayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _SelectGamePayload &&
            (identical(other.gameId, gameId) || other.gameId == gameId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, gameId);

  @override
  String toString() {
    return 'SelectGamePayload(gameId: $gameId)';
  }
}

/// @nodoc
abstract mixin class _$SelectGamePayloadCopyWith<$Res>
    implements $SelectGamePayloadCopyWith<$Res> {
  factory _$SelectGamePayloadCopyWith(
          _SelectGamePayload value, $Res Function(_SelectGamePayload) _then) =
      __$SelectGamePayloadCopyWithImpl;
  @override
  @useResult
  $Res call({String gameId});
}

/// @nodoc
class __$SelectGamePayloadCopyWithImpl<$Res>
    implements _$SelectGamePayloadCopyWith<$Res> {
  __$SelectGamePayloadCopyWithImpl(this._self, this._then);

  final _SelectGamePayload _self;
  final $Res Function(_SelectGamePayload) _then;

  /// Create a copy of SelectGamePayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? gameId = null,
  }) {
    return _then(_SelectGamePayload(
      gameId: null == gameId
          ? _self.gameId
          : gameId // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
mixin _$KickPlayerPayload {
  String get playerId;

  /// Create a copy of KickPlayerPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $KickPlayerPayloadCopyWith<KickPlayerPayload> get copyWith =>
      _$KickPlayerPayloadCopyWithImpl<KickPlayerPayload>(
          this as KickPlayerPayload, _$identity);

  /// Serializes this KickPlayerPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is KickPlayerPayload &&
            (identical(other.playerId, playerId) ||
                other.playerId == playerId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, playerId);

  @override
  String toString() {
    return 'KickPlayerPayload(playerId: $playerId)';
  }
}

/// @nodoc
abstract mixin class $KickPlayerPayloadCopyWith<$Res> {
  factory $KickPlayerPayloadCopyWith(
          KickPlayerPayload value, $Res Function(KickPlayerPayload) _then) =
      _$KickPlayerPayloadCopyWithImpl;
  @useResult
  $Res call({String playerId});
}

/// @nodoc
class _$KickPlayerPayloadCopyWithImpl<$Res>
    implements $KickPlayerPayloadCopyWith<$Res> {
  _$KickPlayerPayloadCopyWithImpl(this._self, this._then);

  final KickPlayerPayload _self;
  final $Res Function(KickPlayerPayload) _then;

  /// Create a copy of KickPlayerPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? playerId = null,
  }) {
    return _then(_self.copyWith(
      playerId: null == playerId
          ? _self.playerId
          : playerId // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _KickPlayerPayload implements KickPlayerPayload {
  const _KickPlayerPayload({required this.playerId});
  factory _KickPlayerPayload.fromJson(Map<String, dynamic> json) =>
      _$KickPlayerPayloadFromJson(json);

  @override
  final String playerId;

  /// Create a copy of KickPlayerPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$KickPlayerPayloadCopyWith<_KickPlayerPayload> get copyWith =>
      __$KickPlayerPayloadCopyWithImpl<_KickPlayerPayload>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$KickPlayerPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _KickPlayerPayload &&
            (identical(other.playerId, playerId) ||
                other.playerId == playerId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, playerId);

  @override
  String toString() {
    return 'KickPlayerPayload(playerId: $playerId)';
  }
}

/// @nodoc
abstract mixin class _$KickPlayerPayloadCopyWith<$Res>
    implements $KickPlayerPayloadCopyWith<$Res> {
  factory _$KickPlayerPayloadCopyWith(
          _KickPlayerPayload value, $Res Function(_KickPlayerPayload) _then) =
      __$KickPlayerPayloadCopyWithImpl;
  @override
  @useResult
  $Res call({String playerId});
}

/// @nodoc
class __$KickPlayerPayloadCopyWithImpl<$Res>
    implements _$KickPlayerPayloadCopyWith<$Res> {
  __$KickPlayerPayloadCopyWithImpl(this._self, this._then);

  final _KickPlayerPayload _self;
  final $Res Function(_KickPlayerPayload) _then;

  /// Create a copy of KickPlayerPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? playerId = null,
  }) {
    return _then(_KickPlayerPayload(
      playerId: null == playerId
          ? _self.playerId
          : playerId // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
mixin _$PlayerEventPayload {
  String get playerId;
  String get nickname;
  String? get reason;

  /// Create a copy of PlayerEventPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PlayerEventPayloadCopyWith<PlayerEventPayload> get copyWith =>
      _$PlayerEventPayloadCopyWithImpl<PlayerEventPayload>(
          this as PlayerEventPayload, _$identity);

  /// Serializes this PlayerEventPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PlayerEventPayload &&
            (identical(other.playerId, playerId) ||
                other.playerId == playerId) &&
            (identical(other.nickname, nickname) ||
                other.nickname == nickname) &&
            (identical(other.reason, reason) || other.reason == reason));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, playerId, nickname, reason);

  @override
  String toString() {
    return 'PlayerEventPayload(playerId: $playerId, nickname: $nickname, reason: $reason)';
  }
}

/// @nodoc
abstract mixin class $PlayerEventPayloadCopyWith<$Res> {
  factory $PlayerEventPayloadCopyWith(
          PlayerEventPayload value, $Res Function(PlayerEventPayload) _then) =
      _$PlayerEventPayloadCopyWithImpl;
  @useResult
  $Res call({String playerId, String nickname, String? reason});
}

/// @nodoc
class _$PlayerEventPayloadCopyWithImpl<$Res>
    implements $PlayerEventPayloadCopyWith<$Res> {
  _$PlayerEventPayloadCopyWithImpl(this._self, this._then);

  final PlayerEventPayload _self;
  final $Res Function(PlayerEventPayload) _then;

  /// Create a copy of PlayerEventPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? playerId = null,
    Object? nickname = null,
    Object? reason = freezed,
  }) {
    return _then(_self.copyWith(
      playerId: null == playerId
          ? _self.playerId
          : playerId // ignore: cast_nullable_to_non_nullable
              as String,
      nickname: null == nickname
          ? _self.nickname
          : nickname // ignore: cast_nullable_to_non_nullable
              as String,
      reason: freezed == reason
          ? _self.reason
          : reason // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _PlayerEventPayload implements PlayerEventPayload {
  const _PlayerEventPayload(
      {required this.playerId, this.nickname = '', this.reason});
  factory _PlayerEventPayload.fromJson(Map<String, dynamic> json) =>
      _$PlayerEventPayloadFromJson(json);

  @override
  final String playerId;
  @override
  @JsonKey()
  final String nickname;
  @override
  final String? reason;

  /// Create a copy of PlayerEventPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$PlayerEventPayloadCopyWith<_PlayerEventPayload> get copyWith =>
      __$PlayerEventPayloadCopyWithImpl<_PlayerEventPayload>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$PlayerEventPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _PlayerEventPayload &&
            (identical(other.playerId, playerId) ||
                other.playerId == playerId) &&
            (identical(other.nickname, nickname) ||
                other.nickname == nickname) &&
            (identical(other.reason, reason) || other.reason == reason));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, playerId, nickname, reason);

  @override
  String toString() {
    return 'PlayerEventPayload(playerId: $playerId, nickname: $nickname, reason: $reason)';
  }
}

/// @nodoc
abstract mixin class _$PlayerEventPayloadCopyWith<$Res>
    implements $PlayerEventPayloadCopyWith<$Res> {
  factory _$PlayerEventPayloadCopyWith(
          _PlayerEventPayload value, $Res Function(_PlayerEventPayload) _then) =
      __$PlayerEventPayloadCopyWithImpl;
  @override
  @useResult
  $Res call({String playerId, String nickname, String? reason});
}

/// @nodoc
class __$PlayerEventPayloadCopyWithImpl<$Res>
    implements _$PlayerEventPayloadCopyWith<$Res> {
  __$PlayerEventPayloadCopyWithImpl(this._self, this._then);

  final _PlayerEventPayload _self;
  final $Res Function(_PlayerEventPayload) _then;

  /// Create a copy of PlayerEventPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? playerId = null,
    Object? nickname = null,
    Object? reason = freezed,
  }) {
    return _then(_PlayerEventPayload(
      playerId: null == playerId
          ? _self.playerId
          : playerId // ignore: cast_nullable_to_non_nullable
              as String,
      nickname: null == nickname
          ? _self.nickname
          : nickname // ignore: cast_nullable_to_non_nullable
              as String,
      reason: freezed == reason
          ? _self.reason
          : reason // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
mixin _$RoomClosedPayload {
  String get reason;

  /// Create a copy of RoomClosedPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RoomClosedPayloadCopyWith<RoomClosedPayload> get copyWith =>
      _$RoomClosedPayloadCopyWithImpl<RoomClosedPayload>(
          this as RoomClosedPayload, _$identity);

  /// Serializes this RoomClosedPayload to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RoomClosedPayload &&
            (identical(other.reason, reason) || other.reason == reason));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, reason);

  @override
  String toString() {
    return 'RoomClosedPayload(reason: $reason)';
  }
}

/// @nodoc
abstract mixin class $RoomClosedPayloadCopyWith<$Res> {
  factory $RoomClosedPayloadCopyWith(
          RoomClosedPayload value, $Res Function(RoomClosedPayload) _then) =
      _$RoomClosedPayloadCopyWithImpl;
  @useResult
  $Res call({String reason});
}

/// @nodoc
class _$RoomClosedPayloadCopyWithImpl<$Res>
    implements $RoomClosedPayloadCopyWith<$Res> {
  _$RoomClosedPayloadCopyWithImpl(this._self, this._then);

  final RoomClosedPayload _self;
  final $Res Function(RoomClosedPayload) _then;

  /// Create a copy of RoomClosedPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? reason = null,
  }) {
    return _then(_self.copyWith(
      reason: null == reason
          ? _self.reason
          : reason // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _RoomClosedPayload implements RoomClosedPayload {
  const _RoomClosedPayload({this.reason = 'host_closed'});
  factory _RoomClosedPayload.fromJson(Map<String, dynamic> json) =>
      _$RoomClosedPayloadFromJson(json);

  @override
  @JsonKey()
  final String reason;

  /// Create a copy of RoomClosedPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RoomClosedPayloadCopyWith<_RoomClosedPayload> get copyWith =>
      __$RoomClosedPayloadCopyWithImpl<_RoomClosedPayload>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$RoomClosedPayloadToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RoomClosedPayload &&
            (identical(other.reason, reason) || other.reason == reason));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, reason);

  @override
  String toString() {
    return 'RoomClosedPayload(reason: $reason)';
  }
}

/// @nodoc
abstract mixin class _$RoomClosedPayloadCopyWith<$Res>
    implements $RoomClosedPayloadCopyWith<$Res> {
  factory _$RoomClosedPayloadCopyWith(
          _RoomClosedPayload value, $Res Function(_RoomClosedPayload) _then) =
      __$RoomClosedPayloadCopyWithImpl;
  @override
  @useResult
  $Res call({String reason});
}

/// @nodoc
class __$RoomClosedPayloadCopyWithImpl<$Res>
    implements _$RoomClosedPayloadCopyWith<$Res> {
  __$RoomClosedPayloadCopyWithImpl(this._self, this._then);

  final _RoomClosedPayload _self;
  final $Res Function(_RoomClosedPayload) _then;

  /// Create a copy of RoomClosedPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? reason = null,
  }) {
    return _then(_RoomClosedPayload(
      reason: null == reason
          ? _self.reason
          : reason // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

// dart format on
