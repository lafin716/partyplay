# PartyPlay Design System (`packages/ui_kit`)

Owner: agent-ui (T07). Package: `packages/ui_kit` (Flutter 3.27.1 / Dart 3.6.0).

Visual direction: polished, cute, casual party-game. Rounded shapes, chunky press depth, bright brand colours on
a soft gradient. Designed for 375x667 phones and wider screens, text scale 1.0 to 1.5, 48dp minimum touch targets.

Status legend: **Implemented** (in code and covered by tests), **Planned** (not built yet), **Unverified** (built,
but not yet checked on a device or against the spec).

---

## 1. Principles

1. Tokens first. Colours, spacing, radii, shadows, motion and type come from `PpColors`, `PpSpacing`, `PpRadii`,
   `PpShadows`, `PpMotion` and `PpTypography`. Components do not hard-code values.
2. Branding lives outside the kit. No brand names, no product copy, no Korean text inside `ui_kit`. Callers pass
   every label.
3. Accessibility is a default, not an option. Every interactive widget meets 48dp, carries a semantic label, and
   does not overflow at text scale 1.5.
4. Feedback is injected. Sound and haptics go through `FeedbackService`, provided by `PpFeedbackScope`. There are no
   global singletons.

## 2. Tokens

### 2.1 Colour (`lib/src/tokens/colors.dart`, `PpColors.light` / `PpColors.dark`)

| Group | Tokens | Light | Notes |
|---|---|---|---|
| Brand | `brandPrimary` / `onBrandPrimary` | `#6A2EE8` / `#FFFFFF` | Primary actions |
| Brand | `brandSecondary` / `onBrandSecondary` | `#FF5C8A` / `#1E1338` | Danger-adjacent accent, big-tap colour |
| Brand | `brandAccent` / `onBrandAccent` | `#FFC83D` / `#1E1338` | Highlights |
| Background | `backgroundTop` / `Mid` / `Bottom`, `patternDot` | `#FFF1E6`, `#F4EEFF`, `#E6F4FF` | `PpBackground` gradient |
| Surface | `surface`, `surfaceAlt`, `surfaceMuted`, `outline`, `outlineStrong` | `#FFFFFF`, `#FBF9FF`, `#F0EAFB`, `#DCD2F2`, `#9C8BC4` | Cards, fields |
| Text | `textPrimary` / `textSecondary` / `textMuted` / `textOnInverse` | `#1E1338` / `#5A4E7A` / `#6B6288` / `#FFFFFF` | All pass 4.5:1 on every surface |
| Status | `success` / `onSuccess`, `warning` / `onWarning`, `danger` / `onDanger` | `#0B7F4D` / `#FFFFFF`, `#F5B000` / `#1E1338`, `#D92D3F` / `#FFFFFF` | Fill + on-fill pairs |
| Connection | `connected`, `reconnecting`, `disconnected` | `#0B7F4D`, `#B86E00`, `#D92D3F` | Graphics, 3:1 minimum |
| Players | `players` (8 colours) | coral, orange, green, teal, blue, violet, pink, brown | `playerColor(avatarId)` wraps at 8 |
| Cards | `cardRed`, `cardBlack`, `cardFace`, `cardBackA`, `cardBackB`, `joker` | see file | Playing-card art |
| Overlay | `scrim`, `shadowInk` | `#661E1338`, `#1E1338` | Modal scrim, shadow base |

Dark palette: same token names with a dark background (`#2A1B3D` to `#101A33`). Text and status pairs were checked
against the same WCAG thresholds.

Helpers: `onColor(bg)` picks ink or white by contrast. `contrastRatio(a, b)` and `relativeLuminance(c)` are exported
and used by the tests.

### 2.2 Spacing, radii, shadows

- `PpSpacing` (4pt grid): `xs` 4, `sm` 8, `md` 12, `lg` 16, `xl` 24, `xxl` 32, `xxxl` 48, `huge` 64,
  `touchTarget` 48.
- `PpRadii`: `sm` 10, `md` 16, `lg` 22, `xl` 28, `pill` 999, and `circular(r)`.
- `PpShadows`: `soft`, `lifted`, `chunky(edge, depth: 5)` (pressed-look bottom edge), `glow`.

### 2.3 Typography (`PpTypography`, font family `Jua`, package `ui_kit`)

| Style | Size | Use |
|---|---|---|
| `display` | 44 | Hero titles |
| `headline` | 32 | Screen titles |
| `title` | 24 | Section titles |
| `titleSmall` | 20 | Card titles |
| `body` | 17 | Body and button labels |
| `bodySmall` | 15 | Secondary text |
| `label` | 17 | Form labels |
| `caption` | 13 | Captions (use sparingly) |
| `number` | 36 | Tabular numerals (scores, counts) |
| `numberSmall` | 20 | Tabular numerals, compact |

