# Domino

A double-six dominoes game for Android, built with Flutter. Play head-to-head
against the computer, or four-handed in two partnerships. English and Arabic,
with full right-to-left layout.

<img src="icon.png" width="96" alt="App icon">

## Two tables

**Singles** — the draw game. You against one computer opponent. Seven tiles
each, the remaining fourteen form the boneyard. A player who cannot match
either open end must draw until they can, and may only pass once the boneyard
is dry.

**Partners** — the block game, four seats in two teams. You and the seat
opposite are one team; the left and right seats are the other. All 28 tiles are
dealt, which uses the whole set, so there is no boneyard and a stuck seat
passes at once.

Common to both:

- The first round of a match opens with the highest double in play (or the
  heaviest tile if nobody holds a double). That move is forced, so the app
  plays it. Later rounds are opened freely by whoever won the last one.
- A round ends when a hand is emptied (a *domino*) or every seat passes in
  succession (*blocked*).
- **Scoring** — going out scores the pips left with the opposing team. A
  blocked board is won by the lighter team and scores the difference between
  the two. Equal totals is a draw and scores nothing.
- First team to the match target (50, 100 or 150) wins.

## The opponent

| Level | Behaviour |
| --- | --- |
| Easy | Plays a random legal tile. |
| Medium | Sheds heavy tiles, plays doubles before their suit closes, and keeps a playable tile in hand. |
| Hard | Also tracks which suits each seat has passed on and steers the open ends toward them, while avoiding locking out its own partner. In singles, once the boneyard is empty, it solves the rest of the round exactly with alpha-beta search. |

The AI never reads another hand. The one apparent exception is the singles
endgame: when the boneyard is empty there is exactly one other hand, so every
unseen tile is *provably* in it — a deduction any strong player makes at the
table. That does not generalise to four seats, where unseen tiles are split
three ways, so the exact solver is used only in singles. See
`_bestByDeduction` in [`lib/game/ai_player.dart`](lib/game/ai_player.dart).

## The board

A real domino line turns back on itself when it runs out of table, and this
does the same. The line runs left to right, turns down through a bone laid
crosswise, comes back right to left, and so on. Tile size is chosen so the
whole line is on screen at once — nothing scrolls, so as the line grows it
shrinks. The rack works the same way: the hand always fits the width, however
many tiles drawing from the boneyard has added.

The line is always drawn left-to-right in both languages. It is a row of
physical objects, not a run of text, and mirroring it would swap which end of
the board the player is pointing at.

## Layout

```
lib/
  main.dart                     app entry, language state, portrait lock
  l10n/
    strings.dart                every user-facing string, en + ar
  models/
    domino_tile.dart            DominoTile, PlacedTile, Move, BoardEnd
    game_event.dart             structured play-by-play records
  game/
    game_engine.dart            rules, dealing, legality, scoring  (pure Dart)
    ai_player.dart              move selection + endgame solver    (pure Dart)
    game_controller.dart        turn sequencing, timing, UI state  (ChangeNotifier)
  ui/
    theme.dart                  colours and Material theme
    screens/                    home, game, rules
    widgets/                    tile painter, snaking board, racks
test/
  game_engine_test.dart         singles rules, scoring, AI, 2000-round fuzz
  partners_test.dart            four-seat rules, team scoring, 600-round fuzz
  board_layout_test.dart        the line and rack always fit, at every length
  interaction_test.dart         tapping, end choice, draw/pass, turn locking
  widget_test.dart              menu, both languages, RTL, deal, rules screen
  support/position.dart         shared helper for hand-built positions
```

`game_engine.dart` and `ai_player.dart` have no Flutter dependency, so the
rules and the opponent are testable without a widget tree. The engine emits
structured `GameEvent`s rather than sentences, which is what lets the same
round be narrated in either language. All engine mutation goes through
`GameController`, the only place turn order is sequenced.

Tiles are drawn with a `CustomPainter` rather than images, so they stay crisp
at any size and the APK carries no bitmap assets. The pip grid rotates with the
tile: a six reads as two columns of three upright, three columns of two on its
side. The only dependency outside the SDK is `cupertino_icons`.

## Building

```bash
flutter pub get
flutter test
flutter run
```

Release builds:

```bash
flutter build apk --release
```

That produces a universal APK (~42 MB) at
`build/app/outputs/flutter-apk/app-release.apk`. For a smaller download, split
by ABI — outputs run 12–16 MB each:

```bash
flutter build apk --release --split-per-abi
```

For Play Store upload, build an app bundle instead:

```bash
flutter build appbundle --release
```

> Release builds are currently signed with the debug key, which is fine for
> sideloading and testing. Before publishing, add a real keystore and a
> `signingConfigs` block in `android/app/build.gradle.kts`.

## Language

The app opens in the phone's language — Arabic on an Arabic device, English
otherwise — and the globe button on the menu switches it at any time. Adding a
third language means adding one branch per getter in
[`lib/l10n/strings.dart`](lib/l10n/strings.dart); both readings sit on the same
line so a missing translation is visible without diffing two files.
