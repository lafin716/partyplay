import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:ui_kit/ui_kit.dart';

import 'game_view_model.dart';

/// Table for the `countdown` test game (game_dummy): a turn banner, the
/// counter in a big bubble and, on my turn, one button per allowed amount.
class CountdownTable extends StatelessWidget {
  const CountdownTable({
    super.key,
    required this.view,
    required this.myPlayerId,
    required this.nicknames,
    required this.busy,
    required this.onTake,
  });

  final CountdownView view;
  final String myPlayerId;
  final Map<String, String> nicknames;

  /// True while a command is in flight; disables the buttons.
  final bool busy;
  final void Function(int amount) onTake;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final current = view.currentPlayerId;
    final myTurn = current != null && current == myPlayerId;
    final turnName = current == null ? '' : (nicknames[current] ?? '');
    final amounts = view.allowedAmounts;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(PpSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TurnBanner(
              key: const Key('countdown-turn'),
              myTurn: myTurn,
              text: myTurn ? l10n.gameYourTurn : l10n.gameTurnOf(turnName),
            ),
            const SizedBox(height: PpSpacing.xl),
            Center(
              child: Container(
                width: 168,
                height: 168,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.surface,
                  border: Border.all(color: c.outlineStrong, width: 4),
                  boxShadow: [
                    BoxShadow(color: c.shadowInk, offset: const Offset(0, 6)),
                  ],
                ),
                child: Text(
                  '${view.counter}',
                  key: const Key('countdown-counter'),
                  style: PpTypography.display
                      .copyWith(fontSize: 72, color: c.brandPrimary),
                ),
              ),
            ),
            const SizedBox(height: PpSpacing.xl),
            if (myTurn && amounts.isNotEmpty) ...[
              Text(keepAll(l10n.gameCountdownTake),
                  textAlign: TextAlign.center, style: PpTypography.title),
              const SizedBox(height: PpSpacing.md),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: PpSpacing.md,
                runSpacing: PpSpacing.md,
                children: [
                  for (final a in amounts)
                    PpButton(
                      key: Key('countdown-take-$a'),
                      label: '-$a',
                      large: true,
                      onPressed: busy ? null : () => onTake(a),
                    ),
                ],
              ),
            ] else
              Text(keepAll(l10n.gameWaitTurn),
                  textAlign: TextAlign.center,
                  style: PpTypography.body.copyWith(color: c.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// Pill at the top of a game table saying whose turn it is. Mine is loud.
class TurnBanner extends StatelessWidget {
  const TurnBanner({super.key, required this.myTurn, required this.text});

  final bool myTurn;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    final bg = myTurn ? c.brandAccent : c.surface;
    return Semantics(
      liveRegion: true,
      child: AnimatedContainer(
        duration: PpMotion.normal,
        padding: const EdgeInsets.symmetric(
            horizontal: PpSpacing.lg, vertical: PpSpacing.md),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.outlineStrong, width: 3),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(myTurn ? Icons.star_rounded : Icons.hourglass_top_rounded,
                color: c.onColor(bg)),
            const SizedBox(width: PpSpacing.sm),
            Flexible(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PpTypography.title.copyWith(color: c.onColor(bg))),
            ),
          ],
        ),
      ),
    );
  }
}
