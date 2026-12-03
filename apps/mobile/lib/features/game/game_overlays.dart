import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:protocol/protocol.dart';
import 'package:ui_kit/ui_kit.dart';

import 'game_view_model.dart';

/// Full-screen pause layer shown while the host waits for a player to return.
/// Refreshes its countdown once per second.
class PauseOverlay extends StatefulWidget {
  const PauseOverlay({super.key, required this.pause, required this.nicknames});

  final PauseInfo pause;
  final Map<String, String> nicknames;

  @override
  State<PauseOverlay> createState() => _PauseOverlayState();
}

class _PauseOverlayState extends State<PauseOverlay> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final v = PauseView(widget.pause, widget.nicknames, DateTime.now());
    final seconds = v.secondsToDeadline;
    final names = v.waitingNames.join(', ');
    return ColoredBox(
      color: Theme.of(context).colorScheme.scrim.withAlpha(180),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(PpSpacing.xl),
          child: PpCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(keepAll(l10n.gamePausedTitle),
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center),
                const SizedBox(height: PpSpacing.md),
                if (names.isNotEmpty)
                  Text(keepAll(l10n.gamePausedWaiting(names)),
                      textAlign: TextAlign.center),
                if (widget.pause.reason == 'host_background') ...[
                  const SizedBox(height: PpSpacing.sm),
                  Text(keepAll(l10n.gamePausedHost),
                      textAlign: TextAlign.center),
                ],
                if (seconds != null) ...[
                  const SizedBox(height: PpSpacing.sm),
                  Text(keepAll(l10n.gamePausedDeadline(seconds)),
                      textAlign: TextAlign.center),
                ],
                const SizedBox(height: PpSpacing.md),
                const PpLoading(size: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Thin banner while this device's own connection is retrying.
class ReconnectBanner extends StatelessWidget {
  const ReconnectBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(PpSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(keepAll(l10n.reconnectTitle),
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: scheme.onErrorContainer)),
            Text(keepAll(l10n.reconnectBody),
                style: TextStyle(color: scheme.onErrorContainer)),
          ],
        ),
      ),
    );
  }
}
