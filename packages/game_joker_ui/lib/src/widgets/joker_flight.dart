import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

import '../model/joker_view.dart';

/// What a flight animates. All flights are cosmetic overlays: they never gate
/// state, ignore pointers and remove themselves when done.
enum JokerFlightKind {
  /// Card leaves the target and lands in the drawer's hand; flips face-up.
  toHand,

  /// Face-down card travels from the target to another seat (spectators).
  toSeat,

  /// Target's card slides out sideways toward the drawer's side and fades.
  slideOut,

  /// A small pair chip pops at a seat and fades (no card faces shown).
  pairFade,
}

/// Immutable description of one flight, computed after layout.
class JokerFlightSpec {
  const JokerFlightSpec({
    required this.id,
    required this.kind,
    required this.from,
    required this.to,
    required this.duration,
    this.face,
    this.label,
  });

  /// Unique per flight (eventId-based), used as the widget key.
  final String id;
  final JokerFlightKind kind;

  /// Centre points in the table's coordinate space.
  final Offset from;
  final Offset to;
  final Duration duration;

  /// Revealed at the flip for [JokerFlightKind.toHand] only.
  final JokerFace? face;

  /// Text for [JokerFlightKind.pairFade].
  final String? label;
}

/// Width of a flying card; height follows [PpPlayingCard]'s 1.4 aspect ratio.
const double kJokerFlightCardWidth = 56;

/// Runs one [JokerFlightSpec] and reports completion once.
class JokerFlightView extends StatefulWidget {
  const JokerFlightView({super.key, required this.spec, required this.onDone});

  final JokerFlightSpec spec;
  final VoidCallback onDone;

  @override
  State<JokerFlightView> createState() => _JokerFlightViewState();
}

class _JokerFlightViewState extends State<JokerFlightView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.spec.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_reported) {
          _reported = true;
          widget.onDone();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final raw = _controller.value;
          final t = PpMotion.standard.transform(raw);
          Offset centre = Offset.lerp(spec.from, spec.to, t)!;
          double opacity = 1;
          double scale = 1;
          double angle = 0;
          Widget child;

          switch (spec.kind) {
            case JokerFlightKind.toHand:
              // A small arc, then a Y-axis flip that reveals the face at 50%.
              centre += Offset(0, -math.sin(math.pi * t) * 24);
              angle = math.pi * Curves.easeInOut.transform(raw);
              final showFace = angle > math.pi / 2 && spec.face != null;
              child = showFace
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(math.pi),
                      child: _faceCard(spec.face!),
                    )
                  : const PpPlayingCard(
                      faceUp: false,
                      width: kJokerFlightCardWidth,
                    );
            case JokerFlightKind.toSeat:
              centre += Offset(0, -math.sin(math.pi * t) * 16);
              child = const PpPlayingCard(
                faceUp: false,
                width: kJokerFlightCardWidth,
              );
            case JokerFlightKind.slideOut:
              opacity = 1 - Curves.easeIn.transform(raw);
              child = const PpPlayingCard(
                faceUp: false,
                width: kJokerFlightCardWidth,
              );
            case JokerFlightKind.pairFade:
              centre = spec.from;
              scale = 1 + 0.3 * t;
              opacity = 1 - Curves.easeIn.transform(raw);
              child = _PairChip(label: spec.label ?? '');
          }

          final size = spec.kind == JokerFlightKind.pairFade
              ? const Size(96, 40)
              : Size(kJokerFlightCardWidth, kJokerFlightCardWidth * 1.4);

          return Stack(clipBehavior: Clip.none, children: [
          Positioned(
            left: centre.dx - size.width / 2,
            top: centre.dy - size.height / 2,
            width: size.width,
            height: size.height,
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..rotateY(angle)
                  ..scale(scale, scale),
                child: child,
              ),
            ),
          ),
          ]);
        },
      ),
    );
  }

  Widget _faceCard(JokerFace face) {
    if (face.isJoker) {
      return const PpPlayingCard(
        isJoker: true,
        width: kJokerFlightCardWidth,
      );
    }
    return PpPlayingCard(
      suit: jokerSuitToPp(face.suit!),
      rank: jokerRankText(face.rank!),
      width: kJokerFlightCardWidth,
    );
  }
}

class _PairChip extends StatelessWidget {
  const _PairChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.success,
          borderRadius: PpRadii.circular(PpRadii.pill),
        ),
        child: Center(
          child: Text(
            label,
            style: PpTypography.label.copyWith(color: c.onSuccess),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

/// Maps the wire suit name to the ui_kit suit.
PpSuit? jokerSuitToPp(String? suit) => switch (suit) {
      'spades' => PpSuit.spade,
      'hearts' => PpSuit.heart,
      'diamonds' => PpSuit.diamond,
      'clubs' => PpSuit.club,
      _ => null,
    };

/// 1 -> 'A', 11 -> 'J', 12 -> 'Q', 13 -> 'K', otherwise the number.
String jokerRankText(int rank) => switch (rank) {
      1 => 'A',
      11 => 'J',
      12 => 'Q',
      13 => 'K',
      _ => '$rank',
    };
