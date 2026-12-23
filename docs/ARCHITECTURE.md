# MAFIA — Architecture

Status: Sprint 1 (foundation). This document records the intended design so
later sprints implement against it instead of improvising. Anything marked
“later sprint” is **not implemented yet**.

## Core model: host as game master

One player's phone is the **host** and runs the authoritative game session
(the server). Every other phone is a client that shows only that player's
private view and submits that player's actions. There is no internet
server, no account, and no matchmaking; devices meet on the same Wi-Fi
network or a mobile hotspot.

Two concerns must stay separate:

- **Game authority** — which device holds the authoritative state.
- **Network provider** — which device provides the Wi-Fi/hotspot.

They are usually the same phone, but the design must not assume it.

## Layers

```
lib/
  main.dart            entry point only
  app/                 app shell and screens (presentation)
  core/theme/          colour tokens and ThemeData
  domain/              pure Dart game vocabulary and, later, the rules
                       engine — no UI, networking, or storage imports
  networking/          (Sprint 3+) local transport, discovery, sync
  data/                (later) local persistence of recoverable state
```

Rules:

- `domain/` never imports Flutter UI, networking, or storage. The rules
  engine must be unit-testable with no devices connected.
- UI renders a **per-player view** it is given; it never receives the full
  secret state and filters it locally.
- Networking transports validated intents (“vote for X”) and per-player
  views; it does not decide game rules.
- Avoid third-party dependencies unless a sprint proves one is needed.

## Per-player filtered views (privacy)

The host must **never broadcast the full game state**. For each player it
builds a personalised view containing only what that player may see:

- their own role and legal targets,
- public information (alive/eliminated, phase, announcements),
- their own private results (e.g. Detective investigation).

The host player's own screen is built the same way, so the host does not
see other players' roles or night actions in the UI.

**Trust limitation (honest):** the host device holds the full secret state
to run the game. A modified host app could inspect it. We protect secrets
from honest players and from the host's UI; we do not claim cryptographic
secrecy from the host device. Logs and notifications must never contain
secret roles or private actions.

Eliminated players become spectators: no voting, no night actions, and no
access to living players' secrets until the match ends.

## Game state (later sprints)

A structured, validated state machine tracks: room, players, assigned
roles, alive/eliminated status, current phase, submitted actions, votes,
history, and win conditions.

- Phase transitions are explicit and validated; illegal actions are
  rejected (wrong phase, eliminated player, duplicate action/vote).
- Votes cannot be changed after submission.
- Enough state is persisted locally to recover from ordinary app
  interruptions (backgrounding, restart).
- Reconnection must prove identity with a persistent per-player token
  stored on the player's device — a display name is not identity.

## Networking direction (Sprint 3+, reliability in Sprint 9)

- Local Wi-Fi / mobile hotspot only; gameplay needs no internet.
- Discovery is the riskiest unknown: mDNS/Bonjour behaviour, iOS
  local-network permission, Android hotspot client isolation, and changing
  IP addresses all need proof on **two real phones** at the start of
  Sprint 3. Plan a fallback join path (QR code and/or manual IP + room
  code) from the beginning.
- Connection monitoring and game-state resync on reconnect.
- Host failure: pause the game and attempt a controlled transfer of
  authority to another connected player. If automatic recovery is not
  reliable, ship a clear manual recovery flow rather than losing the
  match. Host migration is expected to be the hardest feature in the app.

## Two reveal modes

1. **Private reveal** — each player sees their role on their own phone.
2. **Pass-the-phone** — one device shows one role at a time, hiding it
   before the next player receives the phone.

Pass-the-phone is a separate single-device flow. It shares the domain
rules, but not the lobby/networking UI, and should be treated as its own
mode rather than a toggle on the multiplayer flow.

## Announcements

Text announcements always; optional voice announcements played from the
**host device only**, so ten phones never talk at once. Offline TTS quality
varies by device and must be tested on real hardware (Sprint 10).

## Open decisions to settle before the relevant sprint

- Minimum player count and suggested role distribution per player count.
- Multiple Mafia: how is the single night target agreed (first submission,
  majority, unanimous)? What do other Mafia see while choosing?
- Doctor: self-save allowed? Same target two nights in a row?
- Is an eliminated player's role revealed publicly, and when?
- Win-check timing (after night kill vs. after day vote; Mafia parity).
- Discussion/voting timers, if any.
- Exact visual reference image (to be added to the repo for Sprint 2).
