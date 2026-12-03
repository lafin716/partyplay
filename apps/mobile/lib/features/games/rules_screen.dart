import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/l10n_errors.dart';
import '../../app/router/routes.dart';
import '../common/screen_frame.dart';

/// Game rules (10). Text lives in the l10n bundle and mirrors
/// docs/game-rules/*.
class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key, required this.gameId});
  final String gameId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    return ScreenFrame(
      title: l10n.rulesTitle,
      onBack: () => context.canPop() ? context.pop() : context.go(Routes.lobby),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(keepAll(gameName(l10n, gameId)),
              textAlign: TextAlign.center, style: PpTypography.headline),
          const SizedBox(height: PpSpacing.sm),
          Text(keepAll(gameDescription(l10n, gameId)),
              textAlign: TextAlign.center,
              style: PpTypography.body.copyWith(color: c.textSecondary)),
          const SizedBox(height: PpSpacing.lg),
          PpCard(
            child: Text(keepAll(gameRules(l10n, gameId)),
                style: PpTypography.body.copyWith(height: 1.6)),
          ),
          const SizedBox(height: PpSpacing.xl),
        ],
      ),
    );
  }
}
