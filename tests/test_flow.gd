extends TestCase
## Boots the real main scene headless and walks the whole flow: BOOT -> HOME
## -> the hotel (TUTORIAL: the guests' arrival, skipped - T06) -> a guest's
## card -> a wrong room, explained on screen (T01) -> the right room ->
## her memory puzzle -> PAUSED -> PLAYING -> the app closed mid-puzzle and
## reopened (everything as it was: T02) -> solved -> the farewell, skipped
## (the keepsake kept once: T03) -> the floor at peace (T05) -> the next
## floor restored -> HOME -> reset.

var _main: Node


func _wait(cond: Callable, max_frames: int = 1800) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await tree.process_frame
	return bool(cond.call())


func _button(node_name: String) -> BaseButton:
	for n in tree.root.find_children(node_name, "BaseButton", true, false):
		if (n as BaseButton).is_visible_in_tree():
			return n
	return null


func _press(node_name: String) -> bool:
	var b := _button(node_name)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await tree.process_frame
	return true


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.path_override, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _boot() -> void:
	App.reset_for_tests()
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	add(_main)


func _close_app() -> void:
	Save.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_main.queue_free()
	await tree.process_frame
	await tree.process_frame
	App.reset_for_tests()


func _hotel() -> Hotel:
	return App.current.get("hotel")


func _on(screen: String) -> bool:
	return await _wait(func() -> bool: return App.screen_name == screen and not App.transitioning)


func _modal_is(modal_name: String) -> bool:
	return await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == modal_name and not App.top_modal().is_closing())


func _no_modal() -> bool:
	return await _wait(func() -> bool: return App.modal_count() == 0)


func _seq() -> Dictionary:
	return App.current.get("seq")


