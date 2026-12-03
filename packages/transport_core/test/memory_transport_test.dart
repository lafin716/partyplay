import 'dart:async';

import 'package:test/test.dart';
import 'package:transport_core/transport_core.dart';

void main() {
  test('memory transport roundtrip, ordering and close', () async {
    final net = MemoryNetwork();
    final host = net.createHost('10.0.0.1');
    final ep = await host.startHost(const HostConfig(maxConnections: 1));
    final events = <PeerConnectionEvent>[];
    host.connectionEvents.listen(events.add);
    final got = <String>[];
    host.incomingMessages.listen((m) {
      got.add(m.text);
      host.sendToPeer(m.peerId, 'echo:${m.text}');
    });

    final c = net.createClient();
    final echoes = <String>[];
    c.incomingMessages.listen(echoes.add);
    await c.connect(
        ConnectTarget(hosts: ['1.1.1.1', ...ep.addresses], port: ep.port));
    expect(c.connectedHost, '10.0.0.1');
    for (var i = 0; i < 5; i++) {
      c.send('m$i');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(got, ['m0', 'm1', 'm2', 'm3', 'm4']);
    expect(echoes.first, 'echo:m0');

    final c2 = net.createClient();
    await expectLater(
        c2.connect(ConnectTarget(hosts: ep.addresses, port: ep.port)),
        throwsA(isA<TransportException>()));

    await host.stopHost();
    await Future<void>.delayed(Duration.zero);
    expect(c.state, TransportConnectionState.disconnected);
    expect(events.whereType<PeerDisconnected>().single.reason,
        PeerCloseReason.hostStopped);
  });
}
