import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

import '../events/event_deduper.dart';
import '../model/joker_ui_event.dart';
import '../model/joker_view.dart';
import '../strings/joker_strings.dart';
import 'joker_flight.dart';

/// Upper bound on face-down backs drawn for a non-drawer's view of the target.
const int _kMaxBacksShown = 12;

/// Horizontal distance a removed card slides when the target loses it.
const double _kSlideDistance = 160;

const Duration _kPairFadeDuration = Duration(milliseconds: 600);

/// The Joker table: renders one snapshot pair (public + own private view) and
/// plays cosmetic animations for GAME_EVENTs keyed by eventId.
///
/// Rules of the widget:
/// * Snapshots are the truth. Every frame renders from [publicState] and
///   [privateView]; events never change what is shown, only how it moves.
/// * Each eventId animates at most once (see [JokerEventDeduper]). Events that
///   are already known on mount, or when [renderSnapshotOnly] is true (resume,
///   reconnect, detected gap), are claimed silently.
/// * Unknown event types are ignored (snapshot only).
/// * No networking. The app adapts RoomClient messages into these arguments.
class JokerTable extends StatefulWidget {
  const JokerTable({
    super.key,
    required this.publicState,
    required this.myPlayerId,
    this.privateView,
    this.events = const [],
    this.renderSnapshotOnly = false,
    this.avatarIds = const {},
    this.strings = const JokerStrings(),
    this.feedback,
    this.inputLocked = false,
    this.onDraw,
    this.onShuffle,
    this.onAcknowledge,
    this.onEventPlayed,
  });

  /// Host `publicView` map (see docs/game-rules/JOKER_RULES.md, 1.8).
  final Map<String, dynamic> publicState;

  /// Own `privateView` map for [myPlayerId]; null until the private snapshot
  /// arrives (the table shows a loading state).
  final Map<String, dynamic>? privateView;
  final String myPlayerId;

  /// Recent GAME_EVENTs. Pass the new ones or the rolling list; dedupe makes
  /// both safe.
  final List<JokerUiEvent> events;

  /// True after a resume, reconnect or detected gap: show snapshot, no replay.
  final bool renderSnapshotOnly;

  /// Optional avatar ids by playerId. Defaults to the seat index.
  final Map<String, int> avatarIds;

  final JokerStrings strings;

  /// Sound and haptics. Falls back to [PpFeedbackScope] when null.
  final FeedbackService? feedback;

  /// Host-set short input lock: disables draw, shuffle and acknowledge.
  final bool inputLocked;

  /// Drawer picked [handle] (second tap or the draw button).
  final void Function(String handle)? onDraw;

  /// Null hides the shuffle action.
  final VoidCallback? onShuffle;

  /// Null hides the acknowledge action (finished game).
  final VoidCallback? onAcknowledge;

  /// Called once per newly claimed event, after its animation has been
  /// scheduled. Intended for telemetry and tests.
  final void Function(JokerUiEvent event)? onEventPlayed;

  @override
  State<JokerTable> createState() => _JokerTableState();
}

class _JokerTableState extends State<JokerTable> {
  final JokerEventDeduper _deduper = JokerEventDeduper();
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _handKey = GlobalKey();
  final Map<String, GlobalKey> _seatKeys = {};
  final List<JokerFlightSpec> _flights = [];
  String? _selected;
  int _handRevision = 0;

  @override
  void initState() {
    super.initState();
    // Mounting renders the snapshot; events already present are history.
    for (final e in widget.events) {
      _deduper.claim(e.eventId);
    }
  }

  @override
  void didUpdateWidget(covariant JokerTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    _consume(silent: widget.renderSnapshotOnly);
    final priv = _privateView();
    if (_selected != null &&
        (priv == null || !priv.targetHandles.contains(_selected))) {
      _selected = null;
    }
  }

  // ---- snapshot parsing -------------------------------------------------

  JokerPublicView? _publicView() {
    try {
      return JokerPublicView.fromMap(widget.publicState);
    } on Object {
      return null;
    }
  }

