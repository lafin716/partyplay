# ADR-0004: Ephemeral self-signed wss certificate with fingerprint pinning

- Status: Accepted (2026-12-02). Updated 2026-12-03: release builds require wss (`requireSecureInvites` = `kReleaseMode`); device TLS is Unverified.

## Context
Phones on the same LAN talk directly to the host phone. There is no CA, no server, and no
internet. Plain `ws://` is always available, but when a session should be encrypted, the host
needs a certificate the clients can trust without a CA and without an extra network round-trip.

## Decision
- `HostConfig.secure` makes the host generate a fresh EC P-256 key and a self-signed certificate
  (valid 1 day, CN `partyplay-host`) in memory for each `startHost`. Nothing is written to disk.
- The SHA-256 of the certificate DER, as 64 lowercase hex chars, is returned in `HostEndpoint` and
  carried to clients in the invite (QR) payload.
- Clients set `ConnectTarget.certFingerprint`. The TLS handshake accepts a certificate only if its
  DER fingerprint matches (constant-time comparison). Chain validation and hostname are ignored
  because the pin replaces them.
- Certificate generation uses `basic_utils` (MIT). The fingerprint uses `crypto` (BSD-3-Clause).

## Consequences
- Confidentiality and server authenticity are tied to the invite. Anyone who sees the QR code
  (or whatever channel delivers it) can pin the same certificate, so the invite must be treated as
  a secret for the session lifetime.
- Each host start rotates the certificate, so a stale invite fails with `certificateMismatch`
  instead of silently connecting.
- Mobile platforms must accept a runtime-loaded PEM identity (`SecurityContext`). iOS and Android
  behaviour for SEC1 EC keys is not verified yet (see the package README).
- Plain `ws://` remains the default in debug builds. Release builds require `wss` and reject invites
  that are not secure (`apps/mobile/lib/app/room/room_controller.dart`). Platform network-security
  settings (ATS, cleartext) are set in the app; their effect on real devices is Unverified (T18).
- Mobile SEC1 EC key handling on iOS and Android is still Unverified; the Mac loopback perf run
  (wss join p95 7.50 ms) does not cover devices.
