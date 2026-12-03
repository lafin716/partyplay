import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:protocol/protocol.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/room/room_controller.dart';
import '../../app/router/routes.dart';
import '../common/player_tile.dart';
import '../common/room_actions.dart';
import '../common/screen_frame.dart';

/// Seat registration (8). Players tap a big button one by one, starting from
/// the host and going to the left; the host assigns seatIndex in arrival
/// order (see docs/architecture/GAME_PLATFORM.md, Seat Manager).
class SeatsScreen extends ConsumerWidget {
  const SeatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final rs = ref.watch(roomControllerProvider);
    final snap = rs.snap;
    final seating = snap?.seating;
    final players = snap?.players ?? const <PlayerSummary>[];
    final active = snap?.phase == RoomPhase.seating && seating?.active == true;

    return ScreenFrame(
      title: l10n.seatsTitle,
      onBack: active ? null : () => _back(context),
      child: active
          ? _Registering(rs: rs, order: seating!.order, players: players)
          : _Overview(
              rs: rs,
              confirmed: seating?.confirmed == true,
              order: seating?.order ?? const [],
            ),
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.lobby);
    }
  }
}

/// Neighbours in the circular seat order. Seats are claimed going to the
/// left, so the next seat index is the player on my left.
({String? left, String? right}) seatNeighbours(
    List<String> order, String? myId) {
  final i = myId == null ? -1 : order.indexOf(myId);
  if (i < 0 || order.length < 2) return (left: null, right: null);
  final n = order.length;
  return (left: order[(i + 1) % n], right: order[(i - 1 + n) % n]);
}

class _Registering extends ConsumerWidget {
  const _Registering(
      {required this.rs, required this.order, required this.players});

  final RoomViewState rs;
  final List<String> order;
  final List<PlayerSummary> players;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final myIndex = rs.myId == null ? -1 : order.indexOf(rs.myId!);
    final allSeated = players.isNotEmpty && order.length == players.length;
    final nb = seatNeighbours(order, rs.myId);
    String name(String? id) => rs.playerById(id ?? '')?.nickname ?? '?';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(keepAll(l10n.seatsGuide),
            textAlign: TextAlign.center,
            style: PpTypography.body.copyWith(color: c.textSecondary)),
        const SizedBox(height: PpSpacing.md),
        Center(
          child: PpChip(
            label: l10n.seatsProgress(order.length, players.length),
            icon: Icons.event_seat_rounded,
          ),
        ),
        const SizedBox(height: PpSpacing.xl),
        Center(
          child: myIndex < 0
              ? PpBigTapButton(
                  label: l10n.seatsTap,
                  semanticLabel: l10n.seatsTap,
                  pulse: true,
                  size: 180,
                  onPressed: () =>
                      runRoomCommand(context, ref, (cl) => cl.claimSeat()),
                )
              : _MySeat(
                  seat: myIndex + 1,
                  left: nb.left == null ? null : name(nb.left),
                  right: nb.right == null ? null : name(nb.right),
                ),
        ),
        const SizedBox(height: PpSpacing.xl),
        _OrderList(
          rs: rs,
          order: order,
          editable: rs.isHost,
        ),
        const SizedBox(height: PpSpacing.lg),
        if (rs.isHost) ...[
          Row(children: [
            Expanded(
              child: PpButton(
                label: l10n.seatsUndo,
                icon: Icons.undo_rounded,
                variant: PpButtonVariant.secondary,
                onPressed: order.isEmpty
                    ? null
                    : () => runRoomCommand(context, ref, (cl) => cl.undoSeat()),
              ),
            ),
            const SizedBox(width: PpSpacing.sm),
            Expanded(
              child: PpButton(
                label: l10n.seatsReset,
                icon: Icons.restart_alt_rounded,
                variant: PpButtonVariant.secondary,
                onPressed: order.isEmpty
                    ? null
                    : () =>
                        runRoomCommand(context, ref, (cl) => cl.resetSeats()),
              ),
            ),
          ]),
          const SizedBox(height: PpSpacing.sm),
          PpButton(
            label: l10n.seatsConfirm,
            icon: Icons.check_circle_rounded,
            large: true,
            fullWidth: true,
            onPressed: allSeated
                ? () async {
                    final ok = await runRoomCommand(
                        context, ref, (cl) => cl.confirmSeats());
                    if (ok && context.mounted) SeatsScreen._back(context);
                  }
                : null,
          ),
        ] else if (myIndex >= 0)
          Text(keepAll(l10n.seatsWaitingConfirm),
              textAlign: TextAlign.center,
              style: PpTypography.bodySmall.copyWith(color: c.textSecondary)),
        const SizedBox(height: PpSpacing.xl),
      ],
    );
  }
}

