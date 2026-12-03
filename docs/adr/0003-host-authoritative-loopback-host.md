# ADR-0003: Host-authoritative star, host player joins over loopback

- Status: Accepted (2026-12-02). Updated 2026-12-03: host-ended UI is Planned, not implemented.

## Context
No server/cloud. One phone must own game truth; other phones connect directly. The host is also
a player, and its actions must not bypass validation.

## Decision
- Star topology: the host phone runs `RoomHost` (WebSocket server) and is the single source of truth.
- The host's own UI is a normal `RoomClient` connected to `127.0.0.1` with a per-room `hostSecret`.
  Every action (including host-only lobby commands) flows through the same decode → authenticate →
  serialized queue → validate → commit → broadcast pipeline.
- Identity is the authenticated connection; client-supplied `playerId` is ignored.
- Snapshots are the truth, events are for animation (see `docs/protocols/STATE_SYNC.md`).
- No host migration in MVP: if the host process dies, clients detect it via heartbeat timeout. The
  intended "host ended the game" UI is Planned. The current client behaviour is to go to
  `reconnecting` and retry with backoff.

## Consequences
- Slight overhead (loopback socket) for the host, but one code path for all players.
- A malicious host can cheat (it holds the deck) – documented in `docs/SECURITY.md`.
- The loopback path is the same code path as remote clients (Implemented). The host's loopback
  join is authenticated with `hostSecret`, and that secret is cleared on room close.
