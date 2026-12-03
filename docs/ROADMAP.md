# Roadmap

| Stage | Content | Status |
|---|---|---|
| MVP | See `MVP_SCOPE.md`. Core rooms, Joker, LAN transport, limits, and sim/emulator play are Implemented; real-device matrix is BLOCKED | In progress – `PROGRESS.md` |
| Next | Real-device matrix (Android↔iOS, hotspot, 8 players); tune heartbeat/grace from measurements. Blocked: no physical devices (T18) | Planned (BLOCKED) |
| Next | Nearby Connections transport (`transport_nearby`, ADR-0007) with LAN WebSocket fallback: implemented in code, not device-tested. Next: prove Android↔iOS interop and the auto-accept fix on real phones (T18, BLOCKED) | Implemented (code), Unverified (devices) |
| Next | Joker settings UI: joker count, start player, direction, manual pair removal. Not found in the code review for this docs pass | Planned |
| Next | Host-ended and room-ended UI states (client currently goes to `reconnecting`); always-on sessionId check; kick hardening (SECURITY.md items 1, 4) | Planned |
| Later | More games: card (Hearts-lite), party (liar/vote), realtime minigames (optional Flame) | Planned |
| Later | Spectator mode, rematch stats per room, tutorial animations | Planned |
| Not planned | Host migration, internet play, accounts (see MVP_SCOPE out-of-scope) | — |

Status keys: Implemented / Planned / Unverified. Per-task evidence lives in `PROGRESS.md`.
