import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_joker_ui/game_joker_ui.dart';
import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/l10n_errors.dart';
import '../../app/room/room_controller.dart';
import '../common/screen_frame.dart';
import 'countdown_table.dart';
import 'game_overlays.dart';
import 'game_view_model.dart';

/// Shows the running game. Screens never navigate: the router moves on when
/// the room phase changes (result -> lobby, ended -> home).
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  static const _maxEvents = 100;

  RoomClient? _attached;
  StreamSubscription<GameEventPayload>? _eventsSub;
  final List<JokerUiEvent> _jokerEvents = [];
  bool _busy = false;

  @override
  void dispose() {
    _eventsSub?.cancel();
    super.dispose();
  }

  /// Follows the live client; re-subscribes if the controller replaced it.
  void _attach(RoomClient? client) {
    if (identical(client, _attached)) return;
    _eventsSub?.cancel();
    _attached = client;
    _eventsSub = client?.gameEvents.listen(_onGameEvent);
  }

  void _onGameEvent(GameEventPayload e) {
    if (e.gameId != 'joker' || !mounted) return;
    final ev =
        JokerUiEvent.fromWire(eventId: e.eventId, type: e.type, data: e.data);
    setState(() {
      _jokerEvents.add(ev);
      if (_jokerEvents.length > _maxEvents) {
        _jokerEvents.removeRange(0, _jokerEvents.length - _maxEvents);
      }
    });
  }

  Future<void> _send(String type, Map<String, dynamic> data) async {
    final client = ref.read(roomControllerProvider.notifier).client;
    final game = client?.current.room?.game;
    if (client == null || game == null || _busy) return;
    setState(() => _busy = true);
    final result = await client.sendGameCommand(
      gameId: game.gameId,
      type: type,
      data: data,
      turnId: game.publicState['turnId'] as String?,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (result.status == CommandStatus.rejected) {
      showPpToast(context,
          message: errorText(AppLocalizations.of(context),
              result.errorCode ?? ErrorCode.internal),
          tone: PpToastTone.danger);
    }
  }

  Future<void> _confirmAbort() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showPpConfirmDialog(
      context: context,
      title: l10n.gameAbort,
      message: l10n.gameAbortConfirm,
      confirmLabel: l10n.gameAbort,
      cancelLabel: l10n.commonCancel,
      danger: true,
    );
    if (!ok || !mounted) return;
    await ref.read(roomControllerProvider.notifier).client?.abortGame();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rs = ref.watch(roomControllerProvider);
    _attach(ref.read(roomControllerProvider.notifier).client);

    final room = rs.client.room;
    final game = room?.game;
    if (room == null || game == null) {
      return const ScreenFrame(
          scroll: false, child: Center(child: PpLoading()));
    }

    final myId = rs.client.playerId ?? '';
    final nicknames = nicknamesOf(room);
    final avatars = {
      for (final p in room.players) p.playerId: avatarIndexOf(p.avatarId),
    };
    final isHost = rs.isHost;
    final reconnecting = rs.client.status == ConnectionStatus.reconnecting;
    final pause = room.pause;

    final Widget table = switch (game.gameId) {
      'joker' => JokerTable(
          publicState: game.publicState,
          myPlayerId: myId,
          privateView: rs.client.privateView,
          events: _jokerEvents,
          avatarIds: avatars,
          inputLocked: _busy,
          onDraw: (handle) => _send('DRAW_CARD', {'handle': handle}),
          onShuffle: () => _send('SHUFFLE_HAND', const {}),
          onAcknowledge: () => _send('ACKNOWLEDGE_RESULT', const {}),
        ),
      'countdown' => CountdownTable(
          view: CountdownView(game.publicState, rs.client.privateView),
          myPlayerId: myId,
          nicknames: nicknames,
          busy: _busy,
          onTake: (amount) => _send('TAKE', {'amount': amount}),
        ),
      _ => PpEmptyState(
          icon: Icons.help_outline,
          title: gameName(l10n, game.gameId),
        ),
    };

    // The pause scrim sits above the whole frame (header + safe-area padding
    // included) so nothing behind the dialog is left unscrimmed.
    final frame = ScreenFrame(
      title: gameName(l10n, game.gameId),
      scroll: false,
      maxWidth: 720,
      trailing: isHost
          ? PpIconButton(
              icon: Icons.stop_circle_rounded,
              semanticLabel: l10n.gameAbort,
              onPressed: _confirmAbort,
            )
          : null,
      child: Column(
        children: [
          if (reconnecting) const ReconnectBanner(),
          Expanded(child: table),
        ],
      ),
    );
    if (pause == null) return frame;
    return Stack(
      children: [
        frame,
        Positioned.fill(
          child: Material(
            type: MaterialType.transparency,
            child: PauseOverlay(pause: pause, nicknames: nicknames),
          ),
        ),
      ],
    );
  }
}
