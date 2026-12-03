import 'dart:async';

import 'package:flutter/services.dart';
import 'package:transport_nearby/transport_nearby.dart';

/// [NearbyPlatform] over the app's native bridges
/// (docs/architecture/NEARBY_CHANNEL.md; Android `NearbyBridge.kt`,
/// iOS `NearbyBridge.swift`).
///
/// One instance per app: the event channel has a single native sink, so the
/// event stream is shared by every transport created from this platform.
class MethodChannelNearbyPlatform implements NearbyPlatform {
  MethodChannelNearbyPlatform({
    MethodChannel method = const MethodChannel('app.partyplay/nearby'),
    EventChannel events = const EventChannel('app.partyplay/nearby/events'),
  })  : _method = method,
        _eventChannel = events;

  final MethodChannel _method;
  final EventChannel _eventChannel;

  late final Stream<NearbyEvent> _events = _eventChannel
      .receiveBroadcastStream()
      .map(NearbyEvent.fromMap)
      .where((e) => e != null)
      .cast<NearbyEvent>()
      // Native errors on the event stream are not actionable per event.
      .handleError((Object _) {})
      .asBroadcastStream();

  @override
  Stream<NearbyEvent> get events => _events;

  Future<T?> _call<T>(String name, [Map<String, Object?>? args]) async {
    try {
      return await _method.invokeMethod<T>(name, args);
    } on PlatformException catch (e) {
      throw NearbyPlatformException(e.code, e.message ?? '');
    } on MissingPluginException {
      // No native bridge (unsupported platform, widget tests).
      throw const NearbyPlatformException(
          NearbyErrorCode.unavailable, 'no native bridge');
    }
  }

  @override
  Future<bool> ensurePermissions() async =>
      await _call<bool>('ensurePermissions') ?? false;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _call<bool>('isAvailable') ?? false;
    } on NearbyPlatformException {
      return false;
    }
  }

  @override
  Future<void> startAdvertising(String endpointInfo) =>
      _call<void>('startAdvertising', {'endpointInfo': endpointInfo});

  @override
  Future<void> stopAdvertising() => _call<void>('stopAdvertising');

  @override
  Future<void> startDiscovery() => _call<void>('startDiscovery');

  @override
  Future<void> stopDiscovery() => _call<void>('stopDiscovery');

  @override
  Future<void> requestConnection(String endpointId, String endpointInfo) =>
      _call<void>('requestConnection',
          {'endpointId': endpointId, 'endpointInfo': endpointInfo});

  @override
  Future<void> acceptConnection(String endpointId) =>
      _call<void>('acceptConnection', {'endpointId': endpointId});

  @override
  Future<void> rejectConnection(String endpointId) =>
      _call<void>('rejectConnection', {'endpointId': endpointId});

  @override
  Future<void> sendBytes(String endpointId, Uint8List bytes) =>
      _call<void>('sendBytes', {'endpointId': endpointId, 'bytes': bytes});

  @override
  Future<void> disconnect(String endpointId) =>
      _call<void>('disconnect', {'endpointId': endpointId});

  @override
  Future<void> stopAll() => _call<void>('stopAll');
}
