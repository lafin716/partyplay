import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/l10n_errors.dart';
import '../../app/room/room_controller.dart';

/// Sends a room command through the live client and toasts a localized
/// error when the host rejects it. Returns true on success.
Future<bool> runRoomCommand(
  BuildContext context,
  WidgetRef ref,
  Future<CommandResult> Function(RoomClient c) send,
) async {
  final client = ref.read(roomControllerProvider.notifier).client;
  if (client == null) return false;
  final l10n = AppLocalizations.of(context);
  final CommandResult res;
  try {
    res = await send(client);
  } on Object {
    if (context.mounted) {
      showPpToast(context,
          message: errorText(l10n, ErrorCode.hostUnreachable),
          tone: PpToastTone.danger);
    }
    return false;
  }
  if (!res.succeeded && context.mounted) {
    showPpToast(context,
        message: errorText(l10n, res.errorCode ?? ErrorCode.internal),
        tone: PpToastTone.danger,
        icon: Icons.warning_amber_rounded);
  }
  return res.succeeded;
}

/// Confirms, then leaves (client) or closes (host) the room.
Future<void> confirmLeaveRoom(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final isHost = ref.read(roomControllerProvider).isHost;
  final ok = await showPpConfirmDialog(
    context: context,
    title: isHost ? l10n.lobbyCloseRoom : l10n.leaveRoom,
    message: isHost ? l10n.lobbyCloseConfirm : l10n.lobbyLeaveConfirm,
    confirmLabel: isHost ? l10n.lobbyCloseRoom : l10n.leaveRoom,
    cancelLabel: l10n.commonCancel,
    danger: true,
  );
  if (ok) await ref.read(roomControllerProvider.notifier).leave();
}

/// Convenience accessors over the current snapshot.
extension RoomViewX on RoomViewState {
  RoomSnapshot? get snap => client.room;
  String? get myId => client.playerId;
  PlayerSummary? get me {
    final s = snap;
    final id = myId;
    if (s == null || id == null) return null;
    for (final p in s.players) {
      if (p.playerId == id) return p;
    }
    return null;
  }

  PlayerSummary? playerById(String id) {
    for (final p in snap?.players ?? const <PlayerSummary>[]) {
      if (p.playerId == id) return p;
    }
    return null;
  }
}
