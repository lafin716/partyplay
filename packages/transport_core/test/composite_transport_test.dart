import 'dart:async';

import 'package:test/test.dart';
import 'package:transport_core/transport_core.dart';

class _FailingHost implements HostTransport {
  @override
  Future<HostEndpoint> startHost(HostConfig config) async =>
      throw const TransportException(TransportFailure.bindFailed, 'nope');
  @override
  bool get isRunning => false;
  @override
  Future<void> stopHost() async {}
  @override
  void sendToPeer(PeerId peerId, String text) {}
  @override
  void broadcast(String text, {Set<PeerId> except = const {}}) {}
  @override
  Future<void> disconnectPeer(PeerId peerId,
      {PeerCloseReason reason = PeerCloseReason.normal}) async {}
  @override
  Stream<PeerConnectionEvent> get connectionEvents => const Stream.empty();
  @override
  Stream<IncomingMessage> get incomingMessages => const Stream.empty();
  @override
  Future<void> dispose() async {}
}

/// Wraps a host so its endpoint looks like a Nearby one (no addresses).
class _NearbyLike implements HostTransport {
  _NearbyLike(this.inner);
  final HostTransport inner;
  HostEndpoint? innerEndpoint;
  @override
  Future<HostEndpoint> startHost(HostConfig config) async {
    innerEndpoint = await inner.startHost(config);
    return const HostEndpoint(
        addresses: [], port: 0, secure: false, nearbyName: 'PPnearby1');
  }

  @override
  bool get isRunning => inner.isRunning;
  @override
  Future<void> stopHost() => inner.stopHost();
  @override
  void sendToPeer(PeerId peerId, String text) => inner.sendToPeer(peerId, text);
  @override
  void broadcast(String text, {Set<PeerId> except = const {}}) =>
      inner.broadcast(text, except: except);
  @override
  Future<void> disconnectPeer(PeerId peerId,
          {PeerCloseReason reason = PeerCloseReason.normal}) =>
      inner.disconnectPeer(peerId, reason: reason);
  @override
  Stream<PeerConnectionEvent> get connectionEvents => inner.connectionEvents;
  @override
  Stream<IncomingMessage> get incomingMessages => inner.incomingMessages;
  @override
  Future<void> dispose() => inner.dispose();
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  group('CompositeHostTransport', () {
    test('merges endpoints, namespaces peers, routes messages', () async {
      final nb = MemoryNetwork();
      final lan = MemoryNetwork();
      final nbHost = _NearbyLike(nb.createHost('nb'));
      final host = CompositeHostTransport({
        'nb': nbHost,
        'ws': lan.createHost('192.168.0.2'),
      });
      final ep = await host.startHost(const HostConfig(maxConnections: 8));
      expect(ep.addresses, ['192.168.0.2']);
      expect(ep.nearbyName, 'PPnearby1');
      expect(host.activeRoutes, {'nb', 'ws'});

      final connected = <PeerId>[];
      host.connectionEvents
          .listen((e) => e is PeerConnected ? connected.add(e.peerId) : null);
      final got = <String>[];
      host.incomingMessages.listen((m) => got.add('${m.peerId}|${m.text}'));

      final c1 = nb.createClient();
      await c1.connect(
          ConnectTarget(hosts: const ['nb'], port: nbHost.innerEndpoint!.port));
      final lanPort = ep.port;
      final c2 = lan.createClient();
      await c2
          .connect(ConnectTarget(hosts: const ['192.168.0.2'], port: lanPort));
      await _settle();
      expect(connected.length, 2);
      expect(connected.where((p) => p.startsWith('nb:')).length, 1);
      expect(connected.where((p) => p.startsWith('ws:')).length, 1);

      final r1 = <String>[];
      final r2 = <String>[];
      c1.incomingMessages.listen(r1.add);
      c2.incomingMessages.listen(r2.add);
      c1.send('hi');
      host.broadcast('all',
          except: {connected.firstWhere((p) => p.startsWith('ws:'))});
      host.sendToPeer(
          connected.firstWhere((p) => p.startsWith('ws:')), 'only2');
      await _settle();
      expect(got.single, startsWith('nb:'));
      expect(r1, ['all']);
      expect(r2, ['only2']);

      await host.stopHost();
      await _settle();
      expect(c1.state, TransportConnectionState.disconnected);
      expect(c2.state, TransportConnectionState.disconnected);
      await host.dispose();
    });

    test('starts when one route fails and records the error', () async {
      final lan = MemoryNetwork();
      final host = CompositeHostTransport(
          {'nb': _FailingHost(), 'ws': lan.createHost('10.0.0.1')});
      final ep = await host.startHost(const HostConfig());
      expect(ep.addresses, ['10.0.0.1']);
      expect(ep.nearbyName, isNull);
      expect(host.startErrors.keys, ['nb']);
      expect(host.activeRoutes, {'ws'});
      await host.dispose();
    });

    test('throws when every route fails', () async {
      final host = CompositeHostTransport({'a': _FailingHost()});
      await expectLater(host.startHost(const HostConfig()),
          throwsA(isA<TransportException>()));
    });

    test('local routes are excluded from the endpoint but carry peers',
        () async {
      final lo = MemoryNetwork();
      final lan = MemoryNetwork();
      final host = CompositeHostTransport(
          {'ws': lan.createHost('10.0.0.1'), 'lo': lo.createHost('loopback')},
          localRoutes: {'lo'});
      final ep = await host.startHost(const HostConfig(port: 45601));
      expect(ep.addresses, ['10.0.0.1']);
      final ids = <PeerId>[];
      host.connectionEvents.listen((e) {
        if (e is PeerConnected) ids.add(e.peerId);
      });
      final c = lo.createClient();
      await c.connect(const ConnectTarget(hosts: ['loopback'], port: 45601));
      await _settle();
      expect(ids.single, startsWith('lo:'));
      await host.dispose();
    });

    test('fails when only local routes start', () async {
      final lo = MemoryNetwork();
      final host = CompositeHostTransport(
          {'nb': _FailingHost(), 'lo': lo.createHost('loopback')},
          localRoutes: {'lo'});
      await expectLater(host.startHost(const HostConfig()),
          throwsA(isA<TransportException>()));
      expect(host.isRunning, false);
      expect(() => CompositeHostTransport({'lo': lo.createHost('x')},
          localRoutes: {'lo'}), throwsArgumentError);
    });

    test('enforces the combined connection cap', () async {
      final a = MemoryNetwork();
      final b = MemoryNetwork();
      final host = CompositeHostTransport(
          {'a': a.createHost('10.0.0.1'), 'b': b.createHost('10.0.0.2')});
      await host.startHost(const HostConfig(port: 45555, maxConnections: 1));
      final conns = <PeerId>[];
      host.connectionEvents.listen((e) {
        if (e is PeerConnected) conns.add(e.peerId);
      });
      final ca = a.createClient();
      await ca.connect(const ConnectTarget(hosts: ['10.0.0.1'], port: 45555));
      final cb = b.createClient();
      await cb.connect(const ConnectTarget(hosts: ['10.0.0.2'], port: 45555));
      await _settle();
      expect(conns, hasLength(1));
      expect(conns.single, startsWith('a:'));
      expect(cb.state, TransportConnectionState.disconnected);
      expect(ca.state, TransportConnectionState.connected);
      await host.dispose();
    });
  });

