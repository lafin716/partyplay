import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/l10n_errors.dart';
import '../../app/room/room_controller.dart';
import '../common/screen_frame.dart';

/// The room is over for this device (left, closed, kicked, host lost).
class EndedScreen extends ConsumerWidget {
  const EndedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final reason = ref.watch(roomControllerProvider.select((s) => s.endReason));
    final icon = switch (reason) {
      RoomEndReason.left => Icons.waving_hand_rounded,
      RoomEndReason.kicked => Icons.do_not_disturb_on_rounded,
      RoomEndReason.hostLost => Icons.wifi_off_rounded,
      _ => Icons.door_front_door_rounded,
    };
    return ScreenFrame(
      bottom: PpButton(
        label: l10n.goHome,
        icon: Icons.home_rounded,
        large: true,
        fullWidth: true,
        onPressed: () =>
            ref.read(roomControllerProvider.notifier).acknowledge(),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: PpSpacing.xxl * 2),
        child: PpEmptyState(
          icon: icon,
          title: l10n.endedTitle,
          message: endReasonText(l10n, reason),
        ),
      ),
    );
  }
}
