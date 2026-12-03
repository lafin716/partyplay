import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:protocol/protocol.dart';
import 'package:ui_kit/ui_kit.dart';

import '../game/game_view_model.dart';

PpConnectionStatus connectionOf(PlayerSummary p) => switch (p.connection) {
      PlayerConnection.connected => PpConnectionStatus.connected,
      PlayerConnection.reconnecting => PpConnectionStatus.reconnecting,
      _ => PpConnectionStatus.disconnected,
    };

/// One player row with avatar, nickname and status chips.
class PlayerTile extends StatelessWidget {
  const PlayerTile({
    super.key,
    required this.player,
    required this.isMe,
    this.showReady = true,
    this.trailing,
  });

  final PlayerSummary player;
  final bool isMe;
  final bool showReady;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final offline = player.connection != PlayerConnection.connected;
    return PpCard(
      highlighted: isMe,
      padding: const EdgeInsets.symmetric(
          horizontal: PpSpacing.md, vertical: PpSpacing.sm),
      child: Row(
        children: [
          PpAvatar(
            avatarId: avatarIndexOf(player.avatarId),
            semanticLabel: player.nickname,
            size: 48,
            connection: connectionOf(player),
          ),
          const SizedBox(width: PpSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(player.nickname,
                    style: PpTypography.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: PpSpacing.xs),
                Wrap(
                  spacing: PpSpacing.xs,
                  runSpacing: PpSpacing.xs,
                  children: [
                    if (player.isHost) _Tag(l10n.badgeHost, c.brandAccent),
                    if (isMe) _Tag(l10n.badgeYou, c.brandPrimary),
                    if (player.seatIndex != null)
                      _Tag(l10n.badgeSeat(player.seatIndex! + 1),
                          c.brandSecondary),
                    if (offline)
                      _Tag(l10n.badgeOffline, c.disconnected)
                    else if (showReady)
                      _Tag(player.ready ? l10n.badgeReady : l10n.badgeWaiting,
                          player.ready ? c.success : c.textMuted),
                  ],
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text,
            style: PpTypography.caption.copyWith(
                color: Color.lerp(color, Colors.black, 0.35),
                fontWeight: FontWeight.w700)),
      );
}
