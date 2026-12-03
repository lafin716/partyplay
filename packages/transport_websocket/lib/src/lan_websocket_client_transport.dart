import 'dart:async';
import 'dart:io';

import 'package:transport_core/transport_core.dart';

import 'lan_websocket_host_transport.dart';
import 'tls_identity.dart';

/// Client side of the LAN transport: one WebSocket to one host.
///
/// * [connect] races all [ConnectTarget.hosts] in parallel; the first
///   successful upgrade wins and the rest are aborted. The whole attempt is
///   bounded by [ConnectTarget.timeout].
/// * `wss` accepts a server certificate ONLY if the SHA-256 of its DER equals
///   [ConnectTarget.certFingerprint] (compared in constant time). Any other
///   certificate is rejected with [TransportFailure.certificateMismatch].
/// * Calling [connect] while `connecting`, `connected` or `reconnecting` throws
///   [StateError]; no second socket is created.
/// * Binary frames from the host are ignored.
class LanWebSocketClientTransport implements ClientTransport {
  LanWebSocketClientTransport();

  final _stateController = StreamController<TransportConnectionState>.broadcast();
  final _incomingController = StreamController<String>.broadcast();

  TransportConnectionState _state = TransportConnectionState.idle;
  WebSocket? _socket;
  List<HttpClient> _activeClients = const [];
  String? _connectedHost;

  @override
  TransportConnectionState get state => _state;

  @override
  Stream<TransportConnectionState> get connectionState => _stateController.stream;

  @override
  Stream<String> get incomingMessages => _incomingController.stream;

  @override
  String? get connectedHost => _connectedHost;

  @override
  Future<void> connect(ConnectTarget target) async {
    switch (_state) {
      case TransportConnectionState.connecting:
      case TransportConnectionState.connected:
      case TransportConnectionState.reconnecting:
        throw StateError('connect() called while ${_state.name}');
      case TransportConnectionState.idle:
      case TransportConnectionState.disconnected:
        break;
    }
    if (target.hosts.isEmpty) {
      throw const TransportException(
          TransportFailure.unreachable, 'no candidate hosts');
    }
    if (target.secure && target.certFingerprint == null) {
      throw ArgumentError.value(
          target.certFingerprint, 'certFingerprint', 'required when secure');
    }

    _set(TransportConnectionState.connecting);
    try {
      final winner = await _firstSuccessfulSocket(target);
      _socket = winner.socket;
      _connectedHost = winner.host;
      winner.socket.pingInterval = const Duration(seconds: 5);
      winner.socket.listen(
        _onFrame,
        onDone: _onSocketClosed,
        onError: (Object _) => _onSocketClosed(),
        cancelOnError: true,
      );
      _set(TransportConnectionState.connected);
    } on Object {
      _set(TransportConnectionState.disconnected);
      rethrow;
    }
  }

  @override
  Future<void> disconnect() async {
    final socket = _socket;
    _socket = null;
    _closeClients();
    if (socket != null) {
      await socket.close(1000, 'normal').catchError((Object _) {});
    }
    _set(TransportConnectionState.disconnected);
  }

  @override
  void send(String text) {
    final socket = _socket;
    if (_state != TransportConnectionState.connected ||
        socket == null ||
        socket.readyState != WebSocket.open) {
      throw const TransportException(TransportFailure.notConnected);
    }
    socket.add(text);
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _stateController.close();
    await _incomingController.close();
  }

  void _onFrame(Object? data) {
    if (data is String && !_incomingController.isClosed) {
      _incomingController.add(data);
    }
  }

  void _onSocketClosed() {
    if (_socket == null) return;
    _socket = null;
    _closeClients();
    _set(TransportConnectionState.disconnected);
  }

  void _set(TransportConnectionState next) {
    if (_state == next) return;
    _state = next;
    if (!_stateController.isClosed) _stateController.add(next);
  }

  void _closeClients() {
    for (final client in _activeClients) {
      client.close(force: true);
    }
    _activeClients = const [];
  }

