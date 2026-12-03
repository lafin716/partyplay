import 'package:flutter/material.dart';

import '../theme/pp_theme.dart';
import '../tokens/colors.dart';
import '../tokens/motion.dart';
import '../tokens/spacing.dart';
import 'connection_badge.dart';

/// Player avatar: a colour from [PpColors.playerColor] plus an animal glyph,
/// or a caller-provided [image]. The colour is never the only identifier;
/// [semanticLabel] carries the player's name.
class PpAvatar extends StatelessWidget {
  const PpAvatar({
    super.key,
    required this.avatarId,
    required this.semanticLabel,
    this.size = 56,
    this.isCurrentTurn = false,
    this.connection,
    this.badge,
    this.image,
  }) : assert(size >= 32, 'Avatar below 32dp is too small to read');

  /// Stable id from the room; maps to a colour and animal (wraps at 8).
  final int avatarId;
  final String semanticLabel;
  final double size;

  /// Draws a glowing accent ring (whose turn it is).
  final bool isCurrentTurn;

  /// Optional connection dot at the bottom-right.
  final PpConnectionStatus? connection;

  /// Optional top-right slot (e.g. a [PpCountBadge]).
  final Widget? badge;

  /// Optional photo; replaces the animal glyph.
  final ImageProvider? image;

  static const List<String> animals = <String>[
    '🦊',
    '🐻',
    '🐰',
    '🐸',
    '🐼',
    '🐯',
    '🐨',
    '🐵'
  ];

  Color _connectionColor(PpColors c, PpConnectionStatus s) {
    switch (s) {
      case PpConnectionStatus.connected:
        return c.connected;
      case PpConnectionStatus.reconnecting:
        return c.reconnecting;
      case PpConnectionStatus.disconnected:
        return c.disconnected;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    final Color fill = c.playerColor(avatarId);
    final String animal = animals[avatarId.abs() % animals.length];

    final Widget face = image != null
        ? Image(image: image!, width: size, height: size, fit: BoxFit.cover)
        : Center(
            child: MediaQuery.withNoTextScaling(
              child: Text(animal,
                  style: TextStyle(fontSize: size * 0.52, height: 1.0)),
            ),
          );

    return Semantics(
      label: semanticLabel,
      image: true,
      child: ExcludeSemantics(
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Positioned.fill(
                child: AnimatedContainer(
                  duration: PpMotion.adapt(context, PpMotion.normal),
                  curve: PpMotion.standard,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fill,
                    border: Border.all(
                      color: isCurrentTurn ? c.brandAccent : c.surface,
                      width: isCurrentTurn ? 4 : 3,
                    ),
                    boxShadow: isCurrentTurn
                        ? PpShadows.glow(c.brandAccent)
                        : PpShadows.soft(c.shadowInk),
                  ),
                  child: ClipOval(child: face),
                ),
              ),
              if (connection != null)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: size * 0.28,
                    height: size * 0.28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _connectionColor(c, connection!),
                      border: Border.all(color: c.surface, width: 2),
                    ),
                  ),
                ),
              if (badge != null) Positioned(top: -6, right: -6, child: badge!),
            ],
          ),
        ),
      ),
    );
  }
}
