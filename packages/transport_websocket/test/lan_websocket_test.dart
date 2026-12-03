import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:transport_core/transport_core.dart';
import 'package:transport_websocket/transport_websocket.dart';

const _loopback = HostConfig(bindLoopbackOnly: true);

Future<void> until(bool Function() cond, {String what = 'condition'}) async {
  final deadline = DateTime.now().add(const Duration(seconds: 3));
  while (!cond()) {
    if (DateTime.now().isAfter(deadline)) fail('timed out waiting for $what');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

/// A started loopback host plus collectors for its events and messages.
class Harness {
  Harness(this.host, this.endpoint) {
    host.connectionEvents.listen(events.add);
    host.incomingMessages.listen(messages.add);
  }

  final LanWebSocketHostTransport host;
  final HostEndpoint endpoint;
  final List<PeerConnectionEvent> events = [];
  final List<IncomingMessage> messages = [];
  final List<LanWebSocketClientTransport> clients = [];

  int get port => endpoint.port;

  Future<LanWebSocketClientTransport> client({
    bool secure = false,
    String? fingerprint,
    List<String> hosts = const ['127.0.0.1'],
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final c = LanWebSocketClientTransport();
    clients.add(c);
    await c.connect(ConnectTarget(
      hosts: hosts,
      port: port,
      secure: secure,
      certFingerprint: fingerprint,
      timeout: timeout,
    ));
    return c;
  }

  List<PeerConnectionEvent> get connected =>
      events.whereType<PeerConnected>().toList();

  Future<void> close() async {
    for (final c in clients) {
      await c.dispose();
    }
    await host.dispose();
  }
}

Future<Harness> harness([HostConfig config = _loopback]) async {
  final host = LanWebSocketHostTransport();
  final endpoint = await host.startHost(config);
  return Harness(host, endpoint);
}

PeerDisconnected? disconnectOf(List<PeerConnectionEvent> events) {
  for (final e in events) {
    if (e is PeerDisconnected) return e;
  }
  return null;
}

void main() {
  group('plain ws', () {
    test('roundtrip in both directions', () async {
      final h = await harness();
      addTearDown(h.close);
      final c = await h.client();
      expect(c.state, TransportConnectionState.connected);
      expect(c.connectedHost, '127.0.0.1');

      await until(() => h.connected.length == 1, what: 'PeerConnected');
      expect(h.connected.single.peerId, matches(RegExp(r'^[0-9a-f]{32}$')));

      final fromHost = c.incomingMessages.first;
      h.host.broadcast('hello client');
      expect(await fromHost, 'hello client');

      c.send('hello host');
      await until(() => h.messages.isNotEmpty, what: 'host message');
      expect(h.messages.single.text, 'hello host');
      expect(h.messages.single.peerId, h.connected.single.peerId);
    });

    test('preserves order for a burst within the rate limit', () async {
      final h = await harness();
      addTearDown(h.close);
      final c = await h.client();
      final texts = [for (var i = 0; i < 20; i++) 'm$i'];
      for (final t in texts) {
        c.send(t);
      }
      await until(() => h.messages.length == 20, what: '20 messages');
      expect(h.messages.map((m) => m.text).toList(), texts);
    });

    test('broadcast honours except', () async {
      final h = await harness();
      addTearDown(h.close);
      final a = await h.client();
      final b = await h.client();
      await until(() => h.connected.length == 2, what: 'two peers');
      final idA = h.connected[0].peerId;

      final gotA = <String>[];
      final gotB = <String>[];
      a.incomingMessages.listen(gotA.add);
      b.incomingMessages.listen(gotB.add);
      h.host.broadcast('x', except: {idA});
      await until(() => gotB.isNotEmpty, what: 'b receives broadcast');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(gotB, ['x']);
      expect(gotA, isEmpty);
    });

    test('sendToPeer reaches only the addressed peer', () async {
      final h = await harness();
      addTearDown(h.close);
      final a = await h.client();
      final b = await h.client();
      await until(() => h.connected.length == 2, what: 'two peers');
      final gotB = b.incomingMessages.first;
      h.host.sendToPeer(h.connected[1].peerId, 'direct');
      expect(await gotB, 'direct');
      expect(a.state, TransportConnectionState.connected);
    });

    test('disconnectPeer closes with reason normal', () async {
      final h = await harness();
      addTearDown(h.close);
      final c = await h.client();
      await until(() => h.connected.length == 1, what: 'PeerConnected');
      final id = h.connected.single.peerId;

      await h.host.disconnectPeer(id);
      await until(() => disconnectOf(h.events) != null, what: 'PeerDisconnected');
      expect(disconnectOf(h.events)!.reason, PeerCloseReason.normal);
      expect(disconnectOf(h.events)!.peerId, id);
      await until(() => c.state == TransportConnectionState.disconnected,
          what: 'client disconnected');
    });

    test('stopHost emits hostStopped and closes clients', () async {
      final h = await harness();
      addTearDown(h.close);
      final c = await h.client();
      await until(() => h.connected.length == 1, what: 'PeerConnected');

      await h.host.stopHost();
      expect(h.host.isRunning, isFalse);
      await until(() => disconnectOf(h.events) != null, what: 'PeerDisconnected');
      expect(disconnectOf(h.events)!.reason, PeerCloseReason.hostStopped);
      await until(() => c.state == TransportConnectionState.disconnected,
          what: 'client disconnected');
    });

    test('maxConnections refuses extra clients without a PeerConnected',
        () async {
      final h = await harness(const HostConfig(
          bindLoopbackOnly: true, maxConnections: 1));
      addTearDown(h.close);
      await h.client();
      await until(() => h.connected.length == 1, what: 'first peer');

      final rejected = LanWebSocketClientTransport();
      addTearDown(rejected.dispose);
      await expectLater(
        rejected.connect(ConnectTarget(
            hosts: const ['127.0.0.1'],
            port: h.port,
            timeout: const Duration(seconds: 2))),
        throwsA(isA<TransportException>()
            .having((e) => e.failure, 'failure', TransportFailure.refused)),
      );
      expect(h.connected.length, 1);
    });

    test('oversize counts UTF-8 bytes, not characters', () async {
      final h = await harness(const HostConfig(
          bindLoopbackOnly: true, maxFrameBytes: 16));
      addTearDown(h.close);
      final c = await h.client();

      // 'é' is 2 bytes: 8 of them is exactly 16 bytes, allowed.
      c.send('é' * 8);
      await until(() => h.messages.length == 1, what: 'boundary message');

      // 9 characters but 18 bytes: over the limit.
      c.send('é' * 9);
      await until(() => disconnectOf(h.events) != null, what: 'PeerDisconnected');
      expect(disconnectOf(h.events)!.reason, PeerCloseReason.tooLarge);
      expect(h.messages.length, 1);
    });

    test('huge frame is cut off at the socket byte budget, host stays up',
        () async {
      final h = await harness(); // default 64 KB frames -> ~144 KB budget
      addTearDown(h.close);
      final raw = await WebSocket.connect('ws://127.0.0.1:${h.port}/ws');
      addTearDown(() => raw.close());
      await until(() => h.connected.length == 1, what: 'PeerConnected');

      raw.add('x' * (8 * 1024 * 1024)); // 8 MB in one frame
      await until(() => disconnectOf(h.events) != null,
          what: 'PeerDisconnected after byte budget trips');
      expect(h.messages, isEmpty, reason: 'oversize frame never delivered');

      // The host keeps serving normal clients.
      final c = await h.client();
      c.send('ok');
      await until(() => h.messages.length == 1, what: 'normal message');
    });

    test('flood beyond the token bucket is rateLimited', () async {
      final h = await harness(const HostConfig(
          bindLoopbackOnly: true, maxMessagesPerSecond: 5));
      addTearDown(h.close);
      final raw = await WebSocket.connect('ws://127.0.0.1:${h.port}/ws');
      addTearDown(() => raw.close());
      await until(() => h.connected.length == 1, what: 'PeerConnected');

      // Synchronous loop: no I/O can interleave, so every frame is queued
      // before the host reacts.
      for (var i = 0; i < 50; i++) {
        raw.add('f$i');
      }
      await until(() => disconnectOf(h.events) != null, what: 'PeerDisconnected');
      expect(disconnectOf(h.events)!.reason, PeerCloseReason.rateLimited);
      expect(h.messages.length, lessThan(50));
      expect(h.messages.length, lessThanOrEqualTo(6));
    });

    test('binary frame closes the peer with 1003', () async {
      final h = await harness();
      addTearDown(h.close);
      final raw = await WebSocket.connect('ws://127.0.0.1:${h.port}/ws');
      addTearDown(() => raw.close());
      // dart:io only processes the server's close frame while subscribed.
      raw.listen((_) {}, onError: (Object _) {}, onDone: () {});
      await until(() => h.connected.length == 1, what: 'PeerConnected');

      raw.add(Uint8List.fromList([1, 2, 3]));
      await until(() => disconnectOf(h.events) != null, what: 'PeerDisconnected');
      expect(h.messages, isEmpty);
      await until(() => raw.closeCode != null, what: 'client sees close');
      expect(raw.closeCode, WebSocketStatus.unsupportedData);
    });

    test('non-/ws path returns 404', () async {
      final h = await harness();
      addTearDown(h.close);
      final http = HttpClient();
      addTearDown(() => http.close(force: true));
      final req = await http.getUrl(Uri.parse('http://127.0.0.1:${h.port}/nope'));
      final res = await req.close();
      await res.drain<void>();
      expect(res.statusCode, HttpStatus.notFound);
      expect(h.connected, isEmpty);
    });

    test('startHost twice throws bindFailed', () async {
      final h = await harness();
      addTearDown(h.close);
      await expectLater(
        h.host.startHost(_loopback),
        throwsA(isA<TransportException>()
            .having((e) => e.failure, 'failure', TransportFailure.bindFailed)),
      );
    });

    test('connect to nothing listening fails with refused', () async {
      final h = await harness();
      final port = h.port;
      await h.host.stopHost();
      final c = LanWebSocketClientTransport();
      addTearDown(c.dispose);
      await expectLater(
        c.connect(ConnectTarget(
            hosts: const ['127.0.0.1'],
            port: port,
            timeout: const Duration(seconds: 2))),
        throwsA(isA<TransportException>().having(
            (e) => e.failure,
            'failure',
            anyOf(TransportFailure.refused, TransportFailure.unreachable))),
      );
      expect(c.state, TransportConnectionState.disconnected);
      await h.host.dispose();
    });

    test('multi-host race picks the reachable address', () async {
      final h = await harness();
      addTearDown(h.close);
      final c = await h.client(hosts: const ['192.0.2.1', '127.0.0.1']);
      expect(c.connectedHost, '127.0.0.1');
      expect(c.state, TransportConnectionState.connected);
    });

    test('all candidates unreachable throws a summarised failure', () async {
      final h = await harness();
      final port = h.port;
      await h.host.stopHost();
      final c = LanWebSocketClientTransport();
      addTearDown(c.dispose);
      await expectLater(
        c.connect(ConnectTarget(
            hosts: const ['127.0.0.1', '192.0.2.1'],
            port: port,
            timeout: const Duration(seconds: 1))),
        throwsA(isA<TransportException>()),
      );
      await h.host.dispose();
    });

    test('client send before connect throws notConnected', () async {
      final c = LanWebSocketClientTransport();
      addTearDown(c.dispose);
      expect(
        () => c.send('x'),
        throwsA(isA<TransportException>().having(
            (e) => e.failure, 'failure', TransportFailure.notConnected)),
      );
    });

    test('frames arriving after client dispose are dropped, not thrown',
        () async {
      final h = await harness();
      addTearDown(h.close);
      final c = await h.client();
      final got = <String>[];
      c.incomingMessages.listen(got.add);
      await until(() => h.connected.isNotEmpty, what: 'peer connected');
      for (var i = 0; i < 300; i++) {
        h.host.broadcast('frame-$i');
      }
      await until(() => got.isNotEmpty, what: 'first frame');
      // Late frames still in the socket must not hit the closed controller
      // ("Cannot add new events after calling close" as an uncaught error).
      await c.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });

    test('second connect while connected throws StateError', () async {
      final h = await harness();
      addTearDown(h.close);
      final c = await h.client();
      await expectLater(
        c.connect(ConnectTarget(hosts: const ['127.0.0.1'], port: h.port)),
        throwsStateError,
      );
    });
  });

  group('wss with pinned fingerprint', () {
    test('correct fingerprint connects and carries messages', () async {
      final h = await harness(const HostConfig(
          bindLoopbackOnly: true, secure: true));
      addTearDown(h.close);
      expect(h.endpoint.secure, isTrue);
      final c = await h.client(
          secure: true, fingerprint: h.endpoint.certFingerprint);
      await until(() => h.connected.length == 1, what: 'PeerConnected');
      c.send('secure hi');
      await until(() => h.messages.isNotEmpty, what: 'host message');
      expect(h.messages.single.text, 'secure hi');
    });

    test('wrong fingerprint is rejected as certificateMismatch', () async {
      final h = await harness(const HostConfig(
          bindLoopbackOnly: true, secure: true));
      addTearDown(h.close);
      final c = LanWebSocketClientTransport();
      addTearDown(c.dispose);
      await expectLater(
        c.connect(ConnectTarget(
          hosts: const ['127.0.0.1'],
          port: h.port,
          secure: true,
          certFingerprint: '0' * 64,
          timeout: const Duration(seconds: 3),
        )),
        throwsA(isA<TransportException>().having((e) => e.failure, 'failure',
            TransportFailure.certificateMismatch)),
      );
      expect(h.connected, isEmpty);
    });

    test('secure connect without a fingerprint is an argument error', () async {
      final c = LanWebSocketClientTransport();
      addTearDown(c.dispose);
      await expectLater(
        c.connect(const ConnectTarget(hosts: ['127.0.0.1'], port: 1, secure: true)),
        throwsArgumentError,
      );
    });

    test('fingerprint is 64 lowercase hex and differs per generation', () {
      final a = TlsIdentity.generate().fingerprint;
      final b = TlsIdentity.generate().fingerprint;
      expect(a, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(b, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(a, isNot(b));
    });

    test('fingerprintsMatch is exact', () {
      expect(fingerprintsMatch('abc', 'abc'), isTrue);
      expect(fingerprintsMatch('abc', 'abd'), isFalse);
      expect(fingerprintsMatch('abc', 'abcd'), isFalse);
    });
  });

  group('NetworkInterfaceSelector', () {
    test('prefers Wi-Fi names, then 192.168, 10/8, 172.16/12', () {
      final ranked = NetworkInterfaceSelector.rank(const [
        LocalIpv4('bridge100', '172.20.0.1'),
        LocalIpv4('en0', '10.0.0.5'),
        LocalIpv4('en1', '192.168.1.7'),
      ]);
      expect(ranked, ['192.168.1.7', '10.0.0.5', '172.20.0.1']);
    });

    test('drops VPN, cellular, CGNAT, public and link-local addresses', () {
      final ranked = NetworkInterfaceSelector.rank(const [
        LocalIpv4('utun3', '10.8.0.2'),
        LocalIpv4('rmnet_data0', '10.1.2.3'),
        LocalIpv4('en0', '100.100.1.1'),
        LocalIpv4('en0', '8.8.8.8'),
        LocalIpv4('en0', '169.254.1.1'),
        LocalIpv4('lo0', '127.0.0.1'),
        LocalIpv4('tailscale0', '192.168.5.5'),
      ]);
      expect(ranked, isEmpty);
    });

    test('dedupes and caps at maxCandidates', () {
      final ranked = NetworkInterfaceSelector.rank(const [
        LocalIpv4('en0', '192.168.0.2'),
        LocalIpv4('en0', '192.168.0.2'),
        LocalIpv4('en1', '192.168.0.3'),
        LocalIpv4('en2', '192.168.0.4'),
        LocalIpv4('en3', '192.168.0.5'),
      ]);
      expect(ranked.length, NetworkInterfaceSelector.maxCandidates);
      expect(ranked.toSet().length, ranked.length);
    });

    test('diagnose explains an empty result', () {
      expect(NetworkInterfaceSelector.diagnose(const []),
          LanAddressStatus.noIpv4);
      expect(NetworkInterfaceSelector.diagnose(const [LocalIpv4('lo0', '127.0.0.1')]),
          LanAddressStatus.noIpv4);
      expect(NetworkInterfaceSelector.diagnose(const [LocalIpv4('en0', '169.254.9.9')]),
          LanAddressStatus.linkLocalOnly);
      expect(NetworkInterfaceSelector.diagnose(const [LocalIpv4('utun0', '10.8.0.2')]),
          LanAddressStatus.onlyVpnOrCellular);
      expect(NetworkInterfaceSelector.diagnose(const [LocalIpv4('en0', '100.64.1.1')]),
          LanAddressStatus.noPrivateRange);
      expect(NetworkInterfaceSelector.diagnose(const [LocalIpv4('en0', '192.168.1.2')]),
          LanAddressStatus.usable);
    });
  });
}