`PpTypography.textTheme(textColor:, mutedColor:)` builds a Material `TextTheme`.

### 2.4 Motion (`PpMotion`)

| Token | Value |
|---|---|
| `fast` / `normal` / `slow` | 120 ms / 220 ms / 400 ms |
| `cardFlight` | 550 ms |
| `standard` / `emphasized` / `bounce` | easeOutCubic / Cubic(0.2, 0, 0, 1) / easeOutBack |
| `pressScale` | 0.94 |

`PpMotion.reduced(context)` reads `MediaQuery.disableAnimations`. `PpMotion.adapt(context, d)` returns
`Duration.zero` when reduce-motion is on. Components that loop (loading dots, connection pulse) stop under reduce-motion.

## 3. Theme

- `PpTheme.light()` and `PpTheme.dark()` return `ThemeData` (Material 3) with a `PpTokens` ThemeExtension.
- Read tokens with `PpTokens.of(context).colors`. `PpTokens.fallback` is the light palette.
- Splash is InkSparkle. SnackBars float. AppBars are transparent.

## 4. Component catalog

| Component | Key parameters | Notes |
|---|---|---|
| `PpButton` | `label`, `onPressed` (null = disabled), `variant` (primary, secondary, ghost, danger), `large`, `loading`, `icon`, `fullWidth`, `semanticLabel`, `haptic`, `sound`, `feedback` | Min height 52 (64 when large). Disabled opacity 0.45. |
| `PpIconButton` | `icon`, `semanticLabel` (required), `onPressed` (required), `variant` (tonal, ghost), `size` (>= 48), `haptic`, `sound`, `feedback` | Hit area at least 48. |
| `PpCard` | `child`, `padding`, `color`, `onTap`, `highlighted`, `semanticLabel` | |
| `PpChip` | `label`, `icon`, `selected`, `onTap`, `color`, `semanticLabel` | |
| `PpSectionHeader` | `title`, `trailing` | Marked as header. |
| `PpCountBadge` | `count`, `color`, `max` (99), `hideWhenZero` | Single semantic node. |
| `PpPlayingCard` | `suit`, `rank`, `isJoker`, `jokerLabel`, `faceUp`, `width` (>= 40, height = 1.4 x width), `highlighted`, `selected`, `semanticLabel` | Card back is a CustomPaint pattern. Glyphs ignore text scale. |
| `PpConnectionBadge` | `status` (connected, reconnecting, disconnected), `label`, `icon` | Pulses while reconnecting (not under reduce-motion). |
| `PpAvatar` | `avatarId`, `semanticLabel`, `size` (>= 32), `isCurrentTurn`, `connection`, `badge`, `image` | Emoji animal set (8). Glyph ignores text scale. |
| `PpTextField` | `label`, `controller`, `focusNode`, `hint`, `errorText`, `onChanged`, `onSubmitted`, `maxLength`, `keyboardType`, `textInputAction`, `autofocus`, `enabled` | |
| `PpModal` | `title`, `child`, `actions` | Used by the helpers below. |
| `showPpBottomSheet<T>` | `context`, `builder`, `isDismissible` | |
| `showPpDialog<T>` | `context`, `builder`, `barrierDismissible` | |
| `showPpConfirmDialog` | `context`, `title`, `message`, `confirmLabel`, `cancelLabel`, `danger` | Returns `Future<bool>`. |
| `PpLoading` | `semanticLabel`, `size` (48) | Three bouncing dots, live region. |
| `PpEmptyState` | `title`, `message`, `icon`, `action` | |
| `showPpToast` | `context`, `message`, `tone` (neutral, success, warning, danger), `icon`, `duration` (3 s) | SnackBar. |
| `PpBigTapButton` | `label`, `onPressed`, `semanticLabel`, `color`, `pulse`, `size` (>= 96, default 120), `haptic` (heavy), `sound`, `feedback` | Main "tap to act" control. |
| `PpBackground` | `child`, `dotSpacing` (28) | Gradient plus dot pattern. |
| `PpGallery` | `dark` | Dev screen that shows every component in light or dark. |

## 5. Feedback: sound and haptics

### 5.1 API

- `FeedbackService` (abstract): `play(Sfx)`, `haptic(Haptic)`, `soundEnabled` and `hapticsEnabled` (get/set), `dispose()`.
- `AudioFeedbackService`: production service. `audioplayers` 6.6.0 with a pool of `lowLatency` players (default 3)
  and `BytesSource` loaded from the bundled asset. Haptics go through `HapticFeedback`. Failures are logged with
  `debugPrint` and swallowed, so feedback never breaks a tap.