  JokerPrivateView? _privateView() {
    final raw = widget.privateView;
    if (raw == null) return null;
    try {
      return JokerPrivateView.fromMap(raw);
    } on Object {
      return null;
    }
  }

  FeedbackService? get _feedback =>
      widget.feedback ?? PpFeedbackScope.maybeOf(context);

  // ---- event consumption ------------------------------------------------

  void _consume({required bool silent}) {
    final fresh = <JokerUiEvent>[];
    for (final e in widget.events) {
      if (_deduper.claim(e.eventId)) fresh.add(e);
    }
    if (silent || fresh.isEmpty) return;
    // Animations need laid-out seat positions, so run after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final e in fresh) {
        _play(e);
      }
    });
  }

  void _play(JokerUiEvent e) {
    widget.onEventPlayed?.call(e);
    final fb = _feedback;
    final view = _publicView();
    final me = widget.myPlayerId;
    final reduced = PpMotion.reduced(context);

    switch (e.type) {
      case JokerEventType.cardTransferred:
        final drawerId = e.publicData['drawerId'] as String?;
        final targetId = e.publicData['targetId'] as String?;
        final priv = e.privateData;
        if (priv != null && priv['card'] is Map) {
          // I am the drawer: the drawn card flies to my hand and flips face-up.
          fb?.play(Sfx.cardDraw);
          fb?.haptic(Haptic.light);
          if (reduced) return;
          final JokerFace face;
          try {
            face = JokerFace.fromMap(
                Map<String, dynamic>.from(priv['card'] as Map));
          } on JokerViewFormatException {
            return;
          }
          _spawnBetween(
            e,
            JokerFlightKind.toHand,
            fromKey: _seatKeys[targetId],
            toKey: _handKey,
            face: face,
            duration: PpMotion.cardFlight,
          );
        } else if (priv != null && priv.containsKey('removedCardId')) {
          // I am the target: my card slides out toward the drawer's side.
          fb?.play(Sfx.cardLost);
          fb?.haptic(Haptic.medium);
          if (reduced || view == null || targetId == null || drawerId == null) {
            return;
          }
          final side = seatSideOf(view.seats, targetId, drawerId);
          final dir = side == SeatSide.left ? -1.0 : 1.0;
          final from = _centerOfKey(_seatKeys[targetId]);
          if (from == null) return;
          _addFlight(JokerFlightSpec(
            id: '${e.eventId}-slide',
            kind: JokerFlightKind.slideOut,
            from: from,
            to: from + Offset(dir * _kSlideDistance, 0),
            duration: PpMotion.cardFlight,
          ));
        } else if (!reduced && targetId != null && drawerId != null) {
          // Spectators: a face-down card travels from target to drawer.
          _spawnBetween(
            e,
            JokerFlightKind.toSeat,
            fromKey: _seatKeys[targetId],
            toKey: _seatKeys[drawerId],
            duration: PpMotion.cardFlight,
          );
        }
      case JokerEventType.pairRemoved:
        // Ranks are not shown for other players; the chip only says "pair".
        fb?.play(Sfx.pairRemoved);
        fb?.haptic(Haptic.light);
        if (reduced) return;
        final owner = e.publicData['playerId'] as String?;
        final at = _centerOfKey(_seatKeys[owner]);
        if (at == null) return;
        _addFlight(JokerFlightSpec(
          id: '${e.eventId}-pair',
          kind: JokerFlightKind.pairFade,
          from: at,
          to: at,
          duration: _kPairFadeDuration,
          label: widget.strings.pairLabel,
        ));
      case JokerEventType.turnStarted:
        if (e.publicData['currentPlayerId'] == me) {
          fb?.play(Sfx.turnStart);
          fb?.haptic(Haptic.heavy);
        }
      case JokerEventType.handShuffled:
        fb?.play(Sfx.cardFlip);
        if (mounted) setState(() => _handRevision++);
      case JokerEventType.playerFinished:
        if (e.publicData['playerId'] == me) {
          fb?.play(Sfx.win);
          fb?.haptic(Haptic.success);
        }
      case JokerEventType.gameFinished:
        if (e.publicData['loserId'] == me) {
          fb?.play(Sfx.lose);
          fb?.haptic(Haptic.warning);
        } else {
          fb?.play(Sfx.finished);
        }
      default:
        // Unknown or non-visual events: the snapshot already shows the result.
        break;
    }
  }

  void _spawnBetween(
    JokerUiEvent e,
    JokerFlightKind kind, {
    required GlobalKey? fromKey,
    required GlobalKey? toKey,
    required Duration duration,
    JokerFace? face,
  }) {
    final from = _centerOfKey(fromKey);
    final to = _centerOfKey(toKey);
    if (from == null || to == null) return;
    _addFlight(JokerFlightSpec(
      id: '${e.eventId}-${kind.name}',
      kind: kind,
      from: from,
      to: to,
      duration: duration,
      face: face,
    ));
  }

  void _addFlight(JokerFlightSpec spec) {
    if (!mounted) return;
    setState(() => _flights.add(spec));
  }

  void _removeFlight(String id) {
    if (!mounted) return;
    setState(() => _flights.removeWhere((f) => f.id == id));
  }

  /// Centre of [key]'s box in the table's stack coordinate space.
  Offset? _centerOfKey(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject();
    final stack = _stackKey.currentContext?.findRenderObject();
    if (box is! RenderBox || stack is! RenderBox) return null;
    if (!box.hasSize || !stack.hasSize) return null;
    return stack.globalToLocal(box.localToGlobal(box.size.center(Offset.zero)));
  }

  GlobalKey _seatKey(String playerId) =>
      _seatKeys.putIfAbsent(playerId, () => GlobalKey());

  // ---- build ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final view = _publicView();
    if (view == null) {
      return _CenteredMessage(text: widget.strings.loadingHint);
    }
    final priv = _privateView();
    final s = widget.strings;
    final me = widget.myPlayerId;
    final c = PpTokens.of(context).colors;
    final isMyTurn = !view.isFinished && view.currentPlayerId == me;
    final isDrawer = priv?.isCurrentDrawer ?? false;
    final canAct = !widget.inputLocked && !view.isFinished;
    // Short phones (e.g. 360x640): row-style seat tiles, smaller backs and
    // tighter gaps so the backs, the draw button and the hand fit together.
    final compact = MediaQuery.sizeOf(context).height < 720;
    final gap = compact ? PpSpacing.sm : PpSpacing.lg;

    // Opponents in order going left from me, so the table reads clockwise.
    final seats = view.seats;
    final meIndex = seats.indexWhere((seat) => seat.playerId == me);
    final opponents = <JokerSeatView>[
      for (var i = 1; i <= seats.length; i++)
        if (meIndex >= 0)
          if (seats[(meIndex + i) % seats.length].playerId != me)
            seats[(meIndex + i) % seats.length],
      if (meIndex < 0) ...seats,
    ];

    final stackChildren = <Widget>[
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TurnBanner(view: view, me: me, strings: s),
          SizedBox(height: compact ? PpSpacing.sm : PpSpacing.md),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: PpSpacing.sm,
            runSpacing: PpSpacing.sm,
            children: [
              for (final seat in opponents)
                _SeatTile(
                  key: _seatKey(seat.playerId),
                  seat: seat,
                  isCurrent: view.currentPlayerId == seat.playerId,
                  isTarget: view.targetPlayerId == seat.playerId,
                  pairCount: view.pairCountOf(seat.playerId),
                  avatarId: widget.avatarIds[seat.playerId] ?? seat.seatIndex,
                  strings: s,
                  compact: compact,
                ),
            ],
          ),
          SizedBox(height: gap),
          if (view.isFinished)
            _FinishedPanel(view: view, me: me, strings: s)
          else if (isDrawer && priv != null)
            _DrawerPanel(
              handles: priv.targetHandles,
              selected: _selected,
              canPick: canAct,
              strings: s,
              onTapBack: _onBackTap,
              onDraw: () => _draw(_selected!),
              backWidth: compact ? 44 : kJokerFlightCardWidth,
            )
          else
            _WaitingPanel(
              view: view,
              me: me,
              strings: s,
              colors: c,
              targetCount:
                  view.seatOf(view.targetPlayerId ?? '')?.cardCount ?? 0,
            ),
          SizedBox(height: gap),
          _HandPanel(
            key: _handKey,
            hand: priv?.sortedHand,
            revision: _handRevision,
            highlight: isMyTurn,
            strings: s,
            colors: c,
            loading: priv == null,
          ),
          const SizedBox(height: PpSpacing.md),
          _ActionBar(
            strings: s,
            showShuffle: widget.onShuffle != null &&
                !view.isFinished &&
                (priv?.hand.isNotEmpty ?? false),
            onShuffle: canAct ? widget.onShuffle : null,
            showAcknowledge: view.isFinished && widget.onAcknowledge != null,
            onAcknowledge: widget.inputLocked ? null : widget.onAcknowledge,
            inputLocked: widget.inputLocked && !view.isFinished,
          ),
        ],
      ),
      for (final f in _flights)
        Positioned.fill(
          child: JokerFlightView(
            key: ValueKey(f.id),
            spec: f,
            onDone: () => _removeFlight(f.id),
          ),
        ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(PpSpacing.md),
      child: Stack(
        key: _stackKey,
        clipBehavior: Clip.none,
        children: stackChildren,
      ),
    );
  }

  void _onBackTap(String handle) {
    if (widget.inputLocked) return;
    if (_selected == handle) {
      _draw(handle);
      return;
    }
    setState(() => _selected = handle);
    _feedback?.haptic(Haptic.selection);
  }

  void _draw(String handle) {
    if (widget.inputLocked) return;
    setState(() => _selected = null);
    widget.onDraw?.call(handle);
  }
}

