import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:transport_core/transport_core.dart';
import 'package:transport_nearby/testing.dart';
import 'package:transport_nearby/transport_nearby.dart';

Future<void> pump([int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

ConnectTarget nb(String? name, {int ms = 500}) => ConnectTarget(
    hosts: const [],
    port: 0,
    nearbyName: name,
    timeout: Duration(milliseconds: ms));

/// Platform whose events the test drives by hand.
class _ScriptedPlatform implements NearbyPlatform {
  final ctl = StreamController<NearbyEvent>.broadcast();
  final calls = <String>[];
  @override
  Stream<NearbyEvent> get events => ctl.stream;
  @override
  Future<bool> ensurePermissions() async => true;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<void> startAdvertising(String endpointInfo) async {}
  @override
  Future<void> stopAdvertising() async {}
  @override
  Future<void> startDiscovery() async {}
  @override
  Future<void> stopDiscovery() async {}
  @override
  Future<void> requestConnection(String id, String info) async {}
  @override
  Future<void> acceptConnection(String id) async => calls.add('accept $id');
  @override
  Future<void> rejectConnection(String id) async => calls.add('reject $id');
  @override
  Future<void> sendBytes(String id, Uint8List bytes) async {}
  @override
  Future<void> disconnect(String id) async => calls.add('disconnect $id');
  @override
  Future<void> stopAll() async {}
}

void main() {
  group('framing', () {
    test('roundtrip: empty, multibyte, multi-chunk', () {
      final enc = FrameEncoder();
      final asm = FrameAssembler(maxFrameBytes: 1 << 20);
      for (final text in ['', '안녕 🃏', 'x' * (kChunkDataBytes * 3 + 7)]) {
        final chunks = enc.encode(text);
        expect(chunks.every((c) => c.length <= kNearbyMaxPayloadBytes), true);
        String? out;
        for (final c in chunks) {
          out = asm.add(c);
        }
        expect(out, text);
      }
      expect(enc.encode('x' * (kChunkDataBytes + 1)).length, 2);
    });

    test('too large and malformed', () {
      final big = FrameEncoder().encode('y' * (100 * 1024));
      final asm = FrameAssembler(maxFrameBytes: 64 * 1024);
      expect(
          () => big.forEach(asm.add),
          throwsA(isA<FrameError>()
              .having((e) => e.kind, 'kind', FrameErrorKind.tooLarge)));

      final a2 = FrameAssembler(maxFrameBytes: 1 << 20);
      expect(() => a2.add(Uint8List(3)), throwsA(isA<FrameError>()));
      final two = FrameEncoder().encode('z' * (kChunkDataBytes + 5));
      expect(() => a2.add(two[1]), throwsA(isA<FrameError>())); // first missing
      final bad = Uint8List.fromList(FrameEncoder().encode('ok').single)
        ..[9] = 0xff;
      expect(
          () => FrameAssembler(maxFrameBytes: 100).add(bad),
          throwsA(isA<FrameError>()
              .having((e) => e.kind, 'kind', FrameErrorKind.malformed)));
    });

    test('event map parsing masks authToken', () {
      final e = NearbyEvent.fromMap({
        'type': 'connectionInitiated',
        'endpointId': 'E1',
        'endpointInfo': 'PPx',
        'authToken': '9876',
        'incoming': true,
      }) as ConnectionInitiated;
      expect(e.authToken, '9876');
      expect(e.toString().contains('9876'), false);
      expect(NearbyEvent.fromMap({'type': 'nope', 'endpointId': 'x'}), isNull);
      expect(NearbyEvent.fromMap('junk'), isNull);
      final p = NearbyEvent.fromMap({
        'type': 'payload',
        'endpointId': 'E',
        'bytes': [1, 2]
      });
      expect((p as PayloadReceived).bytes, [1, 2]);
    });
  });

  group('host/client', () {
    late FakeNearbyNetwork net;
    late NearbyHostTransport host;
    late HostEndpoint ep;
    final events = <PeerConnectionEvent>[];
    final msgs = <IncomingMessage>[];

    setUp(() async {
      net = FakeNearbyNetwork();
      host = NearbyHostTransport(net.createPlatform(), random: Random(1));
      events.clear();
      msgs.clear();
      host.connectionEvents.listen(events.add);
      host.incomingMessages.listen(msgs.add);
      ep = await host.startHost(const HostConfig(maxConnections: 2));
    });
    tearDown(() => host.dispose());

    test('advertises a QR-safe name, no LAN address', () {
      expect(ep.addresses, isEmpty);
      expect(RegExp(r'^[A-Za-z0-9]{6,32}$').hasMatch(ep.nearbyName!), true);
    });

    test('roundtrip incl. a frame larger than one payload', () async {
      final c = NearbyClientTransport(net.createPlatform());
      final got = <String>[];
      c.incomingMessages.listen(got.add);
      await c.connect(nb(ep.nearbyName));
      expect(c.state, TransportConnectionState.connected);
      expect(c.connectedHost, isNull);
      await pump();
      final peer = (events.single as PeerConnected).peerId;
      final big = jsonEncode({'d': '가' * 30000}); // ~90 KB utf-8
      c.send('hello');
      host.sendToPeer(peer, big);
      await pump(60);
      expect(msgs.single.text, 'hello');
      expect(msgs.single.peerId, peer);
      expect(got, [big]);
      await c.dispose();
    });

    test('wrong name times out; no name is unreachable', () async {
      final c = NearbyClientTransport(net.createPlatform());
      await expectLater(
          c.connect(nb('PPnobody00', ms: 100)),
          throwsA(isA<TransportException>()
              .having((e) => e.failure, 'f', TransportFailure.timeout)));
      expect(c.state, TransportConnectionState.disconnected);
      await expectLater(
          c.connect(nb(null)),
          throwsA(isA<TransportException>()
              .having((e) => e.failure, 'f', TransportFailure.unreachable)));
    });

    test('permission denied and unavailable', () async {
      final c = NearbyClientTransport(net.createPlatform(permitted: false));
      await expectLater(
          c.connect(nb(ep.nearbyName)),
          throwsA(isA<TransportException>().having(
              (e) => e.failure, 'f', TransportFailure.permissionDenied)));
      final h = NearbyHostTransport(net.createPlatform(available: false));
      await expectLater(
          h.startHost(const HostConfig()),
          throwsA(isA<TransportException>()
              .having((e) => e.failure, 'f', TransportFailure.bindFailed)));
      final h2 = NearbyHostTransport(net.createPlatform(permitted: false));
      await expectLater(
          h2.startHost(const HostConfig()),
          throwsA(isA<TransportException>().having(
              (e) => e.failure, 'f', TransportFailure.permissionDenied)));
    });

    test('connection cap rejects extra peers', () async {
      final cs =
          List.generate(3, (_) => NearbyClientTransport(net.createPlatform()));
      await cs[0].connect(nb(ep.nearbyName));
      await cs[1].connect(nb(ep.nearbyName));
      await expectLater(
          cs[2].connect(nb(ep.nearbyName)),
          throwsA(isA<TransportException>()
              .having((e) => e.failure, 'f', TransportFailure.refused)));
      await pump();
      expect(events.whereType<PeerConnected>().length, 2);
    });

    test('disconnectPeer, remote close and host stop', () async {
      final a = NearbyClientTransport(net.createPlatform());
      final b = NearbyClientTransport(net.createPlatform());
      await a.connect(nb(ep.nearbyName));
      await b.connect(nb(ep.nearbyName));
      await pump();
      final ids =
          events.whereType<PeerConnected>().map((e) => e.peerId).toList();
      await host.disconnectPeer(ids[0], reason: PeerCloseReason.serverFull);
      await pump();
      expect(a.state, TransportConnectionState.disconnected);
      expect(events.whereType<PeerDisconnected>().single.reason,
          PeerCloseReason.serverFull);
      await host.stopHost();
      await pump();
      expect(b.state, TransportConnectionState.disconnected);
      expect(events.whereType<PeerDisconnected>().last.reason,
          PeerCloseReason.hostStopped);
      expect(() => b.send('x'), throwsA(isA<TransportException>()));
    });

    test('flooding peer is rate limited', () async {
      final h = NearbyHostTransport(net.createPlatform());
      final ev = <PeerConnectionEvent>[];
      h.connectionEvents.listen(ev.add);
      final e2 = await h.startHost(const HostConfig(maxMessagesPerSecond: 5));
      final raw = net.createPlatform();
      final c = NearbyClientTransport(raw);
      await c.connect(nb(e2.nearbyName));
      for (var i = 0; i < 20; i++) {
        c.send('m$i');
      }
      await pump(80);
      expect(ev.whereType<PeerDisconnected>().single.reason,
          PeerCloseReason.rateLimited);
      await h.dispose();
    });

    test('oversized frame closes the peer as tooLarge', () async {
      final c = NearbyClientTransport(net.createPlatform());
      await c.connect(nb(ep.nearbyName));
      c.send('q' * (70 * 1024));
      await pump(60);
      expect(events.whereType<PeerDisconnected>().single.reason,
          PeerCloseReason.tooLarge);
      expect(msgs, isEmpty);
    });
  });

  test('link loss is reported on both sides', () async {
    final net = FakeNearbyNetwork();
    final hp = net.createPlatform();
    final host = NearbyHostTransport(hp);
    final ev = <PeerConnectionEvent>[];
    host.connectionEvents.listen(ev.add);
    final ep = await host.startHost(const HostConfig());
    final cp = net.createPlatform();
    final c = NearbyClientTransport(cp);
    await c.connect(nb(ep.nearbyName));
    await pump();
    net.dropLink(hp, cp);
    await pump();
    expect(c.state, TransportConnectionState.disconnected);
    expect((ev.last as PeerDisconnected).reason, PeerCloseReason.remoteClosed);
    // a fresh connect (resume) works again
    await c.connect(nb(ep.nearbyName));
    expect(c.state, TransportConnectionState.connected);
    await host.dispose();
  });

  test('composite host + fallback client: nearby first, LAN fallback',
      () async {
    final nnet = FakeNearbyNetwork();
    final mnet = MemoryNetwork();
    final host = CompositeHostTransport({
      'nb': NearbyHostTransport(nnet.createPlatform()),
      'ws': mnet.createHost('10.0.0.2'),
    });
    final ev = <PeerConnectionEvent>[];
    final msgs = <IncomingMessage>[];
    host.connectionEvents.listen(ev.add);
    host.incomingMessages.listen(msgs.add);
    final ep = await host.startHost(const HostConfig());
    expect(ep.addresses, ['10.0.0.2']);
    expect(ep.nearbyName, isNotNull);
    final target = ConnectTarget(
        hosts: ep.addresses, port: ep.port, nearbyName: ep.nearbyName);

    FallbackClientTransport client(NearbyPlatform p) =>
        FallbackClientTransport([
          ClientRoute(
              name: 'nearby',
              transport: NearbyClientTransport(p),
              canHandle: (t) => t.nearbyName != null,
              timeout: const Duration(milliseconds: 300)),
          ClientRoute(
              name: 'lan',
              transport: mnet.createClient(),
              canHandle: (t) => t.hosts.isNotEmpty),
        ]);

    final viaNearby = client(nnet.createPlatform());
    await viaNearby.connect(target);
    expect(viaNearby.activeRoute, 'nearby');
    expect(viaNearby.connectedHost, isNull);

    final viaLan = client(nnet.createPlatform(permitted: false));
    await viaLan.connect(target);
    expect(viaLan.activeRoute, 'lan');
    expect(viaLan.lastErrors['nearby']!.failure,
        TransportFailure.permissionDenied);

    viaNearby.send('a');
    viaLan.send('b');
    await pump(40);
    expect(msgs.map((m) => m.text).toSet(), {'a', 'b'});
    expect(msgs.map((m) => m.peerId.split(':').first).toSet(), {'nb', 'ws'});
    await host.dispose();
    await viaNearby.dispose();
    await viaLan.dispose();
  });

  test('accepted connection without a result frees its slot after timeout',
      () async {
    final p = _ScriptedPlatform();
    final h = NearbyHostTransport(p,
        pendingTimeout: const Duration(milliseconds: 50));
    await h.startHost(const HostConfig(maxConnections: 1));
    ConnectionInitiated init(String id) => ConnectionInitiated(id,
        endpointInfo: 'x', authToken: 't', incoming: true);
    p.ctl.add(init('e1'));
    await pump();
    p.ctl.add(init('e2')); // slot still held by e1
    await pump();
    expect(p.calls, ['accept e1', 'reject e2']);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(p.calls.last, 'disconnect e1');
    p.ctl.add(init('e3'));
    await pump();
    expect(p.calls.last, 'accept e3');
    await h.dispose();
  });

  test('rate limit counts messages, not chunks', () async {
    final p = _ScriptedPlatform();
    final h = NearbyHostTransport(p);
    final got = <IncomingMessage>[];
    final ev = <PeerConnectionEvent>[];
    h.incomingMessages.listen(got.add);
    h.connectionEvents.listen(ev.add);
    await h.startHost(const HostConfig(maxMessagesPerSecond: 4));
    p.ctl.add(const ConnectionInitiated('e1',
        endpointInfo: 'x', authToken: 't', incoming: true));
    await pump();
    p.ctl.add(const ConnectionResult('e1', success: true));
    await pump();
    final enc = FrameEncoder();
    // 4 messages of 2 chunks each = 8 payloads within a burst of 4.
    for (var i = 0; i < 4; i++) {
      final chunks = enc.encode('$i${'z' * 40000}');
      expect(chunks.length, 2);
      for (final c in chunks) {
        p.ctl.add(PayloadReceived('e1', c));
      }
    }
    await pump();
    expect(got.length, 4);
    expect(ev.whereType<PeerDisconnected>(), isEmpty);
    await h.dispose();
  });
}
