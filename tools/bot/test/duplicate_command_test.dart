import 'package:bot_cli/bot_cli.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

void main() {
  test('duplicate commandId on the wire is acked duplicate and not re-applied',
      () async {
    final room = await HostedRoom.open(maxPlayers: 2, timings: fastTimings());
    try {
      await room.joinHost('host');
      final guest = await room.joinGuest(
        RoomInvite.parse(room.invite.toUri().toString()),
        'guest',
      );
      final gid = guest.playerId!;

      // Collect COMMAND_ACK statuses for the commandId under test.
      final statuses = <String>[];
      final sub = guest.transport.incomingMessages.listen((raw) {
        final decoded = EnvelopeCodec().decode(raw);
        if (decoded is! DecodeOk) return;
        final env = decoded.envelope;
        if (env.messageType == MessageType.commandAck &&
            env.payload['commandId'] == 'dup-1') {
          statuses.add(env.payload['status'] as String);
        }
      });

      Envelope setReady(bool ready) => MessageFactory().build(
            MessageType.setReady,
            payload: {'ready': ready},
            roomId: room.invite.roomId,
            commandId: 'dup-1',
          );

      bool guestReady() => room.host.snapshot.players
          .firstWhere((p) => p.playerId == gid)
          .ready;

      // First send is applied.
      guest.transport.send(setReady(true).encode());
      await HostedRoom.waitFor(
        () => statuses.contains('accepted'),
        what: 'first ACK accepted',
      );
      await HostedRoom.waitFor(guestReady, what: 'guest ready after first send');

      // Flip the flag with a fresh command, then replay the original envelope.
      expect((await guest.client.setReady(false)).succeeded, isTrue);
      await HostedRoom.waitFor(() => !guestReady(), what: 'guest unready');

      guest.transport.send(setReady(true).encode());
      await HostedRoom.waitFor(
        () => statuses.contains('duplicate'),
        what: 'duplicate ACK',
      );
      expect(statuses, ['accepted', 'duplicate']);
      expect(guestReady(), isFalse,
          reason: 'duplicate must not re-apply SET_READY');

      await sub.cancel();
    } finally {
      await room.dispose();
    }
  }, timeout: const Timeout(Duration(seconds: 60)));
}
