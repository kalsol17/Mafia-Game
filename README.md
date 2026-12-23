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

## Current status: Sprint 2 — Splash, home & visual identity

- Sprint 1: Flutter project (Android/iOS), architecture, domain vocabulary
  (`PlayerRole`, `GamePhase`), theme tokens — black `#000000`, background
  `#080808`, crimson `#F20D24`, dark red `#720010`, white `#FFFFFF`
- Sprint 2: animated splash screen, home screen, reusable vintage frame /
  emblem / menu-button widgets, and a working "How to Play" rules screen
- Create Game / Join Game are visibly disabled with a "Sprint 3" badge and
  Settings with a "Later" badge — no fake buttons
- Architecture documented in [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)
- Unit and widget tests

Nothing from Sprint 3 onward is implemented yet. Each sprint is built only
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

## Sprint 2 test checklist

- [ ] `flutter pub get` completes without errors
- [ ] `flutter analyze` reports no issues
- [ ] `flutter test` passes (domain + widget tests)
- [ ] App opens on the MAFIA splash screen, then continues to home
      (tapping the splash skips it)
- [ ] Home shows Create/Join disabled with "Sprint 3" badges
- [ ] "How to Play" opens the rules and back navigation works
- [ ] Layout looks right on a real Android phone (portrait)

## Sprint roadmap

1. Project setup, Flutter foundation and architecture ✅
2. **Splash screen, home screen and visual identity** ← current
3. Local room creation and joining
4. Lobby, player management and readiness
5. Role distribution and private role reveal
6. Night phase and secret actions
7. Day phase, voting and tie rules
8. Eliminations, spectator mode and win conditions
9. Local networking reliability, reconnection and host recovery
10. Voice announcements, sound, polish and testing

## Known limitations (Sprint 2)

- No gameplay, rooms, networking, or persistence yet — by design.
- Serif headings use the platform fallback font; a bundled display font
  can replace it in a later polish pass.
- Launcher icons are still placeholders: a simple vector diamond on
  Android and empty icon slots on iOS.
- The visual identity was built from the written spec (palette, gothic
  vintage style) because the reference image has not been added to the
  repo yet; send it and the identity can be matched more closely.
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