  group('FallbackClientTransport', () {
    test('uses the first route that connects and forwards traffic', () async {
      final lan = MemoryNetwork();
      final h = lan.createHost('10.0.0.9');
      final ep = await h.startHost(const HostConfig());
      final echo = <String>[];
      h.incomingMessages.listen((m) {
        echo.add(m.text);
        h.sendToPeer(m.peerId, 'pong');
      });

      final nbNet = MemoryNetwork(); // nothing hosted there
      final c = FallbackClientTransport([
        ClientRoute(
            name: 'nearby',
            transport: nbNet.createClient(),
            canHandle: (t) => t.nearbyName != null,
            timeout: const Duration(milliseconds: 50)),
        ClientRoute(
            name: 'lan',
            transport: lan.createClient(),
            canHandle: (t) => t.hosts.isNotEmpty),
      ]);
      final states = <TransportConnectionState>[];
      c.connectionState.listen(states.add);
      final got = <String>[];
      c.incomingMessages.listen(got.add);
      await c.connect(ConnectTarget(
          hosts: ep.addresses, port: ep.port, nearbyName: 'PPnearby1'));
      expect(c.activeRoute, 'lan');
      expect(c.lastErrors.keys, ['nearby']);
      expect(c.connectedHost, '10.0.0.9');
      expect(c.state, TransportConnectionState.connected);
      c.send('ping');
      await _settle();
      expect(echo, ['ping']);
      expect(got, ['pong']);

      await h.stopHost();
      await _settle();
      expect(c.state, TransportConnectionState.disconnected);
      expect(states.last, TransportConnectionState.disconnected);
      await c.dispose();
      await h.dispose();
    });

    test('skips routes that cannot handle the target; throws when none',
        () async {
      final net = MemoryNetwork();
      final c = FallbackClientTransport([
        ClientRoute(
            name: 'nearby',
            transport: net.createClient(),
            canHandle: (t) => t.nearbyName != null),
      ]);
      await expectLater(
          c.connect(const ConnectTarget(hosts: ['10.0.0.1'], port: 1)),
          throwsA(isA<TransportException>().having(
              (e) => e.failure, 'failure', TransportFailure.unreachable)));
      expect(c.state, TransportConnectionState.disconnected);
      expect(() => c.send('x'), throwsA(isA<TransportException>()));
      await c.dispose();
    });
  });
}
