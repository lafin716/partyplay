import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/brand.dart';
import '../../app/router/routes.dart';

/// Brand moment while the first frame settles, then home.
class SplashScreen extends StatefulWidget {
  const SplashScreen(
      {super.key, this.hold = const Duration(milliseconds: 900)});

  final Duration hold;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700))
    ..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.hold, () {
      if (mounted) context.go(Routes.home);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PpBackground(
        child: SafeArea(
          child: Center(
            child: ScaleTransition(
              scale: CurvedAnimation(parent: _pop, curve: Curves.elasticOut),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SplashLogo(),
                  const SizedBox(height: PpSpacing.xl),
                  Text(Brand.appName,
                      style:
                          PpTypography.display.copyWith(color: c.brandPrimary)),
                  const SizedBox(height: PpSpacing.sm),
                  Text(keepAll(l10n.appTagline),
                      style:
                          PpTypography.title.copyWith(color: c.textSecondary)),
                  const SizedBox(height: PpSpacing.xxl),
                  PpLoading(semanticLabel: l10n.splashLoading, size: 36),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three fanned cards: the app mark, drawn with the shared card widget.
class SplashLogo extends StatelessWidget {
  const SplashLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final (i, angle, card) in const [
            (
              -1,
              -0.28,
              PpPlayingCard(suit: PpSuit.heart, rank: 'A', width: 70)
            ),
            (1, 0.28, PpPlayingCard(suit: PpSuit.spade, rank: 'A', width: 70)),
            (0, 0.0, PpPlayingCard(isJoker: true, width: 74)),
          ])
            Transform.translate(
              offset: Offset(i * 38.0, i == 0 ? -8 : 6),
              child: Transform.rotate(
                angle: angle,
                child: ExcludeSemantics(child: card),
              ),
            ),
        ],
      ),
    );
  }
}
