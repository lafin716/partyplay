import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:platform_core/platform_core.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/brand.dart';
import '../../app/providers.dart';
import '../../app/room/room_controller.dart';
import '../../app/router/routes.dart';
import '../splash/splash_screen.dart' show SplashLogo;

/// Main screen (2): create a room, join by QR, resume a saved seat.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  RoomCredentials? _saved;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final ctrl = ref.read(roomControllerProvider.notifier);
    if (ref.read(roomControllerProvider).stage != RoomStage.none) return;
    final saved = await ctrl.savedCredentials();
    if (mounted) setState(() => _saved = saved);
  }

  Future<void> _resume() async {
    setState(() => _saved = null);
    await ref.read(roomControllerProvider.notifier).resumeSaved();
  }

  Future<void> _discard() async {
    await ref.read(roomControllerProvider.notifier).forgetSaved();
    if (mounted) setState(() => _saved = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final settings = ref.watch(settingsProvider);
    final resuming = ref.watch(
        roomControllerProvider.select((s) => s.stage == RoomStage.resuming));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PpBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(PpSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: _ProfileChip(
                              nickname: settings.nickname,
                              avatarId: settings.avatarId,
                              onTap: () => context.push(Routes.profile),
                            ),
                          ),
                        ),
                        PpIconButton(
                          icon: Icons.settings_rounded,
                          semanticLabel: l10n.settings,
                          onPressed: () => context.push(Routes.settings),
                        ),
                      ],
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding:
                            const EdgeInsets.symmetric(vertical: PpSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: PpSpacing.lg),
                            const Center(child: SplashLogo()),
                            const SizedBox(height: PpSpacing.lg),
                            Text(Brand.appName,
                                textAlign: TextAlign.center,
                                style: PpTypography.display
                                    .copyWith(color: c.brandPrimary)),
                            Text(keepAll(l10n.appTagline),
                                textAlign: TextAlign.center,
                                style: PpTypography.title
                                    .copyWith(color: c.textSecondary)),
                            const SizedBox(height: PpSpacing.xl),
                            if (resuming)
                              _ResumingCard(text: l10n.resumeInProgress)
                            else if (_saved != null)
                              _ResumeCard(
                                  onResume: _resume, onDiscard: _discard),
                            const SizedBox(height: PpSpacing.md),
                            PpCard(
                              color: c.surfaceAlt,
                              padding: const EdgeInsets.all(PpSpacing.md),
                              child: Row(
                                children: [
                                  Icon(Icons.wifi_rounded,
                                      color: c.brandSecondary),
                                  const SizedBox(width: PpSpacing.sm),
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
                      ),
                    ),
                    PpButton(
                      label: l10n.createRoom,
                      icon: Icons.add_home_rounded,
                      large: true,
                      fullWidth: true,
                      onPressed:
                          resuming ? null : () => context.push(Routes.create),
                    ),
                    const SizedBox(height: PpSpacing.md),
                    PpButton(
                      label: l10n.joinRoom,
                      icon: Icons.qr_code_scanner_rounded,
                      variant: PpButtonVariant.secondary,
                      large: true,
                      fullWidth: true,
                      onPressed:
                          resuming ? null : () => context.push(Routes.scan),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileChip extends StatelessWidget {
  const _ProfileChip(
      {required this.nickname, required this.avatarId, required this.onTap});

  final String nickname;
  final int avatarId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final label = nickname.isEmpty ? l10n.homeProfileEdit : nickname;
    return Semantics(
      button: true,
      label: '${l10n.homeProfileEdit}: $label',
      excludeSemantics: true,
      child: PpCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(
            PpSpacing.xs, PpSpacing.xs, PpSpacing.md, PpSpacing.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PpAvatar(avatarId: avatarId, semanticLabel: label, size: 40),
            const SizedBox(width: PpSpacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      PpTypography.titleSmall.copyWith(color: c.textPrimary)),
            ),
            const SizedBox(width: PpSpacing.xs),
            Icon(Icons.edit_rounded, size: 16, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.onResume, required this.onDiscard});

  final VoidCallback onResume;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    return PpCard(
      highlighted: true,
      padding: const EdgeInsets.all(PpSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Icon(Icons.history_rounded, color: c.brandPrimary),
            const SizedBox(width: PpSpacing.sm),
            Expanded(
              child: Text(keepAll(l10n.resumeTitle),
                  style: PpTypography.title.copyWith(color: c.textPrimary)),
            ),
          ]),
          const SizedBox(height: PpSpacing.sm),
          Text(keepAll(l10n.resumeBody),
              style: PpTypography.bodySmall.copyWith(color: c.textSecondary)),
          const SizedBox(height: PpSpacing.md),
          Row(children: [
            Expanded(
              child: PpButton(
                  label: l10n.resumeDiscard,
                  variant: PpButtonVariant.ghost,
                  onPressed: onDiscard),
            ),
            const SizedBox(width: PpSpacing.sm),
            Expanded(
              child: PpButton(label: l10n.resumeAction, onPressed: onResume),
            ),
          ]),
        ],
      ),
    );
  }
}

class _ResumingCard extends StatelessWidget {
  const _ResumingCard({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    return PpCard(
      padding: const EdgeInsets.all(PpSpacing.lg),
      child: Row(children: [
        PpLoading(semanticLabel: text, size: 32),
        const SizedBox(width: PpSpacing.md),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(text,
                style: PpTypography.title.copyWith(color: c.textPrimary)),
          ),
        ),
      ]),
    );
  }
}
