extends Screen
## A guest's memory puzzle, in their own words at the top.
##   sort:  four old photos; drag one onto another to swap them (or tap one,
##          then the other), then "That's the order". Photos already in the
##          right place get a tick - a nudge, never a penalty.
##   place: four objects and one spot; drag the right object onto the spot
##          (or tap it, then the spot). A wrong one says why, and is marked.
## Solving it sends the guest back to the hotel to move on. Leaving halfway
## keeps the puzzle exactly as it is (blueprint T02).

var hotel: Hotel
var gid: String = ""
var kind: String = ""
var selected: int = -1
var selected_obj: String = ""
var solved: bool = false

var _note: Label
var _cards: Array = []          # sort: PhotoCard per slot; place: ObjectCard per object
var _spot: Control
var _drag_layer: DragLayer
var _leaving: bool = false


## Something that can be tapped or dragged, reporting to the screen.
class Grab extends PanelContainer:
	signal tapped
	signal dropped(at: Vector2)
	signal moved(at: Vector2)
	var _down: bool = false
	var _from: Vector2
	var dragging: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var e := event as InputEventMouseButton
			if e.pressed:
				_down = true
				dragging = false
				_from = e.global_position
			elif _down:
				_down = false
				if dragging:
					dragging = false
					dropped.emit(e.global_position)
				else:
					tapped.emit()
			accept_event()
		elif event is InputEventMouseMotion and _down:
			var m := event as InputEventMouseMotion
			if not dragging and m.global_position.distance_to(_from) > 12.0:
				dragging = true
			if dragging:
				moved.emit(m.global_position)
			accept_event()


## Draws what is being dragged under the finger.
class DragLayer extends Control:
	var glyph: String = ""
	var caption: String = ""
	var at: Vector2

	func _init() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if glyph.is_empty():
			return
		var p := at + Vector2(0, -50)
		Draw.shadow(self, Rect2(p - Vector2(40, 40), Vector2(80, 80)), 14.0, Vector2(0, 6), 8.0, 0.35)
		Draw.rounded_rect(self, Rect2(p - Vector2(40, 40), Vector2(80, 80)), Pal.LINEN, 14.0)
		Glyph.draw(self, p, 30.0, glyph)


## The spot an object goes on: the guest's room, with a dashed ring where it belongs.
class Spot extends PanelContainer:
	signal tapped
	var hotel: Hotel
	var gid: String
	var room_id: String
	var hot: bool = false
	var _t: float = 0.0

	func _init(h: Hotel, p_gid: String) -> void:
		hotel = h
		gid = p_gid
		room_id = h.room_of(p_gid)
		custom_minimum_size = Vector2(0, 170)
		mouse_filter = Control.MOUSE_FILTER_STOP
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			tapped.emit()
			accept_event()

	func target() -> Vector2:
		return Vector2(size.x * 0.68, size.y * 0.55)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		RoomArt.draw(self, r, room_id, false, _t, App.reduced_motion())
		Draw.rounded_rect(self, r, Draw.alpha(Pal.PLUM_DEEP, 0.15), 6.0)
		GhostArt.draw(self, Vector2(size.x * 0.25, size.y * 0.55), size.y * 0.2, hotel.guest(gid), _t, App.reduced_motion())
		var pulse := 0.0 if App.reduced_motion() else sin(_t * 4.0) * 3.0
		draw_circle(target(), 34.0, Draw.alpha(Pal.LINEN, 0.85 if hot else 0.6))
		Draw.ring(self, target(), 36.0 + pulse, Pal.GOLD if hot else Pal.GOLD_DEEP, 3.0)
		if UI.font_bold != null:
			Draw.text(self, UI.font_bold, target() + Vector2(0, 52), str(hotel.puzzle(gid)["spot"]).to_upper(), UI.fs(12), Pal.LINEN, 4, Draw.alpha(Pal.PLUM_DEEP, 0.9))


