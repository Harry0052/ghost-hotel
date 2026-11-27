# Manual test plan (physical devices)

Automated tests cover the rules, the save file and a scripted play-through.
They cannot judge feel, sound or real fingers. Run this list on real hardware
before publishing. Mark each line PASS / FAIL and note the device.

## First launch

- [ ] A fresh install starts with no network connection and reaches the home screen.
- [ ] Nothing important sits under the notch, status bar or home indicator.
- [ ] Hand the phone to five people who have never seen the game. Note whether they follow the three guided steps (tap Agatha, drag her to the Library, tap her to help) and then check in Barty and Fern without help.

## Core feel

- [ ] Picking up a ghost in the lobby and dragging it is easy with a thumb; the ghost stays visible above the finger.
- [ ] The room under the finger is obvious (outline, and the tag naming its features).
- [ ] A wrong room's explanation is read and understood; the ringed right room is noticed.
- [ ] Room feature icons can be told apart; the words on the card make them clear.
- [ ] Swapping photos by dragging, and by tap-tap, both feel natural.
- [ ] Dragging an object onto the spot is easy; tap-object-then-spot works for players who don't drag.
- [ ] The farewell is a lovely moment, and a tap skips it straight away.
- [ ] Restoring a floor feels like progress; the new guests' arrival is clear.

## Readability

- [ ] All text is comfortable to read at arm's length, including names in the lobby and room names in the cutaway.
- [ ] With Larger text on, nothing is clipped on the guest card, the puzzle or the shop.

## Interruptions

- [ ] Phone call or notification shade mid-puzzle: the game pauses on return, and the puzzle is exactly as it was.
- [ ] Swipe the app away mid-puzzle and reopen it: the guest is still in their room, and the photos are in the same order.
- [ ] Swipe the app away during a farewell and reopen it: the keepsake is either kept, or waiting in the room to be tapped - never lost, never doubled.
- [ ] Rotate the phone: the game stays in portrait.
- [ ] Android back button: during an animation it skips it; on the hotel it pauses; on the journal and shop it returns to the hotel.

## Sound and settings

- [ ] Music and sound volumes work separately; mute is silent.
- [ ] Reduce motion makes arrivals, farewells and restorations instant, and stops the bobbing.
- [ ] Vibration can be turned off.

## Performance

- [ ] The hotel animates smoothly on a low-end Android phone.
- [ ] Battery and heat are reasonable over 15 minutes of play.

## Store build

- [ ] A release-signed build installs and runs (see `docs/EXPORT.md`).
- [ ] The release manifest has no unexpected permissions.
