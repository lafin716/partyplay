import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:protocol/protocol.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/l10n_errors.dart';
import '../../app/room/room_controller.dart';
import '../../app/router/routes.dart';
import '../common/player_tile.dart';
import '../common/room_actions.dart';
import '../common/screen_frame.dart';

/// Game ready (11). Everyone toggles ready; the host starts once seats are
/// confirmed, a playable game is selected and all players are ready (same
/// checks the host enforces in RoomHost.startGame).
class ReadyScreen extends ConsumerWidget {
  const ReadyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final rs = ref.watch(roomControllerProvider);
    final snap = rs.snap;
    final players = snap?.players ?? const <PlayerSummary>[];
    final me = rs.me;
    final notReady = players.where((p) => !p.ready).length;
    final seatsOk = snap?.seating.confirmed == true;
    final gameId = snap?.selectedGameId;
    final canStart = rs.isHost &&
        seatsOk &&
        gameId != null &&
        players.length >= 2 &&
        notReady == 0;

    return ScreenFrame(
      title: l10n.readyTitle,
      onBack: () => context.canPop() ? context.pop() : context.go(Routes.lobby),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: PpChip(
              label:
                  gameId == null ? l10n.lobbyGameNone : gameName(l10n, gameId),
              icon: Icons.style_rounded,
            ),
          ),
          const SizedBox(height: PpSpacing.lg),
          Text(keepAll(me?.ready == true ? l10n.readyAllSet : l10n.readyPrompt),
              textAlign: TextAlign.center,
              style: PpTypography.body.copyWith(color: c.textSecondary)),
          const SizedBox(height: PpSpacing.lg),
          Center(
            child: PpBigTapButton(
              label: me?.ready == true ? l10n.badgeReady : l10n.ready,
              semanticLabel: l10n.ready,
              color: me?.ready == true ? c.success : null,
              pulse: me?.ready != true,
              size: 160,
              onPressed: me == null
                  ? null
                  : () => runRoomCommand(
                      context, ref, (cl) => cl.setReady(!me.ready)),
            ),
          ),
          const SizedBox(height: PpSpacing.lg),
          Semantics(
            liveRegion: true,
            child: Text(
              notReady == 0 ? l10n.readyAllSet : l10n.readyWaitingFor(notReady),
              textAlign: TextAlign.center,
              style: PpTypography.title,
            ),
          ),
          const SizedBox(height: PpSpacing.md),
          for (final p in players) ...[
            PlayerTile(player: p, isMe: p.playerId == rs.myId, showReady: true),
            const SizedBox(height: PpSpacing.sm),
          ],
          const SizedBox(height: PpSpacing.md),
          if (rs.isHost) ...[
            if (!seatsOk)
              _Hint(
                  text: l10n.lobbySeatsTodo,
                  onTap: () => context.push(Routes.seats)),
            if (gameId == null)
              _Hint(
                  text: l10n.lobbyGameNone,
                  onTap: () => context.push(Routes.games)),
            PpButton(
              label: l10n.startGame,
              icon: Icons.play_arrow_rounded,
              large: true,
              fullWidth: true,
              onPressed: canStart
                  ? () => runRoomCommand(context, ref, (cl) => cl.startGame())
                  : null,
            ),
          ] else
            Text(keepAll(l10n.lobbyWaitingHost),
                textAlign: TextAlign.center,
                style: PpTypography.bodySmall.copyWith(color: c.textSecondary)),
          const SizedBox(height: PpSpacing.xl),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: PpSpacing.sm),
        child: PpCard(
          onTap: onTap,
          child: Row(children: [
            Icon(Icons.info_outline_rounded,
                color: PpTokens.of(context).colors.warning),
            const SizedBox(width: PpSpacing.sm),
            Expanded(child: Text(text, style: PpTypography.bodySmall)),
            const Icon(Icons.chevron_right_rounded),
          ]),
        ),
      );
}