class _MySeat extends StatelessWidget {
  const _MySeat({required this.seat, this.left, this.right});
  final int seat;
  final String? left;
  final String? right;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    return Semantics(
      liveRegion: true,
      child: Column(children: [
        Container(
          width: 140,
          height: 140,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.brandPrimary,
            boxShadow: [
              BoxShadow(
                  color: c.brandPrimary.withValues(alpha: 0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 8)),
            ],
          ),
          child: Text('$seat',
              style: PpTypography.display.copyWith(color: c.onBrandPrimary)),
        ),
        const SizedBox(height: PpSpacing.md),
        Text(keepAll(l10n.seatsMine(seat)), style: PpTypography.headline),
        if (left != null || right != null) ...[
          const SizedBox(height: PpSpacing.sm),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: PpSpacing.sm,
            runSpacing: PpSpacing.xs,
            children: [
              if (left != null)
                PpChip(label: l10n.seatsLeft(left!), icon: Icons.west_rounded),
              if (right != null)
                PpChip(
                    label: l10n.seatsRight(right!), icon: Icons.east_rounded),
            ],
          ),
        ],
      ]),
    );
  }
}

class _OrderList extends ConsumerWidget {
  const _OrderList(
      {required this.rs, required this.order, required this.editable});

  final RoomViewState rs;
  final List<String> order;
  final bool editable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void move(int from, int to) {
      final next = [...order];
      final id = next.removeAt(from);
      next.insert(to, id);
      runRoomCommand(context, ref, (cl) => cl.reorderSeats(next));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < order.length; i++)
          if (rs.playerById(order[i]) case final p?) ...[
            PlayerTile(
              player: p,
              isMe: p.playerId == rs.myId,
              trailing: editable && order.length > 1
                  ? Row(mainAxisSize: MainAxisSize.min, children: [
                      PpIconButton(
                        icon: Icons.arrow_upward_rounded,
                        semanticLabel: '${p.nickname} ${l10n.seatsMoveUp}',
                        onPressed: i == 0 ? null : () => move(i, i - 1),
                      ),
                      PpIconButton(
                        icon: Icons.arrow_downward_rounded,
                        semanticLabel: '${p.nickname} ${l10n.seatsMoveDown}',
                        onPressed:
                            i == order.length - 1 ? null : () => move(i, i + 1),
                      ),
                    ])
                  : null,
            ),
            const SizedBox(height: PpSpacing.sm),
          ],
      ],
    );
  }
}

class _Overview extends ConsumerWidget {
  const _Overview(
      {required this.rs, required this.confirmed, required this.order});

  final RoomViewState rs;
  final bool confirmed;
  final List<String> order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final inLobby = rs.snap?.phase == RoomPhase.lobby;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PpCard(
          highlighted: confirmed,
          child: Row(children: [
            Icon(
                confirmed
                    ? Icons.check_circle_rounded
                    : Icons.event_seat_rounded,
                color: confirmed ? c.success : c.brandPrimary),
            const SizedBox(width: PpSpacing.md),
            Expanded(
              child: Text(
                keepAll(confirmed
                    ? l10n.seatsConfirmed
                    : (rs.isHost ? l10n.seatsGuide : l10n.seatsWaitingStart)),
                style: PpTypography.body,
              ),
            ),
          ]),
        ),
        const SizedBox(height: PpSpacing.lg),
        if (confirmed) _OrderList(rs: rs, order: order, editable: false),
        const SizedBox(height: PpSpacing.lg),
        if (rs.isHost && inLobby)
          PpButton(
            label: confirmed ? l10n.seatsEdit : l10n.seatsStart,
            icon:
                confirmed ? Icons.swap_vert_rounded : Icons.play_arrow_rounded,
            large: true,
            fullWidth: true,
            variant:
                confirmed ? PpButtonVariant.secondary : PpButtonVariant.primary,
            onPressed: () =>
                runRoomCommand(context, ref, (cl) => cl.startSeatAssignment()),
          ),
        const SizedBox(height: PpSpacing.xl),
      ],
    );
  }
}
