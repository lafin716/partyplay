import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:protocol/protocol.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/l10n_errors.dart';
import '../../app/room/room_controller.dart';
import '../../app/router/routes.dart';
import '../common/player_tile.dart';
import '../common/room_actions.dart';
import '../common/screen_frame.dart';

/// Game lobby (6) + participant list (7). The host sees the invite QR and
/// the three setup steps (seats → game → ready); guests see the same steps
/// read-only plus a waiting hint.
class LobbyScreen extends ConsumerWidget {
  const LobbyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final rs = ref.watch(roomControllerProvider);
    final snap = rs.snap;
    final players = snap?.players ?? const <PlayerSummary>[];
    final isHost = rs.isHost;
    final max = snap?.maxPlayers ?? 8;
    final seating = snap?.seating;
    final gameId = snap?.selectedGameId;
    final readyCount = players.where((p) => p.ready).length;

    return ScreenFrame(
      title: l10n.lobbyTitle,
      trailing: PpIconButton(
        icon: Icons.logout_rounded,
        semanticLabel: isHost ? l10n.lobbyCloseRoom : l10n.leaveRoom,
        onPressed: () => confirmLeaveRoom(context, ref),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isHost && rs.invite != null) ...[
            _InviteCard(invite: rs.invite!),
            const SizedBox(height: PpSpacing.xl),
          ],
          PpSectionHeader(
            title: l10n.lobbyPlayers,
            trailing: PpChip(
              label: l10n.lobbyPlayerCount(players.length, max),
              icon: Icons.group_rounded,
            ),
          ),
          const SizedBox(height: PpSpacing.sm),
          for (final p in players) ...[
            PlayerTile(
              player: p,
              isMe: p.playerId == rs.myId,
              trailing: isHost && !p.isHost
                  ? PpIconButton(
                      icon: Icons.person_remove_rounded,
                      semanticLabel: l10n.lobbyKick,
                      onPressed: () => _kick(context, ref, p),
                    )
                  : null,
            ),
            const SizedBox(height: PpSpacing.sm),
          ],
          if (players.length < 2)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: PpSpacing.sm),
              child: Text(keepAll(l10n.lobbyNeedTwo),
                  textAlign: TextAlign.center,
                  style: PpTypography.bodySmall.copyWith(
                      color: PpTokens.of(context).colors.textSecondary)),
            ),
          const SizedBox(height: PpSpacing.lg),
          _StepCard(
            index: 1,
            title: l10n.lobbyStepSeats,
            status: seating?.confirmed == true
                ? l10n.lobbySeatsDone
                : l10n.lobbySeatsTodo,
            done: seating?.confirmed == true,
            icon: Icons.event_seat_rounded,
            onTap: () => context.push(Routes.seats),
          ),
          const SizedBox(height: PpSpacing.sm),
          _StepCard(
            index: 2,
            title: l10n.lobbyStepGame,
            status:
                gameId == null ? l10n.lobbyGameNone : gameName(l10n, gameId),
            done: gameId != null,
            icon: Icons.style_rounded,
            onTap: () => context.push(Routes.games),
          ),
          const SizedBox(height: PpSpacing.sm),
          _StepCard(
            index: 3,
            title: l10n.lobbyStepReady,
            status: l10n.seatsProgress(readyCount, players.length),
            done: players.isNotEmpty && readyCount == players.length,
            icon: Icons.flag_rounded,
            onTap: () => context.push(Routes.ready),
          ),
          if (!isHost) ...[
            const SizedBox(height: PpSpacing.lg),
            PpCard(
              child: Row(children: [
                const Icon(Icons.hourglass_top_rounded),
                const SizedBox(width: PpSpacing.md),
                Expanded(
                    child: Text(keepAll(l10n.lobbyWaitingHost),
                        style: PpTypography.body)),
              ]),
            ),
          ],
          const SizedBox(height: PpSpacing.xl),
        ],
      ),
    );
  }

  Future<void> _kick(
      BuildContext context, WidgetRef ref, PlayerSummary p) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showPpConfirmDialog(
      context: context,
      title: l10n.lobbyKick,
      message: l10n.lobbyKickConfirm(p.nickname),
      confirmLabel: l10n.lobbyKick,
      cancelLabel: l10n.commonCancel,
      danger: true,
    );
    if (ok && context.mounted) {
      await runRoomCommand(context, ref, (c) => c.kick(p.playerId));
    }
  }
}

class _InviteCard extends ConsumerStatefulWidget {
  const _InviteCard({required this.invite});
  final RoomInvite invite;

  @override
  ConsumerState<_InviteCard> createState() => _InviteCardState();
}

class _InviteCardState extends ConsumerState<_InviteCard> {
  bool _showCode = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final data = widget.invite.toString();
    return PpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Icon(Icons.qr_code_2_rounded, color: c.brandPrimary),
            const SizedBox(width: PpSpacing.sm),
            Expanded(
                child: Text(keepAll(l10n.lobbyInviteTitle),
                    style: PpTypography.title)),
          ]),
          const SizedBox(height: PpSpacing.md),
          Center(
            child: LayoutBuilder(builder: (context, box) {
              final size = (box.maxWidth * 0.72).clamp(160.0, 260.0);
              return Container(
                padding: const EdgeInsets.all(PpSpacing.md),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: QrImageView(
                  data: data,
                  size: size,
                  backgroundColor: Colors.white,
                  semanticsLabel: l10n.lobbyInviteTitle,
                ),
              );
            }),
          ),
          const SizedBox(height: PpSpacing.md),
          Text(keepAll(l10n.lobbyInviteHint),
              textAlign: TextAlign.center,
              style: PpTypography.bodySmall.copyWith(color: c.textSecondary)),
          if (_showCode) ...[
            const SizedBox(height: PpSpacing.sm),
            GestureDetector(
              onLongPress: () => Clipboard.setData(ClipboardData(text: data)),
              child: SelectableText(data,
                  textAlign: TextAlign.center,
                  style: PpTypography.caption.copyWith(color: c.textMuted)),
            ),
          ],
          const SizedBox(height: PpSpacing.sm),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: PpSpacing.sm,
            runSpacing: PpSpacing.xs,
            children: [
              PpButton(
                label: l10n.lobbyInviteShowCode,
                icon: _showCode
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                variant: PpButtonVariant.ghost,
                onPressed: () => setState(() => _showCode = !_showCode),
              ),
              PpButton(
                label: l10n.lobbyInviteRotate,
                icon: Icons.refresh_rounded,
                variant: PpButtonVariant.ghost,
                onPressed: () =>
                    ref.read(roomControllerProvider.notifier).rotateInvite(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.index,
    required this.title,
    required this.status,
    required this.done,
    required this.icon,
    required this.onTap,
  });

  final int index;
  final String title;
  final String status;
  final bool done;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    return PpCard(
      onTap: onTap,
      semanticLabel: '$index. $title: $status',
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? c.success : c.surfaceAlt,
            ),
            child: done
                ? const Icon(Icons.check_rounded, color: Colors.white)
                : Icon(icon, color: c.brandPrimary),
          ),
          const SizedBox(width: PpSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$index. $title', style: PpTypography.title),
                Text(status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PpTypography.bodySmall
                        .copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: c.textMuted),
        ],
      ),
    );
  }
}
