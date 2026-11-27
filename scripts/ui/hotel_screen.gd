extends Screen
## The hotel: the cutaway, the chapter's goal and gratitude at the top,
## Journal and Renovate at the bottom. Tap a waiting guest to read their card;
## drag them onto a room to check them in; tap a guest in their room to help
## with their memory; tap a keepsake to pick it up; tap a boarded floor to
## restore it. Arrivals, farewells and restorations are short animations that
## any tap skips (blueprint T06) - the rules have already happened, so
## skipping can never change or lose anything.

var hotel: Hotel
var view: HotelView
## What the shared soak bot pokes at.
var sim: Variant
var seq: Dictionary = {}
var queue: Array = []
var last_result: Dictionary = {}

var _coach: Coach
var _note: Label
var _title: Label
var _goal: Label
var _gratitude: Label
var _skip_layer: Control
var _press_guest: String = ""
var _press_pos: Vector2 = Vector2.ZERO
var _press_index: int = -1
var _dragging: bool = false
var _leaving: bool = false
var _tut_step: int = 0


func _enter() -> void:
	hotel = Progress.hotel(Save.data)
	sim = hotel
	var bg := ColorRect.new()
	bg.color = Pal.PLUM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	view = HotelView.new()
	view.name = "HotelView"
	view.hotel = hotel
	add_child(view)
	var safe := UI.safe_area(10.0, 560.0)
	add_child(safe)
	var col := UI.vbox(6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(col)
	var head := UI.hbox(8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var back := UI.icon_button("home", 52.0, "secondary")
	back.name = "HomeButton"
	back.sound = "back"
	back.pressed.connect(leave_to_home)
	head.add_child(back)
	var titles := UI.vbox(0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = UI.label("", 18, Pal.LINEN, true, HORIZONTAL_ALIGNMENT_LEFT)
	_title.name = "ChapterTitle"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(_title)
	_goal = UI.label("", 14, Pal.GOLD_PALE, true, HORIZONTAL_ALIGNMENT_LEFT)
	_goal.name = "GoalLabel"
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(_goal)
	head.add_child(titles)
	var grat := UI.card(8.0, Pal.LINEN, false)
	grat.name = "GratitudeCard"
	var grow := UI.hbox(4)
	grat.add_child(grow)
	grow.add_child(HotelPanels.GlyphBox.new("heart", 22.0))
	_gratitude = UI.label("0", 17, Pal.INK, true)
	_gratitude.name = "GratitudeLabel"
	grow.add_child(_gratitude)
	head.add_child(grat)
	var note := UI.card(10.0, Draw.alpha(Pal.LINEN, 0.96), false)
	note.name = "NoteCard"
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(note)
	_note = UI.label("", 15, Pal.INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	_note.name = "NoteLabel"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.y = UI.fs(15) * 2.7
	_note.max_lines_visible = 4
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_child(_note)
	var gap := Control.new()
	gap.name = "HotelGap"
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	var bar := UI.hbox(8)
	bar.name = "Bar"
	col.add_child(bar)
	var journal := UI.button("Journal", "secondary", "book")
	journal.name = "JournalButton"
	journal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	journal.pressed.connect(func() -> void: leave_to("journal"))
	bar.add_child(journal)
	var renovate := UI.button("Renovate", "primary", "home")
	renovate.name = "RenovateButton"
	renovate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	renovate.pressed.connect(func() -> void: leave_to("renovate"))
	bar.add_child(renovate)
	# the skip layer: during an animation, any tap anywhere skips it
	_skip_layer = Control.new()
	_skip_layer.name = "SkipLayer"
	_skip_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_skip_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_skip_layer.visible = false
	# one tap skips one animation: a touch arrives here both as itself and as an emulated click, so only the click counts
	_skip_layer.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			skip())
	add_child(_skip_layer)
	var skip_btn := UI.button("Skip", "secondary", "skip")
	skip_btn.name = "SkipButton"
	# placed each frame just under the note, over the roof: out of the way of the lobby where guests arrive
	skip_btn.custom_minimum_size = Vector2(120, 52)
	skip_btn.pressed.connect(skip)
	_skip_layer.add_child(skip_btn)
	_coach = Coach.new()
	_coach.max_width = 260.0
	_coach.font_size = 16.0
	_coach.bubble_color = Pal.LINEN
	_coach.text_color = Pal.INK
	add_child(_coach)
	App.set_state("TUTORIAL" if not bool(Save.data["tutorial_complete"]) else "PLAYING")
	Audio.play_music("theme")
	_refresh()
	# what to play on arrival: the opening, a farewell from the memory just solved, or a floor just restored
	var fw := str(screen_args.get("farewell", ""))
	if not fw.is_empty() and hotel.state_of(fw) == "gone":
		_play({"kind": "farewell", "guest": fw})
	elif screen_args.has("restored"):
		var f := int(screen_args["restored"])
		_play({"kind": "floor", "floor": f})
		_play({"kind": "arrive", "guests": (hotel.chapters()[f]["guests"] as Array).duplicate()})
	elif not (hotel.s["told"] as Array).has("intro"):
		(hotel.s["told"] as Array).append("intro")
		Save.commit()
		_play({"kind": "arrive", "guests": hotel.lobby()})
	if seq.is_empty():
		_idle_note()


func say(text: String) -> void:
	_note.text = text


func _idle_note() -> void:
	if not (hotel.s["unclaimed"] as Array).is_empty():
		say("A keepsake is waiting in the %s - tap it to keep it." % str(hotel.room(str(hotel.gs(str(hotel.s["unclaimed"][0]))["stayed"]))["name"]))
	elif not hotel.lobby().is_empty():
		say("%d guest%s waiting in the lobby. Tap one to read their card, then drag them to a room that suits them." % [hotel.lobby().size(), "" if hotel.lobby().size() == 1 else "s"])
	elif not hotel.staying().is_empty():
		say("Tap a guest in their room to help with their memory.")
	elif hotel.finished():
		say("Every guest has moved on. The hotel is whole again.")
	elif hotel.next_floor() >= 0:
		var f := hotel.next_floor()
		var r := hotel.can_restore(f)
		say("This floor is at peace. Tap Renovate to restore %s." % str(hotel.chapters()[f]["name"]).to_lower() if bool(r["ok"]) else str(r["text"]))


func _refresh() -> void:
	var ch := hotel.current_chapter()
	_title.text = "Chapter %d: %s" % [hotel.chapters().find(ch) + 1, str(ch["name"])] if not hotel.finished() else "The hotel is whole"
	var n := hotel.at_peace(str(ch["id"]))
	var total := (ch["guests"] as Array).size()
	var dots := ""
	for i in total:
		dots += "●" if i < n else "○"
	_goal.text = "%d of %d guests at peace %s" % [n, total, dots]
	_gratitude.text = str(int(hotel.s["gratitude"]))


# ---- every frame -----------------------------------------------------------------------------------------
func _process(delta: float) -> void:
	if _leaving:
		return
	view.calm = App.reduced_motion()
	var top := (find_child("NoteCard", true, false) as Control).get_global_rect().end.y + 8.0
	var bot := (find_child("Bar", true, false) as Control).get_global_rect().position.y - 8.0
	view.area = Rect2(4.0, top, App.viewport_size().x - 8.0, maxf(200.0, bot - top))
	if not seq.is_empty():
		var dur := float(seq.get("dur", 1.0))
		seq["k"] = minf(1.0, float(seq.get("k", 0.0)) + (delta / dur if dur > 0.0 else 1.0))
		view.seq = seq
		if float(seq["k"]) >= 1.0:
			_end_seq()
	_skip_layer.visible = not seq.is_empty() and App.modal_count() == 0
	if _skip_layer.visible:
		var sb := _skip_layer.get_node("SkipButton") as Control
		sb.position = Vector2(App.viewport_size().x - sb.size.x - 16.0 - float(App.safe_margins().get("right", 0.0)), top + 6.0)
	_refresh()
	_update_tutorial()


# ---- the animations ----------------------------------------------------------------------------------------
func _play(s: Dictionary) -> void:
	var anim: Dictionary = GameData.db()["tuning"]["anim"]
	s["k"] = 0.0
	s["dur"] = 0.0 if App.reduced_motion() else float(anim.get(str(s["kind"]), 1.5))
	if s["kind"] == "farewell":
		view.elevator_floor = float(hotel.room(str(hotel.gs(str(s["guest"]))["stayed"]))["floor"])
	if s["kind"] == "floor":
		view.elevator_floor = float(s["floor"])
	if seq.is_empty():
		seq = s
		view.seq = seq
		_begin_seq()
	else:
		queue.append(s)


func _begin_seq() -> void:
	match str(seq["kind"]):
		"arrive":
			Audio.play("bell")
			say("Ding! %s." % _names(seq["guests"]) + (" Checking in." if (seq["guests"] as Array).size() > 0 else ""))
		"farewell":
			Audio.play("farewell")
			App.haptic(30)
			say(str(hotel.guest(str(seq["guest"]))["farewell"]))
		"floor":
			Audio.play("restore")
			say(str(hotel.chapters()[int(seq["floor"])]["open"]))
	if float(seq["dur"]) <= 0.0:
		_end_seq()


func _names(ids: Array) -> String:
	var n: PackedStringArray = []
	for id in ids:
		n.append(str(hotel.guest(str(id))["name"]))
	if n.size() <= 1:
		return "".join(n)
	return "%s and %s" % [", ".join(n.slice(0, n.size() - 1)), n[n.size() - 1]]


## Skips whatever is playing: it ends now, exactly as if it had played out (T06).
func skip() -> void:
	if seq.is_empty():
		return
	seq["k"] = 1.0
	_end_seq()


func _end_seq() -> void:
	var done := seq
	seq = {}
	view.seq = {}
	match str(done.get("kind", "")):
		"farewell":
			var gid := str(done["guest"])
			if (hotel.s["unclaimed"] as Array).has(gid):
				hotel.claim_keepsake(gid)
				Save.flush()
				Audio.play("keepsake")
			if queue.is_empty():
				_show_moved_on(gid)
		"arrive":
			view.elevator_floor = -1.0
	if not queue.is_empty():
		seq = queue.pop_front()
		view.seq = seq
		_begin_seq()
	elif App.modal_count() == 0:
		_idle_note()


func _show_moved_on(gid: String) -> void:
	var m := HotelPanels.moved_on(hotel, gid)
	m.closed.connect(func(r: String) -> void:
		if r == "open_journal":
			leave_to("journal")
			return
		_after_moved_on(gid))
	App.push_modal(m)
	_idle_note()


func _after_moved_on(gid: String) -> void:
	var ch := str(hotel.guest(gid)["chapter"])
	if hotel.chapter_done(ch) and not (hotel.s["told"] as Array).has(ch):
		(hotel.s["told"] as Array).append(ch)
		Save.flush()
		if hotel.finished():
			var f := HotelPanels.finale(hotel)
			f.closed.connect(func(r: String) -> void:
				if r == "open_journal":
					leave_to("journal"))
			App.push_modal(f)
			return
		var m := HotelPanels.chapter_done(hotel, ch)
		m.closed.connect(func(r: String) -> void:
			if r == "restore_next":
				leave_to("renovate"))
		App.push_modal(m)


# ---- touches ------------------------------------------------------------------------------------------------
## True while a dialog is up (one that is fading out no longer blocks the hotel).
func _blocked() -> bool:
	return App.modal_count() > 0 and App.top_modal() != null and not App.top_modal().is_closing()


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or App.state == "PAUSED" or _blocked() or not seq.is_empty():
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		# a new first touch always starts afresh, so a touch lost under a dialog can never jam the hotel
		if e.pressed and (_press_index < 0 or not _dragging):
			_press_index = e.index
			_press_pos = e.position
			_press_guest = view.guest_at(e.position)
			_dragging = false
		elif not e.pressed and e.index == _press_index:
			_press_index = -1
			_release(e.position)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index != _press_index:
			return
		if not _dragging and not _press_guest.is_empty() and hotel.state_of(_press_guest) == "lobby" and d.position.distance_to(_press_pos) > 12.0:
			_dragging = true
			view.drag_guest = _press_guest
			Audio.play("lift")
		if _dragging:
			view.drag_pos = d.position
			view.hover_room = view.room_at(d.position + Vector2(0, -view.ghost_r() * 1.6))


func _release(p: Vector2) -> void:
	if _dragging:
		var gid := view.drag_guest
		var room := view.room_at(p + Vector2(0, -view.ghost_r() * 1.6))
		view.drag_guest = ""
		view.hover_room = ""
		_dragging = false
		if room.is_empty():
			say("%s floats back to the lobby. Drop a guest onto a room to check them in." % HotelPanels.who(hotel.guest(gid)))
			return
		check_in(gid, room)
		return
	var tapped := _press_guest
	_press_guest = ""
	var k := view.keepsake_at(p)
	if not k.is_empty():
		take_keepsake(k)
		return
	if not tapped.is_empty():
		if hotel.state_of(tapped) == "lobby":
			open_card(tapped)
		else:
			open_room(hotel.room_of(tapped))
		return
	var f := view.closed_floor_at(p)
	if f >= 0:
		leave_to("renovate")
		return
	var room := view.room_at(p)
	if not room.is_empty():
		open_room(room)


# ---- actions (also called by the tests) -----------------------------------------------------------------------
func open_card(gid: String) -> void:
	Audio.play("tap")
	var m := HotelPanels.check_in(hotel, gid)
	m.closed.connect(func(_r: String) -> void:
		if _tut_step == 0 and gid == "agatha":
			_tut_step = 1
		var good := hotel.good_room(gid)
		if not (hotel.gs(gid)["tries"] as Array).is_empty() and hotel.room_open(good):
			view.hint_room = good)
	App.push_modal(m)


func check_in(gid: String, room_id: String) -> Dictionary:
	var r := hotel.assign(gid, room_id)
	last_result = r
	hotel.events.clear()
	if bool(r["ok"]):
		Audio.play("check_in")
		App.haptic(15)
		view.hint_room = ""
		view.elevator_floor = float(hotel.room(room_id)["floor"])
		Save.flush()
		say("%s settles into the %s. Tap %s there to help with the memory that keeps them here." % [str(hotel.guest(gid)["name"]), str(hotel.room(room_id)["name"]), str(hotel.guest(gid)["short"])])
		Save.commit()
	else:
		Audio.play("nope")
		App.haptic(25)
		say(str(r["text"]))
		if not str(r.get("hint", "")).is_empty():
			view.hint_room = str(r["hint"])
		Save.flush()
	return r


func open_room(room_id: String) -> void:
	Audio.play("tap")
	var m := HotelPanels.room_info(hotel, room_id)
	var who := hotel.occupant(room_id)
	m.closed.connect(func(r: String) -> void:
		if r == "help" and not who.is_empty():
			open_puzzle(who))
	App.push_modal(m)


func open_puzzle(gid: String) -> void:
	if hotel.state_of(gid) != "room":
		return
	if App.state == "TUTORIAL":
		_finish_tutorial()
	leave_to("puzzle", {"guest": gid})


func take_keepsake(gid: String) -> void:
	var r := hotel.claim_keepsake(gid)
	if bool(r["ok"]):
		Audio.play("keepsake")
		say("You keep %s. It's in the journal now." % str(r["keepsake"]["name"]).to_lower())
		Save.flush()
		_after_moved_on(gid)


# ---- the guide: at most three touches -------------------------------------------------------------------------
func _update_tutorial() -> void:
	if App.state != "TUTORIAL" or _blocked() or not seq.is_empty() or _dragging:
		_coach.hide_hint()
		view.focus_guest = ""
		return
	var st := hotel.state_of("agatha")
	if st == "lobby" and _tut_step == 0:
		view.focus_guest = "agatha"
		_coach.gap = 70.0
		_coach.show_hint("Tap Agatha to read her card", view.guest_pos("agatha"), "tap", "above")
	elif st == "lobby":
		view.focus_guest = "agatha"
		_coach.gap = 40.0
		_coach.path_to = view.room_rect("library").get_center()
		_coach.show_hint("Drag her to the Library: quiet, and full of books", view.guest_pos("agatha"), "path", "above")
	elif st == "room":
		view.focus_guest = ""
		_coach.gap = 60.0
		_coach.show_hint("Tap Agatha to help with her memory", view.guest_pos("agatha"), "tap", "below")
	else:
		_finish_tutorial()


func _finish_tutorial() -> void:
	_coach.hide_hint()
	view.focus_guest = ""
	if App.state != "TUTORIAL":
		return
	Save.data["tutorial_complete"] = true
	App.set_state("PLAYING")
	Save.flush()


# ---- leaving -------------------------------------------------------------------------------------------------
func leave_to(screen: String, args: Dictionary = {}) -> void:
	if _leaving:
		return
	# an animation still playing ends as if skipped: nothing is ever left half-done
	while not seq.is_empty():
		skip()
	_leaving = true
	Save.flush()
	App.go(screen, args)


func leave_to_home() -> void:
	leave_to("home")


func on_back() -> bool:
	if not seq.is_empty():
		skip()
		return true
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if Save != null and hotel != null:
			Save.commit()
