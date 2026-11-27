extends Bot
## Play-test bot: starts the real game and plays it with real touch events -
## the guests' arrival skipped with a tap (T06), Agatha's card, a drag to the
## wrong room and the explanation it gets (T01), the drag to the right room, her
## puzzle (a wrong object, then the daisy dragged onto the chair), the
## farewell skipped and the keepsake that can't be taken twice (T03), a room
## that is already taken (T04), Barty's photos swapped by dragging and then the
## app sent to the background mid-puzzle (T02), the floor at peace only when
## all three have moved on (T05), the shop's reserve, the next floors restored,
## a farewell with reduce motion on (instant: T06), the finale, the journal and
## the shop. On every screen, every piece of text is checked for size and
## contrast.
##   tools/run_bot.sh bot_smoke.gd <shots dir> 390x844

const MIN_PX := 13


func _hotel() -> Hotel:
	return App.current.get("hotel")


func _v() -> HotelView:
	return App.current.get("view")


func _text(node_name: String) -> String:
	var n := find(node_name)
	if n is Label:
		return (n as Label).text
	if n is Button:
		return (n as Button).text
	return ""


func _note() -> String:
	return _text("NoteLabel")


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.store.path, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _coach_text() -> String:
	var coach: Array = App.current.find_children("*", "Coach", true, false)
	if coach.is_empty() or not (coach[0] as Coach).is_showing():
		return ""
	return (coach[0] as Coach).text


func _seq() -> Dictionary:
	return App.current.get("seq")


## Every visible label and button: big enough, and readable against what's behind it.
func _audit_text(where: String) -> void:
	var small: PackedStringArray = []
	var faint: PackedStringArray = []
	for n in App.get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.modulate.a < 0.5 or c.get_global_rect().size.x < 1.0:
			continue
		var text := ""
		if c is Label:
			text = (c as Label).text
		elif c is Button:
			text = (c as Button).text
		if text.strip_edges().is_empty():
			continue
		var px := c.get_theme_font_size("font_size")
		if px < MIN_PX:
			small.append("'%s' %d px" % [text.left(24), px])
		var fg := c.get_theme_color("font_color")
		var ratio := _contrast(fg, _background(c))
		var need := 3.0 if px >= 19 else 4.5
		if ratio < need:
			faint.append("'%s' %.1f:1" % [text.left(24), ratio])
	expect(small.is_empty(), "%s: no text smaller than %d px %s" % [where, MIN_PX, ", ".join(small)])
	expect(faint.is_empty(), "%s: every text has enough contrast %s" % [where, ", ".join(faint)])


func _background(c: Control) -> Color:
	var node: Node = c
	while node != null:
		if node is Button:
			var sb := (node as Button).get_theme_stylebox("normal")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		if node is PanelContainer:
			var sb := (node as PanelContainer).get_theme_stylebox("panel")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		node = node.get_parent()
	return Pal.PLUM


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(f.call(c.r)) + 0.7152 * float(f.call(c.g)) + 0.0722 * float(f.call(c.b))