func _enter() -> void:
	hotel = Progress.hotel(Save.data)
	gid = str(screen_args.get("guest", ""))
	if hotel.guest(gid).is_empty() or hotel.state_of(gid) != "room":
		_leave_soon.call_deferred()
		return
	kind = str(hotel.puzzle(gid)["type"])
	hotel.puzzle_state(gid)
	Save.commit()
	var g := hotel.guest(gid)
	var bg := ColorRect.new()
	bg.color = Pal.PLUM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 560.0)
	add_child(safe)
	var outer := UI.vbox(8)
	safe.add_child(outer)
	var head := UI.hbox(8)
	outer.add_child(head)
	var col := UI.vbox(10)
	col.name = "Body"
	var sc := UI.scroll(col)
	sc.name = "BodyScroll"
	outer.add_child(sc)
	var back := UI.icon_button("back", 52.0, "secondary")
	back.name = "BackButton"
	back.sound = "back"
	back.pressed.connect(func() -> void: leave_to("hotel"))
	head.add_child(back)
	var t := UI.label("%s's memory" % HotelPanels.who(g), 22, Pal.LINEN, true, HORIZONTAL_ALIGNMENT_LEFT)
	t.name = "PuzzleTitle"
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(HotelPanels.Portrait.new(g, 60.0))
	var mem := UI.card(14.0, Pal.LINEN, false)
	mem.name = "MemoryCard"
	var ml := UI.label("\"%s\"" % str(hotel.puzzle(gid)["memory"]), 16, Pal.INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mem.add_child(ml)
	col.add_child(mem)
	var note := UI.card(10.0, Pal.PLUM_SOFT, false)
	note.name = "NoteCard"
	_note = UI.label("", 15, Pal.LINEN, true, HORIZONTAL_ALIGNMENT_LEFT)
	_note.name = "NoteLabel"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_child(_note)
	col.add_child(note)
	if kind == "sort":
		_build_sort(col)
	else:
		_build_place(col)
	_drag_layer = DragLayer.new()
	add_child(_drag_layer)
	App.set_state("PLAYING")


func _leave_soon() -> void:
	App.go("hotel", {})


func say(text: String) -> void:
	_note.text = text


# ---- sort the photos -----------------------------------------------------------------------------------------
class PhotoCard extends Grab:
	var slot: int
	var photo: Dictionary
	var tick: bool = false
	var chosen: bool = false
	var _glyph: HotelPanels.GlyphBox
	var _cap: Label
	var _num: Label
	var _mark: Label

	func _init(p_slot: int) -> void:
		super()
		slot = p_slot
		custom_minimum_size.y = 76
		var row := UI.hbox(10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		_num = UI.label(str(slot + 1), 22, Pal.INK_SOFT, true)
		_num.custom_minimum_size.x = 24
		_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(_num)
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", UI.box_style(Color("E8D9BF"), 6.0, 4.0, Color("B9A07A"), 2))
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glyph = HotelPanels.GlyphBox.new("card", 56.0)
		frame.add_child(_glyph)
		row.add_child(frame)
		_cap = UI.label("", 17, Pal.INK, true, HORIZONTAL_ALIGNMENT_LEFT)
		_cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(_cap)
		_mark = UI.label("", 15, Pal.MINT_DEEP.darkened(0.3), true)
		_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(_mark)

	func show_photo(p: Dictionary, p_tick: bool, p_chosen: bool) -> void:
		photo = p
		tick = p_tick
		chosen = p_chosen
		_glyph.glyph = str(p["glyph"])
		_glyph.queue_redraw()
		_cap.text = str(p["caption"])
		_mark.text = "✓ right" if tick else ""
		name = "Photo%sCard" % str(p["id"]).to_pascal_case()
		var border := Pal.GOLD_DEEP if chosen else (Pal.MINT_DEEP if tick else Color(0, 0, 0, 0))
		add_theme_stylebox_override("panel", UI.box_style(Pal.GOLD_PALE if chosen else Pal.LINEN, 14.0, 10.0, border, 3 if (chosen or tick) else 0))


func _build_sort(col: VBoxContainer) -> void:
	col.add_child(UI.label("PUT THE PHOTOS IN ORDER - FIRST AT THE TOP", 13, Pal.GOLD_PALE, true, HORIZONTAL_ALIGNMENT_LEFT))
	var list := UI.vbox(8)
	list.name = "Photos"
	col.add_child(list)
	for i in (hotel.puzzle(gid)["photos"] as Array).size():
		var card := PhotoCard.new(i)
		card.tapped.connect(func() -> void: _tap_slot(card.slot))
		card.moved.connect(func(at: Vector2) -> void:
			_drag_layer.glyph = str(card.photo["glyph"])
			_drag_layer.at = at)
		card.dropped.connect(func(at: Vector2) -> void:
			_drag_layer.glyph = ""
			var to := _slot_at(at)
			if to >= 0 and to != card.slot:
				swap(card.slot, to))
		list.add_child(card)
		_cards.append(card)
	var check := UI.button("That's the order", "primary", "check")
	check.name = "CheckButton"
	check.pressed.connect(check_order)
	col.add_child(check)
	_refresh_sort()
	var ps := hotel.puzzle_state(gid)
	if int(ps["checks"]) > 0 and not (ps["checked"] as Array).is_empty():
		say("You've tried this before - ticked photos are already in the right place.")
	else:
		say("Drag a photo onto another to swap them, or tap one and then the other.")


func _slot_at(at: Vector2) -> int:
	for c in _cards:
		if (c as Control).get_global_rect().has_point(at):
			return int((c as PhotoCard).slot)
	return -1


func _refresh_sort() -> void:
	var ps := hotel.puzzle_state(gid)
	var order: Array = ps["order"]
	var checked: Array = ps["checked"]
	for i in _cards.size():
		var p: Dictionary = {}
		for ph in hotel.puzzle(gid)["photos"]:
			if str(ph["id"]) == str(order[i]):
				p = ph
		(_cards[i] as PhotoCard).show_photo(p, checked.size() > i and bool(checked[i]), i == selected)


func _tap_slot(i: int) -> void:
	if solved:
		return
	if selected < 0:
		selected = i
		Audio.play("tap")
		say("Now tap the photo to swap it with.")
	elif selected == i:
		selected = -1
	else:
		swap(selected, i)
		return
	_refresh_sort()


func swap(a: int, b: int) -> void:
	selected = -1
	if bool(hotel.sort_swap(gid, a, b)["ok"]):
		Audio.play("swap")
		Save.commit()
		say("Swapped. When the story reads top to bottom, tap \"That's the order\".")
	_refresh_sort()


func check_order() -> void:
	if solved:
		return
	var r := hotel.sort_check(gid)
	if not bool(r["ok"]):
		return
	if bool(r["correct"]):
		_solved()
		return
	Audio.play("nope")
	App.haptic(20)
	say(str(r["text"]))
	Save.commit()
	_refresh_sort()


# ---- place the object -----------------------------------------------------------------------------------------
class ObjectCard extends Grab:
	var obj: Dictionary
	var _mark: Label

	func _init(p_obj: Dictionary) -> void:
		super()
		obj = p_obj
		name = "Object%sCard" % str(obj["id"]).to_pascal_case()
		custom_minimum_size = Vector2(0, 118)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col := UI.vbox(4)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(col)
		var gb := HotelPanels.GlyphBox.new(str(obj["glyph"]), 54.0)
		gb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(gb)
		var l := UI.label(str(obj["name"]), 14, Pal.INK, true)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(l)
		_mark = UI.label("", 14, Pal.ROSE.darkened(0.35), true)
		_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(_mark)

	func show_state(tried: bool, chosen: bool) -> void:
		_mark.text = "✕ not this" if tried else ""
		modulate.a = 0.75 if tried else 1.0
		add_theme_stylebox_override("panel", UI.box_style(Pal.GOLD_PALE if chosen else Pal.LINEN, 14.0, 8.0, Pal.GOLD_DEEP if chosen else Color(0, 0, 0, 0), 3 if chosen else 0))


func _build_place(col: VBoxContainer) -> void:
	_spot = Spot.new(hotel, gid)
	_spot.name = "Spot"
	(_spot as Spot).tapped.connect(func() -> void:
		if not selected_obj.is_empty():
			place(selected_obj))
	col.add_child(_spot)
	col.add_child(UI.label("WHICH ONE BELONGS THERE?", 13, Pal.GOLD_PALE, true, HORIZONTAL_ALIGNMENT_LEFT))
	var grid := GridContainer.new()
	grid.name = "Objects"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	for o in hotel.puzzle(gid)["objects"]:
		var card := ObjectCard.new(o)
		var oid := str(o["id"])
		card.tapped.connect(func() -> void:
			if solved:
				return
			selected_obj = "" if selected_obj == oid else oid
			Audio.play("tap")
			if not selected_obj.is_empty():
				say("Now tap %s to put it there." % str(hotel.puzzle(gid)["spot"]))
			_refresh_place())
		card.moved.connect(func(at: Vector2) -> void:
			_drag_layer.glyph = str(o["glyph"])
			_drag_layer.at = at
			(_spot as Spot).hot = _spot.get_global_rect().has_point(at + Vector2(0, -50)))
		card.dropped.connect(func(at: Vector2) -> void:
			_drag_layer.glyph = ""
			(_spot as Spot).hot = false
			if _spot.get_global_rect().has_point(at + Vector2(0, -50)):
				place(oid))
		grid.add_child(card)
		_cards.append(card)
	_refresh_place()
	if not (hotel.puzzle_state(gid)["tried"] as Array).is_empty():
		say("Some things you've already tried are marked. Which one does the memory ask for?")
	else:
		say("Drag the right thing onto %s - or tap it, then the spot." % str(hotel.puzzle(gid)["spot"]))


func _refresh_place() -> void:
	var tried: Array = hotel.puzzle_state(gid)["tried"]
	for c in _cards:
		var oc := c as ObjectCard
		oc.show_state(tried.has(str(oc.obj["id"])), str(oc.obj["id"]) == selected_obj)


func place(object_id: String) -> void:
	if solved:
		return
	selected_obj = ""
	var r := hotel.place_try(gid, object_id)
	if not bool(r["ok"]):
		return
	if bool(r["correct"]):
		_solved()
		return
	Audio.play("nope")
	App.haptic(20)
	say(str(r["text"]))
	Save.commit()
	_refresh_place()


# ---- solved ---------------------------------------------------------------------------------------------------
func _solved() -> void:
	solved = true
	hotel.events.clear()
	Audio.play("solved")
	App.haptic(40)
	Save.flush()
	say("That's it.")
	leave_to("hotel", {"farewell": gid})


func leave_to(screen: String, args: Dictionary = {}) -> void:
	if _leaving:
		return
	_leaving = true
	Save.flush()
	App.go(screen, args)


func leave_to_home() -> void:
	leave_to("home")


func on_back() -> bool:
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if Save != null and hotel != null:
			Save.commit()
