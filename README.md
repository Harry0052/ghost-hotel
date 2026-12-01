# Ghost Hotel

**[Play it in your browser](https://harry0052.github.io/ghost-hotel/)**: on a computer it runs inside a phone frame (use the mouse as a finger); on a phone it opens full screen. No install, nothing to sign up for.


An original cosy story-and-management game for phones, built with **Godot 4.7** and GDScript.

An old hotel creaks back to life, and its guests are friendly ghosts, each
with one unfinished story. Read a guest's card, then drag them to the room
that has everything they need and nothing they can't stand. In their room,
help with a small memory: put old photos in order, or find the one thing their
story asks for. When you get it right, the guest glows, moves on, and leaves a
keepsake behind. Their gratitude restores the next floor, then furnishes the
lobby.

There are nine guests and nine rooms on three floors, plus a journal of every
story and keepsake.

Portrait only, and fully offline. There are no accounts, ads, analytics or purchases.

| A hotel for ghosts | Three guests arrive | Every guest has a story | Find the right room | A little memory puzzle | A glowing farewell | Old photos in order | Restore every floor | A journal of keepsakes |
|---|---|---|---|---|---|---|---|---|
| ![](store/screenshots/01_a_hotel_for_ghosts.png) | ![](store/screenshots/02_three_guests_arrive.png) | ![](store/screenshots/03_every_guest_has_a_story.png) | ![](store/screenshots/04_find_the_right_room.png) | ![](store/screenshots/05_a_little_memory_puzzle.png) | ![](store/screenshots/06_a_glowing_farewell.png) | ![](store/screenshots/07_old_photos_in_order.png) | ![](store/screenshots/08_restore_every_floor.png) | ![](store/screenshots/09_a_journal_of_keepsakes.png) |

## Status

Release candidate for a first small launch. What that means precisely:

- **Verified here:**
  - Automated tests of the hotel's rules:
    - a wrong room is explained and costs nothing;
    - guests and their half-done puzzles survive pausing and reopening exactly;
    - a keepsake is claimed exactly once, even from a damaged save;
    - a room holds one guest;
    - a chapter is done only when its guests have actually moved on;
    - nothing in the rules waits for an animation;
    - furniture can never eat the gratitude the next floor needs;
    - save repair;
    - twenty runs of random play.
  - A content report covering every guest. For each, it checks that:
    - exactly one room in the hotel suits them, and it's on their floor;
    - every other room is explained;
    - their puzzle is fair;
    - the gratitude pays for the whole hotel.
  - An automated play-through of the whole game with real touch input, at four screen sizes, with larger text, and on a simulated notched phone. It covers:
    - dragging guests;
    - a wrong room;
    - both puzzle types;
    - skipping every kind of animation with a tap;
    - reduce motion;
    - the app sent to the background mid-puzzle;
    - all three floors, the finale, the journal and the shop.

    On every screen it checks that no text is smaller than 13 px and that all text has enough contrast.
  - A 20-minute random-input soak.
  - A debug Android build.

  Numbers and raw evidence are in [docs/TEST_REPORT.md](docs/TEST_REPORT.md).
- **Not verified here:**
  - Play on a physical phone.
  - How dragging a ghost feels on glass.
  - Whether the stories land with real players.
  - How the sound actually sounds.

  See [docs/MANUAL_TEST.md](docs/MANUAL_TEST.md).
- **Needs you:** developer accounts, signing keys, a final bundle identifier and the store submission itself. See [docs/EXPORT.md](docs/EXPORT.md).

Known issues are listed, with priorities, in [docs/BUGS.md](docs/BUGS.md).

## How to play

- **Meet a guest.** Tap a ghost waiting in the lobby to read their card: who they are, their story, what they **need** and what they **can't stand**.
  - Every room feature is an icon and a word (Quiet, Books, Music, Warm, Moonlight, ...), never a colour alone.
- **Check them in.** Drag the guest onto a room. While you drag, the room under your finger names its features.
  - A room that doesn't suit them is explained ("Agatha can't bear noise, and the Music Room is noisy"), and the right room is ringed.
  - Nothing is lost: the guest just waits in the lobby again.
  - A room holds one guest at a time.
- **Help with their memory.** Tap a guest in their room, then *Help with the memory*. There are two kinds:
  - **Old photos:** drag a photo onto another to swap them (or tap one, then the other), then tap *That's the order*. Photos already in the right place get a tick.
  - **The right thing:** drag the object the memory asks for onto the spot (or tap it, then the spot). A wrong one says why.
- **A farewell.** The guest glows, rises, and leaves a keepsake for the journal, plus 30 gratitude. Tap anywhere to skip the animation; with Reduce motion on it is skipped for you.
- **Floors.** When all three guests on a floor have moved on, spend gratitude to restore the next floor, and three new guests arrive.
  - Furniture and elevator skins cost gratitude too. The shop always keeps back what the next floor needs.

## Run it

1. Install [Godot 4.7.x](https://godotengine.org/download) (standard build).
2. Open `project.godot` in the editor and press Play, or from a terminal:

```bash
godot --path .
```

## Tests

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

The second command exits non-zero if any test fails. The automated
play-through needs a display (use `xvfb-run` on a headless box):

```bash
tools/run_bot.sh bot_smoke.gd /tmp/ghosthotel-shots 390x844
```

`tools/collect_evidence.sh` runs everything and refreshes `docs/evidence/`.
`tools/make_test_report.py` then rebuilds `docs/TEST_REPORT.md` from it.

## Project layout

```text
main.tscn               boot scene
scenes/                 home, the hotel, a memory puzzle, the journal, renovation
scripts/core/           boot, palette, content loading, the save model
scripts/game/           the hotel's rules, the reference player
scripts/ui/             screens, the cutaway, ghosts, rooms, glyphs, dialogs
kit/                    shared foundation: save file, audio, screen flow, clock, widgets, test tools
data/                   hotel.json (features, rooms, chapters, guests, shop), tuning.json
assets/                 fonts (OFL), synthesised audio, icons
tests/                  headless tests and play-test bot scenarios
tools/                  content and asset tools (audio, icons, content report, evidence, report)
docs/                   test report, device test plan, export steps, store listing, bugs
```

The rules never touch nodes. `scripts/game/hotel.gd` holds the whole hotel in
one saved dictionary, written to the save file after every meaningful change.
Who is in a room is worked out from where each guest is staying, so two
guests can never share a room.

## Writing guests

- Guests, rooms and their features are in `data/hotel.json`. A guest fits a room that has every one of their needs and none of their dislikes.
- Each guest has:
  - a card (role, greeting, story);
  - optional lines for particular wrong rooms;
  - a puzzle: `sort`, with four photos in the right order, or `place`, with the answer and a reason for every wrong object;
  - a farewell and a keepsake.
- After writing or changing a guest, check that the content still holds together:

```bash
godot --headless --path . --script res://tools/hotel_report.gd
```

- Sound is rendered by `tools/make_audio.py`, and icons by `tools/make_icons.gd`.

## Browser preview

The playable page linked at the top is the game's real web export (Godot,
single-threaded, so it runs on plain static hosting) inside a phone-frame page.
It lives on the `gh-pages` branch and is served by GitHub Pages. To rebuild it:

```bash
tools/make_web_preview.sh /tmp/preview
```

Then commit the contents of that folder to `gh-pages`. Progress in the browser
is saved in the browser's own storage.

## Credits and licences

Game design, stories, code, art and audio in this repository are original to
this project. See [LICENSE.md](LICENSE.md) for terms and third-party notices:
the Godot Engine, and the Nunito and Fredoka fonts under the SIL Open Font
License. The design brief this was built from is kept as
[GAME_BLUEPRINT.md](GAME_BLUEPRINT.md).
