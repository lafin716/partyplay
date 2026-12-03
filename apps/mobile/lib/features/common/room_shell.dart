import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:platform_core/platform_core.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/room/room_controller.dart';

/// Wraps every in-room page. While the connection to the host is
/// re-establishing, it lays a blocking "reconnecting" sheet over the page
/// (screen 13) so stale input can't be sent; the page underneath keeps the
/// last snapshot so the user sees where they were.
class RoomShell extends ConsumerWidget {
  const RoomShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status =
        ref.watch(roomControllerProvider.select((s) => s.client.status));
    final reconnecting = status == ConnectionStatus.reconnecting ||
        status == ConnectionStatus.connecting;
    return Stack(
      children: [
        child,
        if (reconnecting) const Positioned.fill(child: ReconnectOverlay()),
      ],
    );
  }
}

class ReconnectOverlay extends ConsumerWidget {
  const ReconnectOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    return Material(
      color: c.scrim,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(PpSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: PpCard(
                padding: const EdgeInsets.all(PpSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PpLoading(semanticLabel: l10n.reconnectTitle, size: 56),
                    const SizedBox(height: PpSpacing.lg),
                    Semantics(
                      liveRegion: true,
                      child: Text(keepAll(l10n.reconnectTitle),
                          textAlign: TextAlign.center,
                          style: PpTypography.headline
                              .copyWith(color: c.textPrimary)),
                    ),
                    const SizedBox(height: PpSpacing.sm),
                    Text(keepAll(l10n.reconnectBody),
                        textAlign: TextAlign.center,
                        style:
                            PpTypography.body.copyWith(color: c.textSecondary)),
                    const SizedBox(height: PpSpacing.xl),
                    PpButton(
                      label: l10n.reconnectGiveUp,
                      variant: PpButtonVariant.ghost,
                      fullWidth: true,
                      onPressed: () =>
                          ref.read(roomControllerProvider.notifier).leave(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
