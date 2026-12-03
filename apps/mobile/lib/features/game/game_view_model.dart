import 'package:protocol/protocol.dart';

/// Pure helpers that turn room snapshot data into what the game widgets need.
/// No Flutter, no networking: unit-testable on their own.

/// Nickname by playerId (empty map when there is no room snapshot).
Map<String, String> nicknamesOf(RoomSnapshot? room) => {
      for (final p in room?.players ?? const <PlayerSummary>[])
        p.playerId: p.nickname,
    };

/// Avatar index for PpAvatar. Non-numeric avatar ids fall back to 0.
int avatarIndexOf(String avatarId) => int.tryParse(avatarId) ?? 0;

/// Countdown `publicView` / `privateView` helpers (game_dummy shape).
class CountdownView {
  const CountdownView(this.publicState, this.privateView);

  final Map<String, dynamic> publicState;
  final Map<String, dynamic>? privateView;

  String? get turnId => publicState['turnId'] as String?;
  String? get currentPlayerId => publicState['currentPlayerId'] as String?;
  int get counter => (publicState['counter'] as num?)?.toInt() ?? 0;

  /// Amounts this player may take right now (empty when not my turn).
  List<int> get allowedAmounts {
    final raw = privateView?['allowedAmounts'];
    if (raw is! List) return const [];
    return [
      for (final a in raw)
        if (a is num) a.toInt()
    ];
  }
}

/// Pause overlay data: who we are waiting for and the abort deadline.
class PauseView {
  const PauseView(this.pause, this.nicknames, this.now);

  final PauseInfo pause;
  final Map<String, String> nicknames;
  final DateTime now;

  List<String> get waitingNames => [
        for (final id in pause.waitingForPlayerIds)
          if (nicknames[id] != null) nicknames[id]!,
      ];

  /// Whole seconds until the host may abort; null when there is no deadline.
  /// graceDeadline is treated as epoch milliseconds (Unverified against the
  /// host clock; see T09 report).
  int? get secondsToDeadline {
    final deadline = pause.graceDeadline;
    if (deadline == null) return null;
    final ms = deadline - now.millisecondsSinceEpoch;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }
}