func test_full_screen_flow_and_state_machine() -> void:
	Save.path_override = temp_path("flow")
	App.clock.synthetic = true
	App.clock.reset()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "boots to HOME")
	eq((_button("PlayButton") as Button).text, "PLAY", "a new player is offered PLAY")
	ok(App.state_log.has("BOOT>HOME"), "BOOT>HOME transition recorded")
	ok(await _press("PlayButton"), "PLAY")
	ok(await _on("hotel"), "the hotel")
	eq(App.state, "TUTORIAL", "a first visit is guided")

	# ---- T06: the arrival plays, and a tap skips it - ending exactly as if it had played out
	eq(str(_seq().get("kind", "")), "arrive", "the guests are arriving")
	ok((App.current.get("_skip_layer") as Control).visible, "with the skip layer up")
	var h := _hotel()
	eq(h.lobby(), ["agatha", "barty", "fern"], "the rules already have them in the lobby")
	ok(await _press("SkipButton"), "skip")
	ok(_seq().is_empty(), "the arrival ends at once")
	eq(h.lobby(), ["agatha", "barty", "fern"], "and nothing changed")

	# ---- the guided steps, through the screen
	App.current.call("open_card", "agatha")
	ok(await _modal_is("CheckInModal"), "Agatha's card")
	ok(await _press("OkButton"), "choose a room")
	ok(await _no_modal(), "the card closes")
	# T01: a wrong room, explained on screen
	var r: Dictionary = App.current.call("check_in", "agatha", "music_room")
	no(bool(r["ok"]), "the Music Room doesn't suit her")
	var note: String = (App.current.get("_note") as Label).text
	ok(note.contains("Music Room") and note.contains("noise"), "the screen says why: %s" % note)
	eq((App.current.get("view") as HotelView).hint_room, "library", "and rings the Library")
	eq(h.state_of("agatha"), "lobby", "she waits in the lobby")
	ok(bool((App.current.call("check_in", "agatha", "library") as Dictionary)["ok"]), "the Library suits her")
	ok(bool(_disk()["hotel"]["guests"]["agatha"]["room"] == "library"), "and that is saved")
	App.current.call("open_puzzle", "agatha")
	ok(await _on("puzzle"), "her memory puzzle")
	eq(App.state, "PLAYING", "the guide steps aside")
	ok(bool(_disk()["tutorial_complete"]), "and that is saved")
	App.current.call("place", "tea")
	ok((App.current.get("_note") as Label).text.contains("tea"), "a wrong object says why")

	# ---- pause
	App.handle_back()
	eq(App.state, "PAUSED", "the back button pauses")
	ok(await _press("ResumeButton"), "Resume")
	ok(await _wait(func() -> bool: return App.state == "PLAYING"), "playing again")

	# ---- T02: closed mid-puzzle, reopened exactly
	var snapshot: Dictionary = (App.current.get("hotel") as Hotel).s.duplicate(true)
	await _close_app()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "reopened to HOME")
	eq((_button("PlayButton") as Button).text, "CONTINUE", "CONTINUE is offered")
	ok(await _press("PlayButton"), "CONTINUE")
	ok(await _on("hotel"), "the hotel")
	h = _hotel()
	ok(_seq().is_empty(), "no arrival again for guests already here")
	eq(h.room_of("agatha"), "library", "Agatha is still in the Library (T02)")
	eq(h.lobby(), ["barty", "fern"], "the others still wait")
	eq(h.puzzle_state("agatha")["tried"], ["tea"], "her puzzle remembers the tea")
	eq(JSON.stringify(JSON.parse_string(JSON.stringify(h.s))), JSON.stringify(JSON.parse_string(JSON.stringify(snapshot))), "the whole hotel is exactly as it was")

	# ---- solved; the farewell, skipped (T06) - the keepsake kept exactly once (T03)
	App.current.call("open_puzzle", "agatha")
	ok(await _on("puzzle"), "back to her puzzle")
	ok(((App.current.get("_cards") as Array)[3] as Control).modulate.a < 1.0, "the tea is still marked as tried")
	App.current.call("place", "daisy")
	ok(await _on("hotel"), "solved: back to the hotel")
	h = _hotel()
	eq(str(_seq().get("kind", "")), "farewell", "Agatha's farewell is playing")
	eq(h.state_of("agatha"), "gone", "she has already moved on in the rules")
	eq(int(_disk()["hotel"]["gratitude"]), 30, "the gratitude is saved before the farewell ends")
	App.current.call("skip")
	ok(_seq().is_empty(), "skipped")
	eq(h.s["keepsakes"], ["agatha"], "the keepsake is kept")
	eq(h.s["unclaimed"], [], "and no longer waiting")
	ok(await _modal_is("MovedOnModal"), "she moves on")
	App.current.call("take_keepsake", "agatha")
	eq(h.s["keepsakes"], ["agatha"], "taking it again does nothing (T03)")
	eq(int(h.s["gratitude"]), 30, "and pays nothing")
	ok(await _press("OkButton"), "Continue")
	ok(await _no_modal(), "back to the hotel")

	# ---- T05: the floor is at peace only when all three have moved on
	for gid in ["barty", "fern"]:
		App.current.call("check_in", gid, h.good_room(gid))
	no(h.chapter_done("ch1"), "two still here: not done")
	HotelPilot.solve(h, "barty")
	h.events.clear()
	no(h.chapter_done("ch1"), "one still here: not done")
	App.current.call("take_keepsake", "barty")
	no(await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == "ChapterModal", 30), "no chapter panel yet")
	App.current.call("open_puzzle", "fern")
	ok(await _on("puzzle"), "Fern's puzzle")
	App.current.call("place", "acorn")
	ok(await _on("hotel"), "back to the hotel")
	h = _hotel()
	App.current.call("skip")
	ok(await _modal_is("MovedOnModal"), "Fern moves on")
	ok(await _press("OkButton"), "Continue")
	ok(await _modal_is("ChapterModal"), "the floor is at peace")
	ok(h.chapter_done("ch1"), "because all three have moved on")
	ok(await _press("RestoreNextButton"), "restore the next floor")
	ok(await _on("renovate"), "renovation")
	ok(await _press("RestoreButton"), "restore")
	ok(await _on("hotel"), "back to the hotel")
	h = _hotel()
	eq(str(_seq().get("kind", "")), "floor", "the dust sheets lift")
	eq(h.lobby(), ["rosalind", "pip", "brine"], "and the new guests are already in the lobby")
	App.current.call("skip")
	eq(str(_seq().get("kind", "")), "arrive", "then they arrive")
	App.current.call("skip")
	ok(_seq().is_empty(), "both skipped")
	eq(h.floors_open(), 2, "two floors open")
	eq(int(_disk()["hotel"]["floors"]), 2, "and saved")
	App.handle_back()
	ok(await _press("PauseHomeButton"), "home from the pause menu")
	ok(await _on("home"), "home")
	ok((find_label("ProgressLine") as Label).text.contains("Chapter 2"), "home shows chapter 2")

	# ---- reset
	Save.reset_progress()
	App.go("hotel", {})
	ok(await _on("hotel"), "the hotel after a reset")
	eq(App.state, "TUTORIAL", "the guide is offered again")
	eq(_hotel().lobby(), ["agatha", "barty", "fern"], "the first three guests again")

	App.reset_for_tests()
	App.clock.synthetic = false
	App.clock.reset()
	Save.path_override = ""


func find_label(node_name: String) -> Label:
	for n in tree.root.find_children(node_name, "Label", true, false):
		if (n as Label).is_visible_in_tree():
			return n
	return null
