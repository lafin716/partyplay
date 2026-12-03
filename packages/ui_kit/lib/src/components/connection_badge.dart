import 'package:flutter/material.dart';

import '../theme/pp_theme.dart';
import '../tokens/motion.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Link state between a client and the host.
enum PpConnectionStatus { connected, reconnecting, disconnected }

/// Pill showing the connection state. The text label is caller-supplied (localised),
/// so the icon and colour are never the only signal.
class PpConnectionBadge extends StatefulWidget {
  const PpConnectionBadge({
    super.key,
    required this.status,
    required this.label,
    this.icon,
  });

  final PpConnectionStatus status;

  /// Visible and announced text, e.g. "Connected".
  final String label;

  /// Overrides the default icon for [status].
  final IconData? icon;

  @override
  State<PpConnectionBadge> createState() => _PpConnectionBadgeState();
}

class _PpConnectionBadgeState extends State<PpConnectionBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant PpConnectionBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final bool shouldPulse = widget.status == PpConnectionStatus.reconnecting &&
        !PpMotion.reduced(context);
    if (shouldPulse) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  IconData get _defaultIcon {
    switch (widget.status) {
      case PpConnectionStatus.connected:
        return Icons.wifi_rounded;
      case PpConnectionStatus.reconnecting:
        return Icons.sync_rounded;
      case PpConnectionStatus.disconnected:
        return Icons.wifi_off_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    final Color tone = switch (widget.status) {
      PpConnectionStatus.connected => c.connected,
      PpConnectionStatus.reconnecting => c.reconnecting,
      PpConnectionStatus.disconnected => c.disconnected,
    };

    return Semantics(
      label: widget.label,
      container: true,
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(
              horizontal: PpSpacing.md, vertical: PpSpacing.xs),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: PpRadii.circular(PpRadii.pill),
            border: Border.all(color: tone, width: 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AnimatedBuilder(
                animation: _pulse,
                builder: (BuildContext context, Widget? child) => Opacity(
                  opacity: widget.status == PpConnectionStatus.reconnecting
                      ? 0.45 + 0.55 * _pulse.value
                      : 1,
                  child: child,
                ),
                child: Icon(widget.icon ?? _defaultIcon, size: 18, color: tone),
              ),
              const SizedBox(width: PpSpacing.xs),
              Flexible(
                child: Text(
                  widget.label,
                  overflow: TextOverflow.ellipsis,
                  style: PpTypography.caption.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
