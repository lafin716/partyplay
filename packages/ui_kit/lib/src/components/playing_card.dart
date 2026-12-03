import 'package:flutter/material.dart';

import '../theme/pp_theme.dart';
import '../tokens/colors.dart';
import '../tokens/motion.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Card suits. Rank labels are plain strings chosen by the caller ("A", "10", "K").
enum PpSuit { spade, heart, diamond, club }

/// Playing card (face or back) drawn with tokens only; no image assets.
///
/// Text inside the card ignores the OS text scale so corner indices keep their
/// proportions; the card size itself is the layout contract ([width] x 1.4).
class PpPlayingCard extends StatelessWidget {
  const PpPlayingCard({
    super.key,
    this.suit,
    this.rank,
    this.isJoker = false,
    this.jokerLabel = 'JOKER',
    this.faceUp = true,
    this.width = 72,
    this.highlighted = false,
    this.selected = false,
    this.semanticLabel,
  })  : assert(width >= 40, 'Card width below 40 is not legible'),
        assert(!faceUp || isJoker || (suit != null && rank != null),
            'A face-up non-joker card needs suit and rank');

  final PpSuit? suit;
  final String? rank;
  final bool isJoker;
  final String jokerLabel;
  final bool faceUp;
  final double width;

  /// Accent border and glow (e.g. a card that was just drawn).
  final bool highlighted;

  /// Lifts the card up (e.g. a card chosen by the player).
  final bool selected;

  /// Announced label. Callers should localise it; the fallback is English.
  final String? semanticLabel;

  static const double aspect = 1.4;

  String get _suitGlyph {
    switch (suit) {
      case PpSuit.spade:
        return '♠';
      case PpSuit.heart:
        return '♥';
      case PpSuit.diamond:
        return '♦';
      case PpSuit.club:
        return '♣';
      case null:
        return '★';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    final double height = width * aspect;
    final bool red = suit == PpSuit.heart || suit == PpSuit.diamond;
    final Color ink = isJoker ? c.joker : (red ? c.cardRed : c.cardBlack);
    final String label = semanticLabel ??
        (!faceUp
            ? 'Face-down card'
            : isJoker
                ? jokerLabel
                : '${rank ?? ''} ${suit?.name ?? ''}'.trim());

    final Widget body = MediaQuery.withNoTextScaling(
      child: faceUp ? _face(c, ink, height) : _back(c, height),
    );

    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: AnimatedSlide(
          offset: selected ? const Offset(0, -0.12) : Offset.zero,
          duration: PpMotion.adapt(context, PpMotion.normal),
          curve: PpMotion.emphasized,
          child: SizedBox(
            width: width,
            height: height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: PpRadii.circular(PpRadii.sm),
                boxShadow: highlighted
                    ? PpShadows.glow(c.brandAccent)
                    : PpShadows.soft(c.shadowInk),
              ),
              child: body,
            ),
          ),
        ),
      ),
    );
  }

  Widget _face(PpColors c, Color ink, double height) {
    final TextStyle corner = PpTypography.number.copyWith(
      fontSize: width * 0.26,
      height: 1.0,
      color: ink,
    );
    final Widget index = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(isJoker ? '★' : (rank ?? ''), style: corner),
        ),
        Text(_suitGlyph,
            style: TextStyle(fontSize: width * 0.2, height: 1.0, color: ink)),
      ],
    );

    final Widget centre = isJoker
        ? FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              jokerLabel,
              textAlign: TextAlign.center,
              style: PpTypography.titleSmall.copyWith(
                fontSize: width * 0.17,
                color: ink,
                height: 1.1,
              ),
            ),
          )
        : Text(
            _suitGlyph,
            style: TextStyle(fontSize: width * 0.5, height: 1.0, color: ink),
          );

    return Container(
      padding: EdgeInsets.all(width * 0.08),
      decoration: BoxDecoration(
        color: c.cardFace,
        borderRadius: PpRadii.circular(PpRadii.sm),
        border: Border.all(
          color: highlighted ? c.brandAccent : c.outline,
          width: highlighted ? 3 : 2,
        ),
      ),
      child: Stack(
        children: <Widget>[
          Align(alignment: Alignment.topLeft, child: index),
          Center(child: centre),
          Align(
            alignment: Alignment.bottomRight,
            child: RotatedBox(quarterTurns: 2, child: index),
          ),
        ],
      ),
    );
  }

  Widget _back(PpColors c, double height) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[c.cardBackA, c.cardBackB],
        ),
        borderRadius: PpRadii.circular(PpRadii.sm),
        border: Border.all(color: c.cardFace, width: 3),
      ),
      child: ClipRRect(
        borderRadius: PpRadii.circular(PpRadii.sm - 3),
        child: CustomPaint(
          painter: _BackPatternPainter(c.cardFace.withValues(alpha: 0.22)),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _BackPatternPainter extends CustomPainter {
  const _BackPatternPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    const double step = 12;
    for (double x = -size.height; x < size.width; x += step) {
      canvas.drawLine(
          Offset(x, 0), Offset(x + size.height, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BackPatternPainter oldDelegate) =>
      oldDelegate.color != color;
}