static func _contrast(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _screen() -> void:
	audit_layout()
	_audit_text(App.screen_name if App.modal_count() == 0 else str(App.top_modal().name))


## Drags a waiting guest from the lobby and drops them so the room is under them.
func _drag_to(gid: String, room_id: String) -> void:
	var from := _v().guest_pos(gid)
	var to := _v().room_rect(room_id).get_center() + Vector2(0, _v().ghost_r() * 1.6)
	await drag(from, to, 0.5, 14)
	await wait(0.35)


func _close_modal(button: String = "OkButton") -> void:
	await tap_node(button)
	await wait(0.35)


## Opens a staying guest's puzzle by tapping them in their room, then Help.
func _open_puzzle(gid: String) -> void:
	await tap(_v().guest_pos(gid))
	if await wait_for("RoomModal") == null:
		return
	await tap_node("HelpButton")
	await wait_screen("puzzle")
	await wait(0.4)


## Taps a control inside the scrolling puzzle, scrolled into view first.
func _tap_in_list(node_name: String) -> bool:
	var c := await wait_for(node_name)
	if c == null:
		return false
	var sc := _scroll_parent(c)
	if sc != null:
		sc.ensure_control_visible(c)
		await wait(0.25)
	await tap(c.get_global_rect().get_center())
	await wait(0.2)
	return true


## Solves the open puzzle with real touches: tap-tap swaps for photos, tap object then the spot.
func _solve_by_hand(gid: String) -> void:
	var h: Hotel = App.current.get("hotel")
	var p := h.puzzle(gid)
	if str(p["type"]) == "sort":
		var photos: Array = p["photos"]
		for i in photos.size():
			var order: Array = h.puzzle_state(gid)["order"]
			var j := order.find(str(photos[i]["id"]))
			if j != i:
				var a: Array = App.current.get("_cards")
				await _tap_in_list(str((a[j] as Control).name))
				await _tap_in_list(str((a[i] as Control).name))
		await _tap_in_list("CheckButton")
	else:
		await _tap_in_list("Object%sCard" % str(p["answer"]).to_pascal_case())
		await _tap_in_list("Spot")
	await wait_screen("hotel")
	await wait(0.3)


## A whole guest, by hand: drag to their room, open their memory, solve it, skip the farewell, close the panel.
func _help(gid: String) -> void:
	var room := _hotel().good_room(gid)
	await _drag_to(gid, room)
	expect(_hotel().room_of(gid) == room, "%s checked into the %s" % [gid, room])
	await _open_puzzle(gid)
	await _solve_by_hand(gid)
	if not _seq().is_empty():
		await tap(App.viewport_size() * Vector2(0.5, 0.3))
		await wait(0.2)
	expect(_hotel().state_of(gid) == "gone", "%s has moved on" % gid)
	expect((_hotel().s["keepsakes"] as Array).has(gid), "%s's keepsake is kept" % gid)
	if await wait_for("MovedOnModal") != null:
		await _close_modal()


func run() -> void:
	step("cold start: home")
	await wait_state("HOME")
	await wait(0.8)
	_screen()
	await shot("home")
	expect(_text("PlayButton") == "PLAY", "a new player is offered PLAY")

	step("settings from home")
	await tap_node("SettingsButton")
	await wait_for("SettingsModal")
	await wait(0.4)
	_screen()
	await tap_node("ReducedMotionToggle")
	expect(bool(Save.setting("reduced_motion")), "reduce-motion toggle switches on")
	await tap_node("ReducedMotionToggle")
	expect(not bool(Save.setting("reduced_motion")), "and off again")
	var slider := await wait_for("SfxSlider")
	if slider != null:
		var r := slider.get_global_rect()
		await drag(Vector2(r.position.x + r.size.x * 0.9, r.get_center().y), Vector2(r.position.x + r.size.x * 0.3, r.get_center().y), 0.2)
		expect(float(Save.setting("sfx")) < 0.6, "dragging the SFX slider lowers the volume (now %.2f)" % float(Save.setting("sfx")))
	await tap_node("DoneButton")
	await wait(0.3)

	# ---- the opening: guests arrive, and a tap skips it -------------------------------------------------------
	step("T06: the arrival, skipped with a tap")
	await tap_node("PlayButton")
	await wait_screen("hotel")
	await wait(0.3)
	expect(App.state == "TUTORIAL", "a first visit is guided")
	expect(str(_seq().get("kind", "")) == "arrive", "the guests are arriving")
	await shot("arriving")
	await tap(App.viewport_size() * Vector2(0.5, 0.35))
	await wait_frames(2)
	expect(_seq().is_empty(), "one tap anywhere skips it")
	expect(_hotel().lobby() == ["agatha", "barty", "fern"], "and the three guests are in the lobby")
	await wait(0.3)
	_screen()
	expect(_coach_text().contains("Agatha"), "the guide points at Agatha: '%s'" % _coach_text())
	await shot("guide_tap")

	step("Agatha's card")
	await tap(_v().guest_pos("agatha"))
	expect(await wait_for("CheckInModal") != null, "her card opens")
	await wait(0.3)
	_screen()
	var needs := find("Needs")
	expect(needs != null and needs.get_child_count() == 2, "two needs on her card")
	if needs != null:
		var chip := needs.get_child(0)
		expect(chip.find_children("*", "Label", true, false).size() == 1 and chip.get_child(0).get_child(0) is Control, "each need is an icon and a word")
	await shot("card")
	await _close_modal()
	expect(_coach_text().contains("Library"), "the guide shows where to drag her: '%s'" % _coach_text())
	await shot("guide_drag")

	step("T01: the wrong room, explained")
	await _drag_to("agatha", "music_room")
	expect(_hotel().state_of("agatha") == "lobby", "she won't stay in the Music Room")
	expect(_note().contains("Music Room") and _note().contains("noise"), "the note says why: '%s'" % _note())
	expect(_v().hint_room == "library", "the Library is ringed")
	await shot("wrong_room")
	await tap(_v().guest_pos("agatha"))
	await wait_for("CheckInModal")
	await wait(0.3)
	expect(find("HintText") != null and _text("HintText").contains("Library"), "her card now says where to try: '%s'" % _text("HintText"))
	await _close_modal()
	await _drag_to("agatha", "library")
	expect(_hotel().room_of("agatha") == "library", "she settles in the Library")
	expect(_coach_text().contains("help"), "the guide's last step: '%s'" % _coach_text())
	await shot("settled")

	step("her memory: a wrong object, then the daisy")
	await tap(_v().guest_pos("agatha"))
	expect(await wait_for("RoomModal") != null, "her room up close")
	await wait(0.3)
	_screen()
	await tap_node("HelpButton")
	await wait_screen("puzzle")
	await wait(0.4)
	expect(App.state == "PLAYING", "the guide is done after three steps")
	expect(bool(_disk()["tutorial_complete"]), "and that is saved")
	_screen()
	await shot("puzzle_place")
	var tea := find("ObjectTeaCard")
	var spot := find("Spot")
	if expect(tea != null and spot != null, "the tea and the spot are there"):
		await drag(tea.get_global_rect().get_center(), spot.get_global_rect().get_center() + Vector2(0, 50), 0.4, 12)
		await wait(0.3)
		expect(_note().contains("tea"), "dragging the tea onto the chair is gently refused: '%s'" % _note())
		expect(_text("NoteLabel") != "" and (App.current.get("hotel") as Hotel).state_of("agatha") == "room", "and she is still here")
	await shot("place_wrong")
	var daisy := find("ObjectDaisyCard")
	await drag(daisy.get_global_rect().get_center(), find("Spot").get_global_rect().get_center() + Vector2(0, 50), 0.4, 12)
	await wait_screen("hotel")
	await wait(0.5)

	step("T03 + T06: the farewell, skipped; the keepsake kept once")
	expect(str(_seq().get("kind", "")) == "farewell", "her farewell is playing")
	await shot("farewell")
	expect((find("SkipButton") as Control) != null, "with a Skip button")
	await tap_node("SkipButton")
	await wait_frames(2)
	expect(_seq().is_empty(), "skipped")
	expect(_hotel().s["keepsakes"] == ["agatha"], "her keepsake is kept")
	expect(await wait_for("MovedOnModal") != null, "she moves on")
	await wait(0.3)
	_screen()
	await shot("moved_on")
	expect(_text("KeepsakeLabel").contains("daisy"), "the panel names the keepsake")
	await _close_modal()
	App.current.call("take_keepsake", "agatha")
	expect(_hotel().s["keepsakes"] == ["agatha"] and int(_hotel().s["gratitude"]) == 30, "taking it again does nothing (T03)")

	step("T04: a room holds one guest")
	await _drag_to("barty", "music_room")
	expect(_hotel().room_of("barty") == "music_room", "Barty takes the Music Room")
	await _drag_to("fern", "music_room")
	expect(_hotel().state_of("fern") == "lobby", "Fern can't share it")
	expect(_note().contains("Barty") and _note().contains("One guest to a room"), "the note says it's taken: '%s'" % _note())
	await shot("taken")

	step("T02: Barty's photos, half sorted, survive the app going to the background")
	await _open_puzzle("barty")
	_screen()
	var cards: Array = App.current.get("_cards")
	await drag((cards[0] as Control).get_global_rect().get_center(), (cards[3] as Control).get_global_rect().get_center(), 0.4, 12)
	await wait(0.3)
	var h: Hotel = App.current.get("hotel")
	await _tap_in_list("CheckButton")
	var ticks := 0
	for t in h.puzzle_state("barty")["checked"]:
		if bool(t):
			ticks += 1
	expect(_note().contains("in the right place") or _note().contains("None in the right place"), "a wrong order is answered gently: '%s'" % _note())
	await shot("puzzle_sort")
	var order: Array = (h.puzzle_state("barty")["order"] as Array).duplicate()
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(0.2)
	expect(_disk()["hotel"]["guests"]["barty"]["puzzle"]["order"] == order, "the photo order is on disk exactly")
	App.handle_back()
	await wait_for("PauseModal")
	expect(App.state == "PAUSED", "the back button pauses")
	_screen()
	await tap_node("ResumeButton")
	await wait(0.4)
	await tap_node("BackButton")
	await wait_screen("hotel")
	await wait(0.3)
	await _open_puzzle("barty")
	h = App.current.get("hotel")
	expect(h.puzzle_state("barty")["order"] == order, "coming back, the photos are as they were left")
	await _solve_by_hand("barty")
	step("a farewell left to play to the end")
	await wait_until(func() -> bool: return _seq().is_empty(), 8.0)
	expect((_hotel().s["keepsakes"] as Array).has("barty"), "played out, it keeps the keepsake too")
	await wait_for("MovedOnModal")
	await _close_modal()

	step("T05: the floor at peace only when all three have moved on")
	expect(not _hotel().chapter_done("ch1"), "two of three: not yet")
	expect(_text("GoalLabel").begins_with("2 of 3"), "the goal shows two of three: '%s'" % _text("GoalLabel"))
	await _help("fern")
	expect(await wait_for("ChapterModal") != null, "with Fern gone the floor is at peace")
	await wait(0.3)
	_screen()
	await shot("chapter_done")
	await tap_node("RestoreNextButton")
	await wait_screen("renovate")
	await wait(0.4)

	step("the shop keeps what the next floor needs")
	_screen()
	await shot("renovate")
	await tap_node("BuyRugButton")
	await wait(0.3)
	expect((_hotel_r().s["furniture"] as Array).has("rug"), "a rug bought")
	await tap_node("BuyChandelierButton")
	await wait(0.3)
	expect(not (_hotel_r().s["furniture"] as Array).has("chandelier"), "the chandelier would eat into the next floor: refused")
	await tap_node("RestoreButton")
	await wait_screen("hotel")
	await wait(0.4)
	expect(str(_seq().get("kind", "")) == "floor", "the dust sheets lift off the middle floor")
	await shot("restoring")
	await tap(App.viewport_size() * Vector2(0.5, 0.3))
	await wait_frames(2)
	expect(str(_seq().get("kind", "")) == "arrive", "a tap skips to the new guests arriving")
	await tap(App.viewport_size() * Vector2(0.5, 0.3))
	await wait_frames(2)
	expect(_seq().is_empty() and _hotel().lobby() == ["rosalind", "pip", "brine"], "and another skips that too")
	await wait(0.3)
	_screen()
	await shot("floor_two")

	# ---- the rest of the hotel ------------------------------------------------------------------------------------
	for gid in ["rosalind", "pip", "brine"]:
		step("helping %s" % gid)
		await _help(gid)
	expect(await wait_for("ChapterModal") != null, "the middle floor is at peace")
	await tap_node("RestoreNextButton")
	await wait_screen("renovate")
	await wait(0.3)
	await tap_node("RestoreButton")
	await wait_screen("hotel")
	await wait(0.3)
	await tap_node("SkipButton")
	await wait(0.1)
	await tap_node("SkipButton")
	await wait(0.3)
	for gid in ["celeste", "marguerite"]:
		step("helping %s" % gid)
		await _help(gid)

	step("T06: with reduce motion on, the last farewell is instant")
	Save.set_setting("reduced_motion", true)
	var last := "thistlewood"
	await _drag_to(last, "attic")
	await _open_puzzle(last)
	await _solve_by_hand(last)
	expect(_seq().is_empty(), "no animation to wait for")
	expect((_hotel().s["keepsakes"] as Array).has(last), "the keepsake is already kept")
	Save.set_setting("reduced_motion", false)
	expect(await wait_for("MovedOnModal") != null, "Mr Thistlewood moves on")
	await _close_modal()
	expect(await wait_for("FinaleModal") != null, "the finale")
	await wait(0.3)
	_screen()
	await shot("finale")
	expect(_hotel().finished(), "every guest has moved on")
	await tap_node("OpenJournalButton")
	await wait_screen("journal")
	await wait(0.4)
	_screen()
	await shot("journal")
	expect(find("KeepsakeThistlewood") != null, "the journal shows the last keepsake")
	await tap_node("BackButton")
	await wait_screen("hotel")
	await wait(0.3)
	await tap_node("RenovateButton")
	await wait_screen("renovate")
	await wait(0.3)
	for id in ["chandelier", "fern_pot", "portrait", "clock", "mint", "starlight"]:
		await _tap_in_list("Buy%sButton" % id.to_pascal_case())
		await wait(0.2)
	expect((_hotel_r().s["furniture"] as Array).size() == 5, "everything in the lobby")
	expect(str(_hotel_r().s["skin"]) == "starlight", "the starlight elevator in use")
	await _tap_in_list("UseMintButton")
	expect(str(_hotel_r().s["skin"]) == "mint", "and the mint one chosen instead")
	_screen()
	await shot("shop_done")
	await tap_node("BackButton")
	await wait_screen("hotel")
	await wait(0.6)
	_screen()
	await shot("hotel_done")
	await tap_node("HomeButton")
	await wait_screen("home")
	await wait(0.6)
	_screen()
	expect(_text("PlayButton") == "CONTINUE", "CONTINUE on the way back")
	expect(_text("ProgressLine").contains("whole again"), "home says the hotel is whole: '%s'" % _text("ProgressLine"))
	await shot("home_done")


func _hotel_r() -> Hotel:
	return App.current.get("hotel")
