import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:platform_core/platform_core.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/room/room_controller.dart';
import '../../app/router/routes.dart';
import '../common/screen_frame.dart';

/// Create a room (screen 3). On success the router moves to the lobby; on
/// failure to the failed screen.
class CreateRoomScreen extends ConsumerStatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  ConsumerState<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends ConsumerState<CreateRoomScreen> {
  int _max = kDefaultMaxPlayers;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final creating = ref.watch(roomControllerProvider.select((s) => s.stage)) ==
        RoomStage.creating;
    return ScreenFrame(
      title: l10n.createTitle,
      onBack: creating
          ? null
          : () => context.canPop() ? context.pop() : context.go(Routes.home),
      bottom: PpButton(
        label: creating ? l10n.createInProgress : l10n.createAction,
        icon: Icons.celebration_rounded,
        large: true,
        fullWidth: true,
        loading: creating,
        onPressed: creating
            ? null
            : () => ref
                .read(roomControllerProvider.notifier)
                .createRoom(maxPlayers: _max),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: PpSpacing.md),
          Center(
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: c.brandPrimary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child:
                  Icon(Icons.groups_rounded, size: 64, color: c.brandPrimary),
            ),
          ),
          const SizedBox(height: PpSpacing.xl),
          PpSectionHeader(title: l10n.createMaxPlayers),
          const SizedBox(height: PpSpacing.sm),
          Wrap(
            spacing: PpSpacing.sm,
            runSpacing: PpSpacing.sm,
            children: [
              for (var n = 2; n <= kDefaultMaxPlayers; n++)
                PpChip(
                  label: l10n.playerCount(n),
                  selected: n == _max,
                  onTap: creating ? null : () => setState(() => _max = n),
                ),
            ],
          ),
          const SizedBox(height: PpSpacing.xl),
          PpCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.wifi_rounded, color: c.brandSecondary),
                const SizedBox(width: PpSpacing.md),
                Expanded(
                  child: Text(keepAll(l10n.homeNetworkHint),
                      style: PpTypography.bodySmall
                          .copyWith(color: c.textSecondary)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