  /// Races every host; resolves with the first upgraded socket. Failure is
  /// summarised by [_summarise] once every attempt has failed or the overall
  /// timeout expires.
  Future<_Winner> _firstSuccessfulSocket(ConnectTarget target) {
    final result = Completer<_Winner>();
    final clients = <HttpClient>[];
    final failures = <_AttemptFailure>[];
    var outstanding = target.hosts.length;

    for (final host in target.hosts) {
      final client = HttpClient()..connectionTimeout = target.timeout;
      clients.add(client);
      final cert = _CertificateCheck();
      _openSocket(client, host, target, cert).then<void>((socket) {
        if (result.isCompleted) {
          socket.close(1001, 'lost race').catchError((Object _) {});
        } else {
          result.complete(_Winner(host, socket));
        }
      }, onError: (Object error) {
        failures.add(_AttemptFailure(host, _classify(error, cert)));
      }).whenComplete(() {
        outstanding--;
        if (outstanding == 0 && !result.isCompleted) {
          result.completeError(_summarise(failures));
        }
      });
    }
    _activeClients = clients;

    return result.future
        .timeout(
          target.timeout,
          onTimeout: () => throw TransportException(
            TransportFailure.timeout,
            'no host answered within ${target.timeout.inMilliseconds} ms',
          ),
        )
        .whenComplete(() {
      // Aborts attempts still in flight. The winning socket is detached from
      // its HttpClient, so it survives this close.
      for (final client in clients) {
        client.close(force: true);
      }
    });
  }

  Future<WebSocket> _openSocket(
    HttpClient client,
    String host,
    ConnectTarget target,
    _CertificateCheck cert,
  ) {
    final scheme = target.secure ? 'wss' : 'ws';
    final url = '$scheme://$host:${target.port}${LanWebSocketHostTransport.wsPath}';
    if (target.secure) {
      final expected = target.certFingerprint!.trim().toLowerCase();
      client.badCertificateCallback = (certificate, _, __) {
        final actual = TlsIdentity.fingerprintOfDer(certificate.der);
        final ok = fingerprintsMatch(expected, actual);
        if (!ok) cert.mismatched = true;
        return ok;
      };
    }
    return WebSocket.connect(url, customClient: client);
  }

  TransportException _classify(Object error, _CertificateCheck cert) {
    if (cert.mismatched) {
      return const TransportException(TransportFailure.certificateMismatch,
          'server certificate does not match the invite fingerprint');
    }
    if (error is TransportException) return error;
    if (error is TimeoutException) {
      return TransportException(TransportFailure.timeout, error.toString());
    }
    if (error is SocketException) {
      final code = error.osError?.errorCode;
      // ECONNREFUSED: 61 on Darwin, 111 on Linux.
      if (code == 61 || code == 111) {
        return TransportException(TransportFailure.refused, error.message);
      }
      return TransportException(TransportFailure.unreachable, error.message);
    }
    if (error is WebSocketException || error is HttpException || error is HandshakeException) {
      // The host answered but did not upgrade: wrong path, server full (503),
      // or a TLS error that was not a fingerprint mismatch.
      return TransportException(TransportFailure.refused, error.toString());
    }
    return TransportException(TransportFailure.unreachable, error.toString());
  }

  /// Certificate failures outrank network failures; among network failures,
  /// "something answered and said no" outranks "nothing answered".
  TransportException _summarise(List<_AttemptFailure> failures) {
    final detail = failures.map((f) => '${f.host}: ${f.error.failure.name} (${f.error.detail})').join('; ');
    TransportFailure pick(TransportFailure f) =>
        failures.any((x) => x.error.failure == f) ? f : TransportFailure.unreachable;
    final failure = failures.any((x) => x.error.failure == TransportFailure.certificateMismatch)
        ? TransportFailure.certificateMismatch
        : failures.any((x) => x.error.failure == TransportFailure.refused)
            ? TransportFailure.refused
            : failures.any((x) => x.error.failure == TransportFailure.timeout)
                ? TransportFailure.timeout
                : pick(TransportFailure.unreachable);
    return TransportException(failure, detail);
  }
}

/// Constant-time comparison of two lowercase hex fingerprints.
bool fingerprintsMatch(String expected, String actual) {
  if (expected.length != actual.length) return false;
  var diff = 0;
  for (var i = 0; i < expected.length; i++) {
    diff |= expected.codeUnitAt(i) ^ actual.codeUnitAt(i);
  }
  return diff == 0;
}

class _Winner {
  _Winner(this.host, this.socket);
  final String host;
  final WebSocket socket;
}

class _AttemptFailure {
  _AttemptFailure(this.host, this.error);
  final String host;
  final TransportException error;
}

class _CertificateCheck {
  bool mismatched = false;
}
