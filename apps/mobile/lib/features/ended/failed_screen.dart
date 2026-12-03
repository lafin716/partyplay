import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:protocol/protocol.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/l10n_errors.dart';
import '../../app/room/room_controller.dart';
import '../common/screen_frame.dart';

/// Create/join/resume failed: explains the error and offers LAN diagnostics.
class FailedScreen extends ConsumerWidget {
  const FailedScreen({super.key});

  /// Errors where the Wi-Fi checklist is worth showing.
  static bool isNetworkError(ErrorCode? c) =>
      c == ErrorCode.connectionTimeout ||
      c == ErrorCode.hostUnreachable ||
      c == ErrorCode.networkPermissionDenied ||
      c == ErrorCode.certificateMismatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final error = ref.watch(roomControllerProvider.select((s) => s.error));
    final tips = <(IconData, String)>[
      (Icons.bluetooth_rounded, l10n.diagNearby),
      (Icons.wifi_rounded, l10n.diagSameWifi),
      (Icons.router_rounded, l10n.diagIsolation),
      (Icons.phone_iphone_rounded, l10n.diagLocalNetwork),
      (Icons.vpn_lock_rounded, l10n.diagVpn),
    ];
    return ScreenFrame(
      bottom: PpButton(
        label: l10n.goHome,
        icon: Icons.home_rounded,
        large: true,
        fullWidth: true,
        onPressed: () =>
            ref.read(roomControllerProvider.notifier).acknowledge(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: PpSpacing.xl),
          PpEmptyState(
            icon: Icons.link_off_rounded,
            title: l10n.failedTitle,
            message: errorText(l10n, error ?? ErrorCode.internal),
          ),
          if (isNetworkError(error) || error == null) ...[
            const SizedBox(height: PpSpacing.xl),
            PpSectionHeader(title: l10n.diagTitle),
            const SizedBox(height: PpSpacing.sm),
            for (final (icon, text) in tips)
              Padding(
                padding: const EdgeInsets.only(bottom: PpSpacing.sm),
                child: PpCard(
                  padding: const EdgeInsets.all(PpSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, color: c.brandSecondary),
                      const SizedBox(width: PpSpacing.md),
                      Expanded(
                        child: Text(keepAll(text),
                            style: PpTypography.bodySmall
                                .copyWith(color: c.textSecondary)),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