// ---- panels -----------------------------------------------------------------

class _TurnBanner extends StatelessWidget {
  const _TurnBanner(
      {required this.view, required this.me, required this.strings});

  final JokerPublicView view;
  final String me;
  final JokerStrings strings;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    final isMyTurn = !view.isFinished && view.currentPlayerId == me;
    final current = view.seatOf(view.currentPlayerId ?? '');
    final target = view.seatOf(view.targetPlayerId ?? '');
    final String text = view.isFinished
        ? strings.finishedTitle
        : (current != null && target != null)
            ? strings.turnArrow(
                current.playerId == me ? strings.me : current.nickname,
                target.playerId == me ? strings.me : target.nickname,
              )
            : strings.waitingHint;
    return Semantics(
      liveRegion: true,
      label: text,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: PpSpacing.md,
          vertical: PpSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: PpRadii.circular(PpRadii.md),
          border: Border.all(
            color: isMyTurn ? c.brandAccent : c.outline,
            width: isMyTurn ? 3 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: PpTypography.titleSmall.copyWith(color: c.textPrimary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isMyTurn) ...[
              const SizedBox(width: PpSpacing.sm),
              Text(
                strings.myTurn,
                style: PpTypography.label.copyWith(color: c.brandAccent),
                maxLines: 1,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SeatTile extends StatelessWidget {
  const _SeatTile({
    super.key,
    required this.seat,
    required this.isCurrent,
    required this.isTarget,
    required this.pairCount,
    required this.avatarId,
    required this.strings,
    this.compact = false,
  });

  final bool compact;
  final JokerSeatView seat;
  final bool isCurrent;
  final bool isTarget;
  final int pairCount;
  final int avatarId;
  final JokerStrings strings;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    final borderColor = isTarget
        ? c.warning
        : isCurrent
            ? c.brandAccent
            : c.outline;
    return Semantics(
      container: true,
      label: strings.seatSemantics(seat.nickname, seat.cardCount),
      child: ExcludeSemantics(
        child: Container(
          width: compact ? 112 : 88,
          padding: const EdgeInsets.all(PpSpacing.xs),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: PpRadii.circular(PpRadii.md),
            border: Border.all(
                color: borderColor, width: isCurrent || isTarget ? 3 : 1),
          ),
          child: compact
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PpAvatar(
                      avatarId: avatarId,
                      semanticLabel: seat.nickname,
                      size: 32,
                      isCurrentTurn: isCurrent,
                    ),
                    const SizedBox(width: PpSpacing.xs),
                    Flexible(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            seat.nickname,
                            style: PpTypography.label
                                .copyWith(color: c.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            seat.finished
                                ? strings.finishedLabel
                                : strings.cardCount(seat.cardCount),
                            style: PpTypography.caption
                                .copyWith(color: c.textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PpAvatar(
                      avatarId: avatarId,
                      semanticLabel: seat.nickname,
                      size: 40,
                      isCurrentTurn: isCurrent,
                    ),
                    const SizedBox(height: PpSpacing.xs),
                    Text(
                      seat.nickname,
                      style: PpTypography.label.copyWith(color: c.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      seat.finished
                          ? strings.finishedLabel
                          : strings.cardCount(seat.cardCount),
                      style:
                          PpTypography.caption.copyWith(color: c.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (pairCount > 0)
                      Text(
                        strings.pairCount(pairCount),
                        style:
                            PpTypography.caption.copyWith(color: c.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Drawer's view: the target's card backs, one handle each.
class _DrawerPanel extends StatelessWidget {
  const _DrawerPanel({
    required this.handles,
    required this.selected,
    required this.canPick,
    required this.strings,
    required this.onTapBack,
    required this.onDraw,
    this.backWidth = kJokerFlightCardWidth,
  });

  final double backWidth;
  final List<String> handles;
  final String? selected;
  final bool canPick;
  final JokerStrings strings;
  final void Function(String handle) onTapBack;
  final VoidCallback onDraw;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.drawerHint,
          textAlign: TextAlign.center,
          style: PpTypography.body.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: PpSpacing.sm),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: PpSpacing.sm,
          runSpacing: PpSpacing.sm,
          children: [
            for (var i = 0; i < handles.length; i++)
              _CardBackButton(
                key: ValueKey('back-${handles[i]}'),
                label: strings.targetBackSemantics(i + 1),
                selected: handles[i] == selected,
                enabled: canPick,
                onTap: () => onTapBack(handles[i]),
                width: backWidth,
              ),
          ],
        ),
        const SizedBox(height: PpSpacing.sm),
        PpButton(
          label: strings.draw,
          onPressed: canPick && selected != null ? onDraw : null,
          fullWidth: true,
        ),
        if (selected != null)
          Padding(
            padding: const EdgeInsets.only(top: PpSpacing.xs),
            child: Text(
              strings.selectHint,
              textAlign: TextAlign.center,
              style: PpTypography.caption.copyWith(color: c.textSecondary),
            ),
          ),
      ],
    );
  }
}

/// Target and spectator view: face-down backs by count, no handles.
class _WaitingPanel extends StatelessWidget {
  const _WaitingPanel({
    required this.view,
    required this.me,
    required this.strings,
    required this.colors,
    required this.targetCount,
  });

  final JokerPublicView view;
  final String me;
  final JokerStrings strings;
  final PpColors colors;
  final int targetCount;

  @override
  Widget build(BuildContext context) {
    final isTarget = view.targetPlayerId == me;
    final text = isTarget ? strings.targetHint : strings.waitingHint;
    final shown = targetCount.clamp(0, _kMaxBacksShown);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: PpTypography.body.copyWith(color: colors.textPrimary),
        ),
        if (view.targetPlayerId != null && shown > 0) ...[
          const SizedBox(height: PpSpacing.sm),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              for (var i = 0; i < shown; i++)
                const PpPlayingCard(
                    faceUp: false, width: kJokerFlightCardWidth),
            ],
          ),
        ],
      ],
    );
  }
}

class _FinishedPanel extends StatelessWidget {
  const _FinishedPanel(
      {required this.view, required this.me, required this.strings});

  final JokerPublicView view;
  final String me;
  final JokerStrings strings;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    final loser = view.seatOf(view.loserId ?? '');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (loser != null)
          Text(
            strings
                .loserLabel(loser.playerId == me ? strings.me : loser.nickname),
            style: PpTypography.title.copyWith(color: c.textPrimary),
            textAlign: TextAlign.center,
          ),
        for (var i = 0; i < view.ranking.length; i++)
          Text(
            '${strings.rankLabel(i + 1)} '
            '${view.seatOf(view.ranking[i])?.nickname ?? ''}',
            style: PpTypography.body.copyWith(color: c.textSecondary),
            textAlign: TextAlign.center,
          ),
      ],
    );
  }
}

class _HandPanel extends StatelessWidget {
  const _HandPanel({
    super.key,
    required this.hand,
    required this.revision,
    required this.highlight,
    required this.strings,
    required this.colors,
    required this.loading,
  });

  final List<JokerFace>? hand;
  final int revision;
  final bool highlight;
  final JokerStrings strings;
  final PpColors colors;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final cards = hand ?? const <JokerFace>[];
    final signature =
        cards.map((f) => f.isJoker ? 'J' : '${f.rank}${f.suit}').join(',');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(PpSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: PpRadii.circular(PpRadii.lg),
        border: Border.all(
          color: highlight ? colors.brandAccent : colors.outline,
          width: highlight ? 3 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            loading ? strings.loadingHint : strings.handCount(cards.length),
            style: PpTypography.label.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: PpSpacing.sm),
          if (cards.isEmpty)
            Text(
              loading ? '' : strings.emptyHand,
              style: PpTypography.body.copyWith(color: colors.textMuted),
            )
          else
            AnimatedSwitcher(
              duration: PpMotion.adapt(context, PpMotion.normal),
              child: KeyedSubtree(
                key: ValueKey('$revision|$signature'),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final f in cards)
                      f.isJoker
                          ? const PpPlayingCard(
                              isJoker: true,
                              width: kJokerFlightCardWidth,
                            )
                          : PpPlayingCard(
                              suit: jokerSuitToPp(f.suit),
                              rank: jokerRankText(f.rank!),
                              width: kJokerFlightCardWidth,
                            ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.strings,
    required this.showShuffle,
    required this.onShuffle,
    required this.showAcknowledge,
    required this.onAcknowledge,
    required this.inputLocked,
  });

  final JokerStrings strings;
  final bool showShuffle;
  final VoidCallback? onShuffle;
  final bool showAcknowledge;
  final VoidCallback? onAcknowledge;
  final bool inputLocked;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: PpSpacing.sm,
      runSpacing: PpSpacing.sm,
      children: [
        if (showShuffle)
          PpButton(
            label: strings.shuffle,
            variant: PpButtonVariant.secondary,
            onPressed: onShuffle,
          ),
        if (showAcknowledge)
          PpButton(
            label: strings.acknowledge,
            onPressed: onAcknowledge,
          ),
        if (inputLocked)
          Text(
            strings.inputLockedHint,
            style: PpTypography.caption.copyWith(color: c.textSecondary),
          ),
      ],
    );
  }
}

/// A face-down card of the target that can be picked (drawer only).
/// 56 dp wide and 78 dp tall: the tap area meets the 48 dp minimum.
class _CardBackButton extends StatelessWidget {
  const _CardBackButton({
    super.key,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.width = kJokerFlightCardWidth,
  });

  final double width;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: label,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: PpSpacing.touchTarget,
              minHeight: PpSpacing.touchTarget,
            ),
            child: PpPlayingCard(
              faceUp: false,
              width: width,
              selected: selected,
              highlighted: selected,
            ),
          ),
        ),
      ),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(PpSpacing.lg),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: PpTypography.body.copyWith(color: c.textSecondary),
        ),
      ),
    );
  }
}
