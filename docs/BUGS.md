# Known issues and open risks

Priorities: **P0** blocks release, **P1** should be resolved before a public
launch, **P2** is polish. Nothing here is hidden behind a passing test.

## P0

None known.

## P1

| # | Issue | Why it matters | What to do |
|---|---|---|---|
| 1 | Never run on a physical phone. | Dragging a ghost from the lobby onto a room, tapping small room icons and swapping photos all depend on real fingers. Everything was tested with scripted touches. | Run `docs/MANUAL_TEST.md` on real devices. |
| 2 | Whether the stories land is untested with people. | The content report proves each guest fits exactly one room and every puzzle is fair. It cannot prove the stories are moving, or that a room's features read clearly at a glance (the blueprint's "confusing rooms" risk). | Watch five players check in the first three guests. |
| 3 | Audio has not been listened to by a person. | All sounds and the music are synthesised by code and checked only numerically. | Listen on a phone speaker and headphones; tune `tools/make_audio.py`. |
| 4 | Bundle identifier is a placeholder (`com.harry0052.ghosthotel`). | It cannot be changed after the first store upload. | Decide the final id before uploading. |
| 5 | Only a debug-signed APK was built. | Store builds need a release keystore, and iOS needs a Mac with Xcode. | Follow `docs/EXPORT.md`. |

## P2

| # | Issue | Notes |
|---|---|---|
| 6 | The blueprint asks for "8 guest stories". | There are nine: three floors with three guests each (the blueprint's "help 3 guests move on" per chapter). |
| 7 | The blueprint's "mismatched room delays happiness". | A wrong room is explained and the guest waits in the lobby, saddened, with the right room ringed and named on their card. Nothing is taken away; there is no timer. |
| 8 | A dialog takes about a tenth of a second to fade, and touches during the fade are ignored. | This is deliberate, so a quick double tap can't press a closing dialog twice. A drag started in that instant is lost; start it again. |
| 9 | Gratitude for the next floor is kept back in the shop. | Without this, spending on furniture could leave the next floor unaffordable, and gratitude only comes from guests. The shop says how much is kept and why. |
| 10 | The room icons in the cutaway are small (14 to 22 px across, depending on the screen). | Every feature is also named in words on the guest's card, in the room's details, and above the room while a guest is dragged over it. |
| 11 | Room names and guest names in the cutaway are drawn text, not labels. | The on-screen label audit covers labels and buttons. Drawn text is at least 12 px, outlined for contrast. |
| 12 | "Larger text" applies from the next screen, not instantly. | A toast says so. |
| 13 | English only. | All text is in data. |
| 14 | The debug APK manifest lists `android.permission.DUMP` (from Godot's debug template). | Confirm it is absent from the release build's manifest. |
| 15 | Safe-area insets were only exercised with simulated values. | Check on a notched device. |
