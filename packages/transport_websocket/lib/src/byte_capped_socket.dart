import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Per-connection inbound byte budget enforced *below* the WebSocket layer.
///
/// dart:io buffers a whole WebSocket message before handing it to the
/// listener and exposes no max-frame option, so a frame-size check in the
/// listener runs too late: an unauthenticated peer could stream a huge frame
/// and exhaust host memory first. Counting raw bytes on the socket bounds
/// what any single connection can make the host buffer.
///
/// Token bucket in bytes: [capacityBytes] burst, refilled at [bytesPerSecond].
/// When a connection overdraws, its socket is destroyed immediately.
class ByteBudget {
  const ByteBudget({required this.capacityBytes, required this.bytesPerSecond});

  /// Budget derived from the transport's frame limit: room for the HTTP
  /// upgrade request plus two max-size frames in a burst, sustained at two
  /// max-size frames per second. Real PartyPlay clients send small commands,
  /// so this is far above legitimate traffic.
  factory ByteBudget.forFrameLimit(int maxFrameBytes) => ByteBudget(
        capacityBytes: 2 * maxFrameBytes + 16 * 1024,
        bytesPerSecond: 2 * maxFrameBytes,
      );

  final int capacityBytes;
  final int bytesPerSecond;
}

/// Wraps a server socket stream so each accepted [Socket] is byte-capped.
/// Pass to [HttpServer.listenOn]. Works for plain and TLS server sockets
/// (TLS sockets yield decrypted bytes, which is what is counted).
class ByteCappedServerSocket extends StreamView<Socket>
    implements ServerSocket {
  ByteCappedServerSocket(
    Stream<Socket> accepted, {
    required this.address,
    required this.port,
    required Future<void> Function() close,
    required ByteBudget budget,
    void Function()? onOverBudget,
  })  : _close = close,
        super(accepted.map((s) => ByteCappedSocket(s, budget, onOverBudget)));

  final Future<void> Function() _close;

  @override
  final InternetAddress address;

  @override
  final int port;

  @override
  Future<ServerSocket> close() async {
    await _close();
    return this;
  }
}

/// A [Socket] whose inbound stream is metered by a [ByteBudget].
class ByteCappedSocket extends StreamView<Uint8List> implements Socket {
  ByteCappedSocket(Socket inner, ByteBudget budget, [void Function()? onTrip])
      : this._(inner, _Meter(inner, budget, onTrip));

  ByteCappedSocket._(this._inner, _Meter meter)
      : super(_inner.transform(meter.transformer));

  final Socket _inner;

  // --- Socket ---------------------------------------------------------------
  @override
  InternetAddress get address => _inner.address;
  @override
  int get port => _inner.port;
  @override
  InternetAddress get remoteAddress => _inner.remoteAddress;
  @override
  int get remotePort => _inner.remotePort;
  @override
  bool setOption(SocketOption option, bool enabled) =>
      _inner.setOption(option, enabled);
  @override
  Uint8List getRawOption(RawSocketOption option) => _inner.getRawOption(option);
  @override
  void setRawOption(RawSocketOption option) => _inner.setRawOption(option);
  @override
  void destroy() => _inner.destroy();

  // --- IOSink ---------------------------------------------------------------
  @override
  Encoding get encoding => _inner.encoding;
  @override
  set encoding(Encoding value) => _inner.encoding = value;
  @override
  void add(List<int> data) => _inner.add(data);
  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      _inner.addError(error, stackTrace);
  @override
  Future<void> addStream(Stream<List<int>> stream) => _inner.addStream(stream);
  @override
  Future<void> close() => _inner.close();
  @override
  Future<void> get done => _inner.done;
  @override
  Future<void> flush() => _inner.flush();
  @override
  void write(Object? object) => _inner.write(object);
  @override
  void writeAll(Iterable<Object?> objects, [String separator = '']) =>
      _inner.writeAll(objects, separator);
  @override
  void writeln([Object? object = '']) => _inner.writeln(object);
  @override
  void writeCharCode(int charCode) => _inner.writeCharCode(charCode);
}

class _Meter {
  _Meter(this._socket, this._budget, this._onTrip)
      : _tokens = _budget.capacityBytes.toDouble();

  final Socket _socket;
  final ByteBudget _budget;
  final void Function()? _onTrip;
  final Stopwatch _clock = Stopwatch()..start();
  double _tokens;
  int _lastMs = 0;
  bool _tripped = false;

  StreamTransformer<Uint8List, Uint8List> get transformer =>
      StreamTransformer.fromHandlers(
        handleData: (chunk, sink) {
          if (_tripped) return;
          final now = _clock.elapsedMilliseconds;
          _tokens = (_tokens + (now - _lastMs) * _budget.bytesPerSecond / 1000)
              .clamp(0, _budget.capacityBytes.toDouble());
          _lastMs = now;
          _tokens -= chunk.length;
          if (_tokens < 0) {
            _tripped = true;
            _socket.destroy();
            _onTrip?.call();
            sink.close();
            return;
          }
          sink.add(chunk);
        },
        handleError: (e, st, sink) {
          if (!_tripped) sink.addError(e, st);
        },
        handleDone: (sink) {
          if (!_tripped) sink.close();
        },
      );
}