- `SilentFeedbackService`: test double. It records `played` and `hapticsRequested` in order, even when a flag is
  off. Use it in tests and in the gallery.
- `PpFeedbackScope(service:, child:)`: InheritedWidget. Components look it up with `FeedbackService` from context.

### 5.2 Sound cues

`Sfx` values and files (`assets/sfx/*.wav`, 44.1 kHz, mono, 16-bit, peak 0.5, all under 600 ms, synthesized by
`tools/sfx/synth.py`):

`tap`, `join`, `cardFlip`, `cardDraw`, `cardLost`, `pairRemoved`, `turnStart`, `finished`, `win`, `lose`, `error`,
`countdown`.

### 5.3 Haptics

| `Haptic` | Platform call |
|---|---|
| `light` | `lightImpact` |
| `medium` | `mediumImpact` |
| `heavy` | `heavyImpact` |
| `selection` | `selectionClick` |
| `success` | two light impacts, 90 ms apart |
| `warning` | heavy, then medium |

### 5.4 Silent-mode and user toggle policy

- The user's sound and haptics toggles (`soundEnabled`, `hapticsEnabled`) are owned by the app. `AudioFeedbackService`
  checks them before playing or vibrating. `SilentFeedbackService` records the request regardless of the flag, so
  tests can assert on intent.
- Default: sound on, haptics on. Planned: the app stores the user's choice and sets the flags at start-up (the kit only exposes the flags).
- Device silent switch: the audio session is not configured yet (see Unverified). Planned: game cues follow the
  iOS ringer/silent switch policy, decided with the audio session setup.

## 6. Accessibility rules

1. Every interactive widget has a `semanticLabel` (or a visible label that is passed through). Decorative glyphs
   are excluded from semantics.
2. Touch targets are at least 48dp. Covered by tests for `PpButton` and `PpIconButton`.
3. Text: body text pairs at least 4.5:1, graphics and status at least 3:1 (`tokens_test.dart`).
4. Text scale 1.0 and 1.5 must not overflow at 320x568 or 412x915 (`gallery_test.dart`). Glyph-only widgets
   (cards, avatars, badges) run with `MediaQuery.withNoTextScaling` so the glyphs stay in shape.
5. Reduce-motion (`MediaQuery.disableAnimations`) disables loops and shortens transitions.
6. Safe areas are the caller's job for full-screen layouts. `PpBackground` does not add padding.

## 7. Status

### Implemented

- Tokens: colours (light and dark), spacing, radii, shadows, motion, typography (Jua bundled).
- Theme: `PpTheme.light()`, `PpTheme.dark()`, `PpTokens` ThemeExtension.
- All components in section 4, plus the `PpGallery` dev screen.
- Feedback: `FeedbackService`, `AudioFeedbackService` (audioplayers 6.6.0), `SilentFeedbackService`, `PpFeedbackScope`.
- 12 SFX files, generated by `tools/sfx/synth.py`.
- Tests (`flutter test`, 31 passing): WCAG pairs for text and graphics in both palettes, 8 distinct player colours,
  spacing on the 4pt grid, SFX asset format and duration, feedback recording and haptic gating, gallery and
  component layout at 320x568 and 412x915 with text scale 1.0 and 1.5, touch targets, button callbacks, confirm
  dialog result, semantic labels.
- `flutter analyze` clean.

### Planned

- Configure the audio session (`AudioContext`) for iOS silent-switch and mixing behaviour.
- Replace the emoji avatar set with Codex-generated art (images via the `codex-image` skill only).
- Card-face and joker art (Codex-generated).
- Golden or screenshot tests for the gallery in light and dark.
- Animated card flight using `PpMotion.cardFlight` in `game_joker_ui` (outside this package).
- Localisation hooks for component strings (callers pass strings today, so this is low priority).

### Unverified

- iOS silent switch and audio mixing: `AudioContext` is not configured, so behaviour on device is unknown.
- `lowLatency` audioplayers mode on Android: not measured on a device.
- `BytesSource` playback latency on a physical device.
- Haptics on physical iOS and Android devices.
- Package font resolution (`packages/ui_kit/Jua`) in a consuming app at runtime, not only in tests.
- Emoji rendering in avatars: whether the Jua font falls back to the platform emoji font on device.
- Text scale 1.5 on real devices. The tests use `MediaQuery` overrides, not device settings.
- Dark palette on device: contrast is checked numerically, not by eye.
