# ui_kit

PartyPlay design system: tokens, theme, components, SFX/haptics feedback, and a
dev gallery. Flutter package, pinned to Flutter 3.27.1 / Dart 3.6.

- Tokens: `PpColors` (light/dark), `PpSpacing`, `PpRadii`, `PpShadows`, `PpMotion`, `PpTypography` (bundled Jua font, OFL).
- Theme: `PpTheme.light()` / `PpTheme.dark()`; read tokens with `PpTokens.of(context)`.
- Components: `PpButton`, `PpIconButton`, `PpCard`, `PpChip`, `PpSectionHeader`, `PpCountBadge`,
  `PpPlayingCard`, `PpConnectionBadge`, `PpAvatar`, `PpTextField`, `PpModal` + `showPpBottomSheet` /
  `showPpDialog` / `showPpConfirmDialog`, `PpLoading`, `PpEmptyState`, `showPpToast`, `PpBigTapButton`, `PpBackground`.
- Feedback: `FeedbackService` (`AudioFeedbackService` for real sound/haptics, `SilentFeedbackService` for tests),
  provided through `PpFeedbackScope`.
- Gallery: `PpGallery` renders every component (for dev screens and visual checks).

All user-facing strings are passed in by the caller. The package contains no brand names and no Korean text.

## Usage

```dart
MaterialApp(
  theme: PpTheme.light(),
  home: PpFeedbackScope(
    service: AudioFeedbackService(),
    child: PpBackground(
      child: Center(
        child: PpButton(
          label: 'Start',
          semanticLabel: 'Start game',
          onPressed: () {},
        ),
      ),
    ),
  ),
);
```

See `docs/design/DESIGN_SYSTEM.md` in the repository root for the token table, the component catalog,
the SFX and haptics policy, accessibility rules, and the implemented / planned / unverified status.

## Development

```bash
cd packages/ui_kit
flutter analyze
flutter test
python3 -I ../../tools/sfx/synth.py   # regenerates assets/sfx/*.wav
```
