import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/brand.dart';
import '../../app/providers.dart';
import '../../app/router/routes.dart';
import '../common/screen_frame.dart';

/// Settings (screen 16): profile shortcut, sound, haptics, language, about.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final s = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final languages = <(String?, String)>[
      (null, l10n.languageSystem),
      ('ko', l10n.languageKo),
      ('en', l10n.languageEn),
      ('vi', l10n.languageVi),
    ];
    return ScreenFrame(
      title: l10n.settingsTitle,
      onBack: () => context.canPop() ? context.pop() : context.go(Routes.home),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PpSectionHeader(title: l10n.settingsProfile),
          const SizedBox(height: PpSpacing.sm),
          PpCard(
            onTap: () => context.push(Routes.profile),
            semanticLabel: '${l10n.settingsProfile}: ${s.nickname}',
            child: Row(
              children: [
                PpAvatar(
                    avatarId: s.avatarId, semanticLabel: s.nickname, size: 48),
                const SizedBox(width: PpSpacing.md),
                Expanded(
                  child: Text(s.hasProfile ? s.nickname : '?',
                      style: PpTypography.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                Icon(Icons.chevron_right_rounded, color: c.textMuted),
              ],
            ),
          ),
          const SizedBox(height: PpSpacing.xl),
          PpCard(
            padding: const EdgeInsets.symmetric(
                horizontal: PpSpacing.md, vertical: PpSpacing.xs),
            child: Column(
              children: [
                _SwitchRow(
                  icon: Icons.volume_up_rounded,
                  label: l10n.settingsSound,
                  value: s.soundOn,
                  onChanged: (v) =>
                      notifier.update((x) => x.copyWith(soundOn: v)),
                ),
                Divider(height: 1, color: c.surfaceAlt),
                _SwitchRow(
                  icon: Icons.vibration_rounded,
                  label: l10n.settingsHaptics,
                  value: s.hapticsOn,
                  onChanged: (v) =>
                      notifier.update((x) => x.copyWith(hapticsOn: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: PpSpacing.xl),
          PpSectionHeader(title: l10n.settingsLanguage),
          const SizedBox(height: PpSpacing.sm),
          Wrap(
            spacing: PpSpacing.sm,
            runSpacing: PpSpacing.sm,
            children: [
              for (final (code, label) in languages)
                PpChip(
                  label: label,
                  selected: s.localeCode == code,
                  icon: s.localeCode == code ? Icons.check_rounded : null,
                  onTap: () => notifier
                      .update((x) => x.copyWith(localeCode: () => code)),
                ),
            ],
          ),
          const SizedBox(height: PpSpacing.xl),
          PpSectionHeader(title: l10n.settingsAbout),
          const SizedBox(height: PpSpacing.sm),
          PpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Brand.appName, style: PpTypography.title),
                const SizedBox(height: PpSpacing.xs),
                Text(keepAll(l10n.settingsVersion(Brand.version)),
                    style: PpTypography.bodySmall
                        .copyWith(color: c.textSecondary)),
                const SizedBox(height: PpSpacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.wifi_off_rounded, size: 18, color: c.textMuted),
                    const SizedBox(width: PpSpacing.sm),
                    Expanded(
                      child: Text(keepAll(l10n.settingsOffline),
                          style: PpTypography.bodySmall
                              .copyWith(color: c.textSecondary)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    return MergeSemantics(
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            Icon(icon, color: c.brandPrimary),
            const SizedBox(width: PpSpacing.md),
            Expanded(child: Text(label, style: PpTypography.body)),
            Switch.adaptive(
              value: value,
              activeColor: c.brandPrimary,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
