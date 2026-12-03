import 'dart:convert';

/// Summary of a set of durations in milliseconds.
class LatencyStats {
  const LatencyStats({
    required this.count,
    required this.p50,
    required this.p95,
    required this.max,
  });

  final int count;
  final double p50;
  final double p95;
  final double max;

  /// Nearest-rank percentiles. Empty input yields zeros.
  factory LatencyStats.of(List<double> samplesMs) {
    if (samplesMs.isEmpty) {
      return const LatencyStats(count: 0, p50: 0, p95: 0, max: 0);
    }
    final sorted = [...samplesMs]..sort();
    double rank(double p) {
      final idx = (p * sorted.length).ceil() - 1;
      return sorted[idx.clamp(0, sorted.length - 1)];
    }

    return LatencyStats(
      count: sorted.length,
      p50: rank(0.50),
      p95: rank(0.95),
      max: sorted.last,
    );
  }

  Map<String, Object> toJson() => {
        'count': count,
        'p50': _round(p50),
        'p95': _round(p95),
        'max': _round(max),
      };
}

double _round(double v) => (v * 100).roundToDouble() / 100;

/// Collects per-command and join latencies during a run.
class LatencyRecorder {
  final Map<String, List<double>> _commands = {};
  final List<double> _joins = [];

  /// Records a command from send to its COMMAND_ACK (accepted or duplicate).
  void command(String type, Duration elapsed) {
    _commands.putIfAbsent(type, () => []).add(_ms(elapsed));
  }

  void join(Duration elapsed) => _joins.add(_ms(elapsed));

  LatencyStats get allCommands =>
      LatencyStats.of([for (final list in _commands.values) ...list]);

  LatencyStats get joins => LatencyStats.of(_joins);

  Map<String, Object> byTypeJson() => {
        for (final e in _commands.entries)
          e.key: LatencyStats.of(e.value).toJson(),
      };

  static double _ms(Duration d) => d.inMicroseconds / 1000.0;
}

/// JSON with map keys sorted recursively, so two snapshots that hold the same
/// data compare equal regardless of construction order.
String canonicalJson(Object? value) => jsonEncode(_canon(value));

Object? _canon(Object? v) {
  if (v is Map) {
    final keys = v.keys.map((k) => k.toString()).toList()..sort();
    return {for (final k in keys) k: _canon(v[k])};
  }
  if (v is List) return v.map(_canon).toList();
  return v;
}
