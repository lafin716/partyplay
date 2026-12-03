import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/l10n_errors.dart';
import '../../app/room/room_controller.dart';
import '../common/screen_frame.dart';
import '../game/game_view_model.dart';

/// Result of the last finished game. Both host actions call returnToLobby;
/// the router moves to the lobby when the room phase changes.
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final rs = ref.watch(roomControllerProvider);
    final room = rs.client.room;
    final result = room?.lastResult;
    final gameId = room?.lastResultGameId;
    final ranking = _strings(result?['ranking']);
    final losers = _strings(result?['losers']);
    final nicknames = nicknamesOf(room);
    String nameOf(String id) => nicknames[id] ?? '';

    String? avatarOf(String id) => room?.players
        .where((p) => p.playerId == id)
        .map((p) => p.avatarId)
        .firstOrNull;
    final winner = ranking.isNotEmpty ? ranking.first : null;
    final loser = losers.isNotEmpty ? losers.first : null;

    final Widget bottom = rs.isHost
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PpButton(
                label: l10n.resultPlayAgain,
                icon: Icons.replay_rounded,
                large: true,
                onPressed: () => _returnToLobby(context, ref),
              ),
              const SizedBox(height: PpSpacing.sm),
              PpButton(
                label: l10n.resultChangeGame,
                icon: Icons.grid_view_rounded,
                variant: PpButtonVariant.secondary,
                onPressed: () => _returnToLobby(context, ref),
              ),
            ],
          )
        : PpCard(
            padding: const EdgeInsets.all(PpSpacing.md),
            child: Row(children: [
              const PpLoading(size: 24),
              const SizedBox(width: PpSpacing.md),
              Expanded(
                child: Text(keepAll(l10n.resultWaitingHost),
                    style: PpTypography.body),
              ),
            ]),
          );

    return ScreenFrame(
      title: l10n.resultTitle,
      bottom: bottom,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (gameId != null)
            Center(
              child: PpChip(
                  label: gameName(l10n, gameId), icon: Icons.style_rounded),
            ),
          const SizedBox(height: PpSpacing.md),
          if (result == null)
            PpEmptyState(
              icon: Icons.flag_rounded,
              title: l10n.resultAborted,
            )
          else ...[
            if (winner != null)
              _WinnerHero(
                avatarId: avatarIndexOf(avatarOf(winner) ?? '0'),
                title: l10n.resultWinner(nameOf(winner)),
                subtitle:
                    loser == null ? null : l10n.resultLoser(nameOf(loser)),
              ),
            const SizedBox(height: PpSpacing.lg),
            for (final (i, id) in ranking.indexed) ...[
              _RankRow(
                rank: i + 1,
                rankLabel: l10n.resultRank(i + 1),
                name: nameOf(id),
                avatarId: avatarIndexOf(avatarOf(id) ?? '0'),
                isLoser: losers.contains(id),
                isMe: id == rs.client.playerId,
              ),
              const SizedBox(height: PpSpacing.sm),
            ],
          ],
        ],
      ),
    );
  }

  static Future<void> _returnToLobby(
      BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final client = ref.read(roomControllerProvider.notifier).client;
    if (client == null) return;
    final res = await client.returnToLobby();
    if (res.status == CommandStatus.rejected && context.mounted) {
      showPpToast(context,
          message: errorText(l10n, res.errorCode ?? ErrorCode.internal),
          tone: PpToastTone.danger);
    }
  }

  static List<String> _strings(Object? raw) => raw is List
      ? [
          for (final e in raw)
            if (e is String) e
        ]
      : const [];
}

/// Big, bouncy winner card at the top of the result screen.
class _WinnerHero extends StatelessWidget {
  const _WinnerHero({
    required this.avatarId,
    required this.title,
    this.subtitle,
  });

  final int avatarId;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    // Short phones: shrink the hero so the ranking stays visible above the
    // pinned bottom buttons.
    final compact = MediaQuery.sizeOf(context).height < 700;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: PpMotion.slow,
      curve: Curves.elasticOut,
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
      child: PpCard(
        highlighted: true,
        color: c.surfaceAlt,
        padding: EdgeInsets.all(compact ? PpSpacing.md : PpSpacing.lg),
        child: Column(children: [
          if (!compact) ...[
            Icon(Icons.emoji_events_rounded, size: 44, color: c.brandAccent),
            const SizedBox(height: PpSpacing.xs),
          ],
          PpAvatar(
              avatarId: avatarId,
              semanticLabel: title,
              size: compact ? 64 : 96),
          SizedBox(height: compact ? PpSpacing.sm : PpSpacing.md),
          Text(keepAll(title),
              textAlign: TextAlign.center,
              style: compact ? PpTypography.title : PpTypography.headline),
          if (subtitle != null) ...[
            const SizedBox(height: PpSpacing.xs),
            Text(keepAll(subtitle!),
                textAlign: TextAlign.center,
                style: PpTypography.body.copyWith(color: c.danger)),
          ],
        ]),
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.rankLabel,
    required this.name,
    required this.avatarId,
    required this.isLoser,
    required this.isMe,
  });

  final int rank;
  final String rankLabel;
  final String name;
  final int avatarId;
  final bool isLoser;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    final Color medal = switch (rank) {
      1 => c.brandAccent,
      2 => c.brandSecondary,
      3 => c.brandPrimary,
      _ => c.surfaceMuted,
    };
    return PpCard(
      highlighted: isMe,
      padding: const EdgeInsets.symmetric(
          horizontal: PpSpacing.md, vertical: PpSpacing.sm),
      child: Row(children: [
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: medal, shape: BoxShape.circle),
          child: Text(rankLabel,
              style: PpTypography.label.copyWith(color: c.onColor(medal))),
        ),
        const SizedBox(width: PpSpacing.md),
        PpAvatar(avatarId: avatarId, semanticLabel: name, size: 48),
        const SizedBox(width: PpSpacing.md),
        Expanded(
          child: Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PpTypography.title),
        ),
        if (isLoser)
          Icon(Icons.sentiment_very_dissatisfied_rounded,
              color: c.danger, size: 32),
      ]),
    );
  }
}
