import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/room/room_controller.dart';
import '../../app/router/routes.dart';
import '../common/screen_frame.dart';

/// Whether the scan screen opens the camera. Widget tests and screenshot
/// runs override this to false (no camera plugin on the test host).
final scanCameraEnabledProvider = Provider<bool>((ref) => true);

/// QR scan (screen 4). The first payload that looks like an invite starts a
/// join; repeated detections of the same code are ignored so a QR held in
/// front of the camera never opens a second connection. Manual entry is the
/// fallback when the camera is denied or unavailable.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  MobileScannerController? _scanner;
  final _manual = TextEditingController();
  bool _manualMode = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    if (ref.read(scanCameraEnabledProvider)) {
      _scanner = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
    } else {
      _manualMode = true;
    }
  }

  @override
  void dispose() {
    _scanner?.dispose();
    _manual.dispose();
    super.dispose();
  }

  Future<void> _join(String raw) async {
    final text = raw.trim();
    if (_started || text.isEmpty) return;
    setState(() => _started = true);
    await _scanner?.stop();
    // The router moves to the lobby on success or to the failed screen.
    await ref.read(roomControllerProvider.notifier).joinRoom(text);
    if (mounted) setState(() => _started = false);
  }

  void _onDetect(BarcodeCapture capture) {
    for (final b in capture.barcodes) {
      final v = b.rawValue;
      if (v != null && v.isNotEmpty) {
        _join(v);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final joining = _started ||
        ref.watch(roomControllerProvider).stage == RoomStage.joining;
    return ScreenFrame(
      title: l10n.scanTitle,
      onBack: joining
          ? null
          : () => context.canPop() ? context.pop() : context.go(Routes.home),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (joining)
            Padding(
              padding: const EdgeInsets.only(top: PpSpacing.xxl * 2),
              child: Column(
                children: [
                  PpLoading(semanticLabel: l10n.scanJoining, size: 64),
                  const SizedBox(height: PpSpacing.lg),
                  Text(keepAll(l10n.scanJoining),
                      textAlign: TextAlign.center, style: PpTypography.title),
                ],
              ),
            )
          else ...[
            if (!_manualMode && _scanner != null) ...[
              AspectRatio(
                aspectRatio: 1,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: ColoredBox(
                    color: Colors.black,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        MobileScanner(
                          controller: _scanner,
                          onDetect: _onDetect,
                          errorBuilder: (context, error, _) =>
                              _CameraError(error: error),
                        ),
                        IgnorePointer(child: _Viewfinder(color: c.brandAccent)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: PpSpacing.lg),
              Text(keepAll(l10n.scanHint),
                  textAlign: TextAlign.center,
                  style: PpTypography.body.copyWith(color: c.textSecondary)),
              const SizedBox(height: PpSpacing.lg),
              Center(
                child: PpButton(
                  label: l10n.scanManualEntry,
                  icon: Icons.keyboard_rounded,
                  variant: PpButtonVariant.ghost,
                  onPressed: () => setState(() => _manualMode = true),
                ),
              ),
            ] else ...[
              PpCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Icon(Icons.keyboard_rounded, color: c.brandPrimary),
                      const SizedBox(width: PpSpacing.sm),
                      Expanded(
                          child: Text(keepAll(l10n.scanManualEntry),
                              style: PpTypography.title)),
                    ]),
                    const SizedBox(height: PpSpacing.sm),
                    Text(keepAll(l10n.scanManualHint),
                        style: PpTypography.bodySmall
                            .copyWith(color: c.textSecondary)),
                    const SizedBox(height: PpSpacing.md),
                    PpTextField(
                      label: l10n.scanManualEntry,
                      controller: _manual,
                      hint: 'partyplay://join?...',
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.go,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: _join,
                    ),
                    const SizedBox(height: PpSpacing.md),
                    PpButton(
                      label: l10n.scanJoinAction,
                      icon: Icons.login_rounded,
                      fullWidth: true,
                      onPressed: _manual.text.trim().isEmpty
                          ? null
                          : () => _join(_manual.text),
                    ),
                  ],
                ),
              ),
              if (_scanner != null) ...[
                const SizedBox(height: PpSpacing.md),
                Center(
                  child: PpButton(
                    label: l10n.scanTitle,
                    icon: Icons.qr_code_scanner_rounded,
                    variant: PpButtonVariant.ghost,
                    onPressed: () => setState(() => _manualMode = false),
                  ),
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.error});

  final MobileScannerException error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(PpSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
                denied
                    ? Icons.no_photography_rounded
                    : Icons.videocam_off_rounded,
                color: Colors.white,
                size: 48),
            const SizedBox(height: PpSpacing.md),
            Text(
                keepAll(denied
                    ? l10n.scanCameraDenied
                    : l10n.scanCameraUnavailable),
                textAlign: TextAlign.center,
                style: PpTypography.body.copyWith(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

/// Four rounded corner brackets around the scan area.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _ViewfinderPainter(color));
}

class _ViewfinderPainter extends CustomPainter {
  _ViewfinderPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = size.shortestSide * 0.16;
    final r =
        Rect.fromLTRB(inset, inset, size.width - inset, size.height - inset);
    final len = r.width * 0.18;
    final p = Paint()
      ..color = color
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final (corner, dx, dy) in [
      (r.topLeft, 1.0, 1.0),
      (r.topRight, -1.0, 1.0),
      (r.bottomLeft, 1.0, -1.0),
      (r.bottomRight, -1.0, -1.0),
    ]) {
      canvas.drawLine(corner, corner.translate(len * dx, 0), p);
      canvas.drawLine(corner, corner.translate(0, len * dy), p);
    }
  }

  @override
  bool shouldRepaint(_ViewfinderPainter old) => old.color != color;
}
