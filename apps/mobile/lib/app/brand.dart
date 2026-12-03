/// Single source of truth for product branding. Rename the product here
/// (plus the native display names listed in README "Renaming the brand").
class Brand {
  const Brand._();

  static const String appName = 'PartyPlay';
  static const String tagline = '모두 함께, 한 자리에서';

  /// Shown in Settings. Keep in sync with pubspec.yaml `version`.
  static const String version = '1.0.0';

  /// URI scheme used in QR invites (must match packages/protocol QrInvite).
  static const String inviteScheme = 'partyplay';
}
