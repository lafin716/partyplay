import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_core/game_core.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/l10n_errors.dart';
import '../../app/providers.dart';
import '../../app/room/room_controller.dart';
import '../../app/router/routes.dart';
import '../common/room_actions.dart';
import '../common/screen_frame.dart';

/// Game selection (9) and "play again / change game" (15): every registered
/// game module is listed; only the host can pick one, in the lobby.
class GameSelectScreen extends ConsumerWidget {
  const GameSelectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final rs = ref.watch(roomControllerProvider);
    final defs = ref.watch(gameRegistryProvider).definitions;
    final count = rs.snap?.players.length ?? 0;
    final selected = rs.snap?.selectedGameId;

    return ScreenFrame(
      title: l10n.gameSelectTitle,
      onBack: () => context.canPop() ? context.pop() : context.go(Routes.lobby),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!rs.isHost) ...[
            Text(keepAll(l10n.lobbyWaitingHost),
                textAlign: TextAlign.center,
                style: PpTypography.bodySmall.copyWith(
                    color: PpTokens.of(context).colors.textSecondary)),
            const SizedBox(height: PpSpacing.md),
          ],
          for (final d in defs) ...[
            _GameCard(
              def: d,
              playerCount: count,
              selected: d.gameId == selected,
              canSelect: rs.isHost,
            ),
            const SizedBox(height: PpSpacing.md),
          ],
          const SizedBox(height: PpSpacing.lg),
        ],
      ),
    );
  }
}

class _GameCard extends ConsumerWidget {
  const _GameCard({
    required this.def,
    required this.playerCount,
    required this.selected,
    required this.canSelect,
  });

  final GameDefinition def;
  final int playerCount;
  final bool selected;
  final bool canSelect;

  IconData get _icon => switch (def.category) {
        GameCategory.card => Icons.style_rounded,
        _ => Icons.casino_rounded,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final playable = def.supportsPlayerCount(playerCount);
    final name = gameName(l10n, def.gameId, fallback: def.displayName);

    return PpCard(
      highlighted: selected,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(_icon, size: 32, color: c.brandPrimary),
            ),
            const SizedBox(width: PpSpacing.md),
            Expanded(child: Text(keepAll(name), style: PpTypography.title)),
            if (selected)
              PpChip(
                  label: l10n.gameSelected,
                  icon: Icons.check_rounded,
                  selected: true),
          ]),
          const SizedBox(height: PpSpacing.sm),
          Text(
              keepAll(
                  gameDescription(l10n, def.gameId, fallback: def.description)),
              style: PpTypography.body.copyWith(color: c.textSecondary)),
          const SizedBox(height: PpSpacing.sm),
          Wrap(spacing: PpSpacing.sm, runSpacing: PpSpacing.xs, children: [
            PpChip(
                label: l10n.gamePlayersRange(def.minPlayers, def.maxPlayers),
                icon: Icons.group_rounded),
            PpChip(
                label: l10n.gameDuration(def.estimatedDuration.inMinutes),
                icon: Icons.timer_rounded),
          ]),
          if (!playable) ...[
            const SizedBox(height: PpSpacing.sm),
            Text(keepAll(l10n.gameUnplayable(playerCount)),
                style: PpTypography.bodySmall.copyWith(color: c.danger)),
          ],
          const SizedBox(height: PpSpacing.md),
          Row(children: [
            Expanded(
              child: PpButton(
                label: l10n.gameRulesAction,
                icon: Icons.menu_book_rounded,
                variant: PpButtonVariant.ghost,
                onPressed: () => context.push(Routes.rules(def.gameId)),
              ),
            ),
            if (canSelect) ...[
              const SizedBox(width: PpSpacing.sm),
              Expanded(
                // The picked game keeps an active (not greyed-out) button so it
                // reads as "chosen", and tapping it just returns to the lobby.
                child: PpButton(
                  label: selected ? l10n.gameSelected : l10n.gameSelectAction,
                  icon: selected
                      ? Icons.check_rounded
                      : Icons.check_circle_rounded,
                  variant: selected
                      ? PpButtonVariant.secondary
                      : PpButtonVariant.primary,
                  onPressed: selected
                      ? () => context.canPop()
                          ? context.pop()
                          : context.go(Routes.lobby)
                      : !playable
                          ? null
                          : () async {
                              final ok = await runRoomCommand(context, ref,
                                  (cl) => cl.selectGame(def.gameId));
                              if (ok && context.mounted && context.canPop()) {
                                context.pop();
                              }
                            },
                ),
              ),
            ],
          ]),
        ],
      ),
    );
  }
}
