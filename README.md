# MAFIA — Local Multiplayer Party Game

A polished companion app for playing the traditional Mafia party game with
friends sitting together in the same physical location. The app replaces
paper role cards, manual voting, elimination tracking, and manual game
management. The social game stays face-to-face; the phones handle secrets,
phases, and bookkeeping.

- **Framework:** Flutter / Dart — Android first, iOS compatible from the start
- **Players:** up to 10 in version one
- **Connection:** same local Wi-Fi network or mobile hotspot
- **Internet:** not required during gameplay; no account registration
- **Roles (initial):** Mafia, Doctor, Detective, Villager

This is **not** an online matchmaking, real-time action, or 3D game.

## Current status: Sprint 1 — Foundation

Sprint 1 is project setup and architecture only:

- Flutter project scaffolded for Android and iOS
- Dark gothic theme tokens (black `#000000`, background `#080808`, crimson
  `#F20D24`, dark red `#720010`, white `#FFFFFF`) with serif headings
- Clearly-labelled foundation screen (no fake buttons, no gameplay yet)
- Pure domain vocabulary: `PlayerRole`, `GamePhase`
- Architecture documented in [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)
- Unit and widget tests

Nothing from Sprint 2 onward is implemented yet. Each sprint is built only
after approval of the previous one, and the app stays runnable after every
sprint.

## Run it

Requires the Flutter SDK (stable). Then:

```sh
flutter pub get
flutter run            # on a connected Android device/emulator (or iOS)
```

Verify:

```sh
flutter analyze
flutter test
```

## Sprint 1 test checklist

- [ ] `flutter pub get` completes without errors
- [ ] `flutter analyze` reports no issues
- [ ] `flutter test` passes (domain + widget tests)
- [ ] App launches to the dark “MAFIA / Sprint 1 — Foundation” screen
- [ ] No buttons or controls pretend to start/join a game yet

## Sprint roadmap

1. **Project setup, Flutter foundation and architecture** ← current
2. Splash screen, home screen and visual identity
3. Local room creation and joining
4. Lobby, player management and readiness
5. Role distribution and private role reveal
6. Night phase and secret actions
7. Day phase, voting and tie rules
8. Eliminations, spectator mode and win conditions
9. Local networking reliability, reconnection and host recovery
10. Voice announcements, sound, polish and testing

## Known limitations (Sprint 1)

- No gameplay, rooms, networking, or persistence yet — by design.
- Serif headings use the platform fallback font; a bundled display font and
  decorative vintage borders come with the Sprint 2 visual identity.
- Launcher icons are placeholders: a simple vector diamond on Android and
  empty icon slots on iOS. Real MAFIA icon artwork comes with Sprint 2
  branding.
- The reference image for the visual identity still needs to be added to
  the repo so Sprint 2 can match it exactly.
- Local-network discovery (mDNS/Bonjour, iOS local-network permission,
  hotspot behaviour) is the riskiest unknown and must be proven with two
  real phones early in Sprint 3, with a QR/manual-IP fallback if needed.

## Privacy note

Secret roles, night actions, and Detective results must only ever be shown
to the player they belong to, including on the host's screen. Honest limit:
the host device runs the game server, so it necessarily holds the full
secret state in memory. The UI hides secrets from the host *player*; it
cannot honestly claim cryptographic secrecy from a modified host app. See
`docs/ARCHITECTURE.md`.
