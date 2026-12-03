import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

/// Parses a RIFF/WAVE header and returns format fields plus duration in ms.
({int channels, int sampleRate, int bits, double durationMs}) _parseWav(
    Uint8List bytes) {
  final ByteData d = ByteData.sublistView(bytes);
  expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
  expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');

  int? channels, sampleRate, bits, dataSize;
  int offset = 12;
  while (offset + 8 <= bytes.length) {
    final String id = String.fromCharCodes(bytes.sublist(offset, offset + 4));
    final int size = d.getUint32(offset + 4, Endian.little);
    if (id == 'fmt ') {
      expect(d.getUint16(offset + 8, Endian.little), 1,
          reason: 'PCM format tag');
      channels = d.getUint16(offset + 10, Endian.little);
      sampleRate = d.getUint32(offset + 12, Endian.little);
      bits = d.getUint16(offset + 22, Endian.little);
    } else if (id == 'data') {
      dataSize = size;
    }
    offset += 8 + size + (size.isOdd ? 1 : 0);
  }
  expect(channels, isNotNull, reason: 'fmt chunk missing');
  expect(dataSize, isNotNull, reason: 'data chunk missing');
  final int bytesPerSample = bits! ~/ 8;
  final double durationMs =
      dataSize! / (channels! * bytesPerSample * sampleRate!) * 1000;
  return (
    channels: channels,
    sampleRate: sampleRate,
    bits: bits,
    durationMs: durationMs
  );
}

void main() {
  // flutter test runs with the package root as working directory.
  final Directory sfxDir = Directory('assets/sfx');

  test('every Sfx has a unique file name that exists on disk', () {
    final Set<String> names = <String>{};
    for (final Sfx sfx in Sfx.values) {
      final String name = AudioFeedbackService.fileNameOf(sfx);
      expect(names.add(name), isTrue, reason: 'duplicate file name $name');
      expect(File('assets/sfx/$name.wav').existsSync(), isTrue,
          reason: '$name.wav missing');
      expect(AudioFeedbackService.assetKeyOf(sfx),
          'packages/ui_kit/assets/sfx/$name.wav');
    }
    expect(sfxDir.existsSync(), isTrue);
  });

  test('every bundled WAV is 44.1 kHz mono 16-bit and shorter than 600 ms', () {
    final List<FileSystemEntity> files = sfxDir
        .listSync()
        .where((FileSystemEntity e) => e.path.endsWith('.wav'))
        .toList();
    expect(files, isNotEmpty);
    for (final FileSystemEntity f in files) {
      final Uint8List bytes = File(f.path).readAsBytesSync();
      final header = _parseWav(bytes);
      expect(header.sampleRate, 44100, reason: f.path);
      expect(header.channels, 1, reason: f.path);
      expect(header.bits, 16, reason: f.path);
      expect(header.durationMs, lessThan(600), reason: f.path);
      expect(header.durationMs, greaterThan(20), reason: f.path);
    }
  });
}
