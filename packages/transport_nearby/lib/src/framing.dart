import 'dart:convert';
import 'dart:typed_data';

import 'nearby_platform.dart';

/// Splits UTF-8 text frames into Nearby BYTES payloads and reassembles them.
///
/// Chunk layout (big endian): `[type:1][msgId:4][index:2][count:2][data…]`.
/// Chunks of one message arrive in order on one Nearby connection; a new
/// message id while another is incomplete is a protocol error.
const int kChunkHeaderBytes = 9;
const int kChunkTypeText = 1;
const int kChunkDataBytes = kNearbyMaxPayloadBytes - kChunkHeaderBytes;

class FrameEncoder {
  int _nextId = 0;

  List<Uint8List> encode(String text) {
    final data = utf8.encode(text);
    final count = data.isEmpty
        ? 1
        : (data.length + kChunkDataBytes - 1) ~/ kChunkDataBytes;
    if (count > 0xFFFF) throw ArgumentError('frame too large');
    final id = _nextId;
    _nextId = (_nextId + 1) & 0xFFFFFFFF;
    final out = <Uint8List>[];
    for (var i = 0; i < count; i++) {
      final start = i * kChunkDataBytes;
      final end = (start + kChunkDataBytes).clamp(0, data.length);
      final chunk = Uint8List(kChunkHeaderBytes + end - start);
      ByteData.sublistView(chunk)
        ..setUint8(0, kChunkTypeText)
        ..setUint32(1, id)
        ..setUint16(5, i)
        ..setUint16(7, count);
      chunk.setRange(kChunkHeaderBytes, chunk.length, data, start);
      out.add(chunk);
    }
    return out;
  }
}

enum FrameErrorKind { tooLarge, malformed }

class FrameError implements Exception {
  const FrameError(this.kind, this.detail);
  final FrameErrorKind kind;
  final String detail;
  @override
  String toString() => 'FrameError(${kind.name}: $detail)';
}

/// Reassembles chunks from ONE endpoint. Throws [FrameError].
class FrameAssembler {
  FrameAssembler({required this.maxFrameBytes});

  final int maxFrameBytes;
  int? _id;
  int _count = 0;
  int _next = 0;
  final BytesBuilder _buf = BytesBuilder(copy: false);

  /// Returns the completed text frame, or null while more chunks are due.
  String? add(Uint8List chunk) {
    if (chunk.length < kChunkHeaderBytes) {
      throw const FrameError(FrameErrorKind.malformed, 'short chunk');
    }
    final h = ByteData.sublistView(chunk);
    if (h.getUint8(0) != kChunkTypeText) {
      throw const FrameError(FrameErrorKind.malformed, 'unknown chunk type');
    }
    final id = h.getUint32(1);
    final index = h.getUint16(5);
    final count = h.getUint16(7);
    if (count == 0 || index >= count) {
      throw const FrameError(FrameErrorKind.malformed, 'bad index/count');
    }
    if (_id == null) {
      if (index != 0) {
        throw const FrameError(FrameErrorKind.malformed, 'missing first chunk');
      }
      // Cheap early reject: even minimal chunks cannot fit.
      if ((count - 1) * kChunkDataBytes >= maxFrameBytes && count > 1) {
        throw const FrameError(FrameErrorKind.tooLarge, 'chunk count');
      }
      _id = id;
      _count = count;
      _next = 0;
    } else if (id != _id || count != _count || index != _next) {
      throw const FrameError(FrameErrorKind.malformed, 'out of order chunk');
    }
    _buf.add(Uint8List.sublistView(chunk, kChunkHeaderBytes));
    if (_buf.length > maxFrameBytes) {
      _reset();
      throw const FrameError(FrameErrorKind.tooLarge, 'frame bytes');
    }
    _next++;
    if (_next < _count) return null;
    final bytes = _buf.takeBytes();
    _reset();
    try {
      return utf8.decode(bytes);
    } on FormatException {
      throw const FrameError(FrameErrorKind.malformed, 'invalid utf-8');
    }
  }

  void _reset() {
    _id = null;
    _count = 0;
    _next = 0;
    _buf.clear();
  }
}
