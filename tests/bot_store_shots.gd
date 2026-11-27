extends Bot
## Captures the store-listing screenshots at full device resolution.
##   tools/run_bot.sh bot_store_shots.gd store/screenshots 430x932
## (Helpers here must not be named _start or _finish: those belong to Bot.)

const SIZE := Vector2i(1290, 2796)


func _hotel() -> Hotel:
	return App.current.get("hotel")


func _v() -> HotelView:
	return App.current.get("view")


func _skip_all() -> void:
	for i in 4:
		if (App.current.get("seq") as Dictionary).is_empty():
			return
		App.current.call("skip")
		await wait_frames(2)


func _close_modals() -> void:
	for i in 4:
		if App.modal_count() == 0:
			return
		App.top_modal().close("ok")
		await wait(0.35)


func run() -> void:
	await wait_state("HOME")
	await wait(1.5)
	await shot_hires("01_a_hotel_for_ghosts", SIZE)
	App.go("hotel", {})
	await wait_screen("hotel")
	await wait(1.0)
	await shot_hires("02_three_guests_arrive", SIZE)
	await _skip_all()
	# the guide has had its moment: the later shots show the hotel without it
	Save.data["tutorial_complete"] = true
	App.set_state("PLAYING")
	await wait(0.4)
	App.current.call("open_card", "agatha")
	await wait_for("CheckInModal")
	await wait(0.8)
	await shot_hires("03_every_guest_has_a_story", SIZE)
	await _close_modals()
	# a guest being dragged over the room that suits her
	var from := _v().guest_pos("agatha")
	var to := _v().room_rect("library").get_center() + Vector2(0, _v().ghost_r() * 1.6)
	touch_down(from)
	for i in 12:
		touch_move(from.lerp(to, float(i + 1) / 12.0))
		await wait_frames(2)
	await wait(0.5)
	await shot_hires("04_find_the_right_room", SIZE)
	touch_up(to)
	await wait(0.4)
	App.current.call("check_in", "barty", "music_room")
	await wait(0.3)
	App.current.call("open_puzzle", "agatha")
	await wait_screen("puzzle")
	await wait(0.4)
	App.current.call("place", "tea")
	await wait(0.2)
	App.current.set("selected_obj", "daisy")
	App.current.call("_refresh_place")
	App.current.call("say", "\"Lily's daisy - that's how we always kept our place.\"")
	await wait(0.6)
	await shot_hires("05_a_little_memory_puzzle", SIZE)
	App.current.call("place", "daisy")
	await wait_screen("hotel")
	await wait(2.3)
	await shot_hires("06_a_glowing_farewell", SIZE)
	await _skip_all()
	await wait(0.8)
	await _close_modals()
	App.current.call("open_puzzle", "barty")
	await wait_screen("puzzle")
	await wait(0.4)
	App.current.call("swap", 1, 3)
	App.current.call("check_order")
	await wait(0.6)
	await shot_hires("07_old_photos_in_order", SIZE)
	# a hotel coming back to life: the reference player helps the next guests, and the lobby is furnished
	var h := Progress.hotel(Save.data)
	for i in 3:
		for gid in h.lobby():
			h.assign(str(gid), h.good_room(str(gid)))
		for gid in h.staying():
			if gid != "celeste":
				HotelPilot.solve(h, str(gid))
		for gid in (h.s["unclaimed"] as Array).duplicate():
			h.claim_keepsake(str(gid))
		var f := h.next_floor()
		if f >= 0 and bool(h.can_restore(f)["ok"]):
			h.restore_floor(f)
	for id in ["rug", "chandelier", "fern_pot", "portrait"]:
		h.buy(id)
	h.use_skin("brass")
	for gid in h.lobby():
		h.assign(str(gid), h.good_room(str(gid)))
	(h.s["told"] as Array).append("intro")
	for c in h.chapters():
		if not (h.s["told"] as Array).has(str(c["id"])) and h.chapter_done(str(c["id"])):
			(h.s["told"] as Array).append(str(c["id"]))
	Save.flush()
	App.go("hotel", {})
	await wait_screen("hotel")
	await wait(1.2)
	await shot_hires("08_restore_every_floor", SIZE)
	App.go("journal", {})
	await wait_screen("journal")
	await wait(0.8)
	await shot_hires("09_a_journal_of_keepsakes", SIZE)
