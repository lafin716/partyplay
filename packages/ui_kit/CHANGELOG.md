# Changelog

## 0.1.0

- Initial design system (T07).
- Tokens: `PpColors` (light/dark, WCAG-checked), `PpSpacing`, `PpRadii`, `PpShadows`, `PpMotion`, `PpTypography`.
- Bundled Jua font (SIL OFL 1.1).
- Theme: `PpTheme.light()`, `PpTheme.dark()`, `PpTokens` ThemeExtension.
- Components: buttons, icon buttons, cards, chips, section header, count badge, playing card, connection badge,
  avatar, text field, modals (bottom sheet, dialog, confirm), loading, empty state, toast, big tap button, background.
- Feedback: `FeedbackService`, `AudioFeedbackService` (audioplayers 6.6.0), `SilentFeedbackService`, `PpFeedbackScope`.
- 12 synthesized SFX WAV files (44.1 kHz, mono, 16-bit, under 600 ms) from `tools/sfx/synth.py`.
- `PpGallery` dev screen.
- Tests: token contrast, SFX asset format, feedback services, component and gallery layout at 320x568 and 412x915
  with text scale 1.0 and 1.5.
- Fix: `PpLoading` dots overflowed their 48dp box (dot size now derived from the available width).
