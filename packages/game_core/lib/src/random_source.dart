import 'dart:math';

/// Randomness injected into game engines.
///
/// * Production: [SecureRandomSource] (OS CSPRNG via Random.secure()).
/// * Tests/simulation: [SeededRandomSource] for reproducible runs.
abstract class RandomSource {
  /// Uniform integer in [0, max).
  int nextInt(int max);

  /// Opaque random token with [bytes] bytes of entropy, hex encoded.
  String nextToken([int bytes = 12]) {
    final b = StringBuffer();
    for (var i = 0; i < bytes; i++) {
      b.write(nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return b.toString();
  }

  /// Fisher–Yates shuffle in place.
  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final t = list[i];
      list[i] = list[j];
      list[j] = t;
    }
  }
}

class SecureRandomSource extends RandomSource {
  SecureRandomSource() : _r = Random.secure();
  final Random _r;
  @override
  int nextInt(int max) => _r.nextInt(max);
}

/// Deterministic PRNG for tests. NEVER use for real games.
class SeededRandomSource extends RandomSource {
  SeededRandomSource(this.seed) : _r = Random(seed);
  final int seed;
  final Random _r;
  @override
  int nextInt(int max) => _r.nextInt(max);
}
