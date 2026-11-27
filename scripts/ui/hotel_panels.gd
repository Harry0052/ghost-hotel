class_name HotelPanels
extends RefCounted
## The hotel's dialogs: a guest's check-in card, a room's details, a guest
## moving on (with what they left), a chapter done, and the finale.


## A ghost drawn into a control (for cards and the journal).
class Portrait extends Control:
	var g: Dictionary
	var mood: String = "calm"
	var glow: float = 0.0
	var _t: float = 0.0

	func _init(guest: Dictionary, px: float = 96.0, p_mood: String = "calm") -> void:
		g = guest
		mood = p_mood
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.32
		GhostArt.draw(self, size * 0.5 + Vector2(0, -r * 0.1), r, g, _t, App.reduced_motion(), glow, 1.0, mood)


## A glyph drawn into a small square control.
class GlyphBox extends Control:
	var glyph: String
	var ink: Color

	func _init(p_glyph: String, px: float = 28.0, p_ink: Color = Pal.INK) -> void:
		glyph = p_glyph
		ink = p_ink
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Glyph.draw(self, size * 0.5, minf(size.x, size.y) * 0.45, glyph, ink)


## A room feature: its icon AND its word (never colour alone).
static func chip(h: Hotel, trait_id: String, bg: Color = Pal.LINEN_DEEP, mark: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box_style(bg, 14.0, 6.0))
	p.name = "Trait%s" % trait_id.to_pascal_case()
	var row := UI.hbox(4)
	p.add_child(row)
	row.add_child(GlyphBox.new(trait_id, 22.0))
	var text := str(h.trait_def(trait_id)["name"])
	if not mark.is_empty():
		text = "%s %s" % [mark, text]
	row.add_child(UI.label(text, 14, Pal.INK, true))
	return p


static func chips(h: Hotel, ids: Array, bg: Color = Pal.LINEN_DEEP, mark: String = "") -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	for id in ids:
		flow.add_child(chip(h, str(id), bg, mark))
	return flow


## A guest's short name (or any phrase) with a capital first letter: "the Captain" -> "The Captain".
static func who(g: Dictionary, text: String = "") -> String:
	var n := text if not text.is_empty() else str(g["short"])
	return n.substr(0, 1).to_upper() + n.substr(1)


static func _wrap(text: String, px: float, color: Color = Pal.INK_SOFT, bold: bool = false, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := UI.label(text, px, color, bold, align)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A guest's card at the desk: who they are, what they need, what they can't stand, and (after a wrong room) where to try.
static func check_in(h: Hotel, gid: String) -> KitModal:
	var g := h.guest(gid)
	var md := KitModal.new(str(g["name"]), true, 400.0)
	md.name = "CheckInModal"
	var top := UI.hbox(10)
	var port := Portrait.new(g, 84.0, "sad" if not (h.gs(gid)["tries"] as Array).is_empty() else "calm")
	top.add_child(port)
	var col := UI.vbox(2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_wrap(who(g, str(g["role"])), 14, Pal.INK_SOFT, true))
	col.add_child(_wrap("\"%s\"" % str(g["hello"]), 15, Pal.INK))
	top.add_child(col)
	md.add(top)
	md.add(_wrap(str(g["story"]), 15, Pal.INK_SOFT))
	md.add(UI.label("NEEDS", 13, Pal.INK_SOFT, true, HORIZONTAL_ALIGNMENT_LEFT))
	var needs := chips(h, g["needs"], Color("D7EEE9"))
	needs.name = "Needs"
	md.add(needs)
	if not (g["dislikes"] as Array).is_empty():
		md.add(UI.label("CAN'T STAND", 13, Pal.INK_SOFT, true, HORIZONTAL_ALIGNMENT_LEFT))
		var dis := chips(h, g["dislikes"], Color("F6D9DC"), "✕")
		dis.name = "Dislikes"
		md.add(dis)
	var tries: Array = h.gs(gid)["tries"]
	if not tries.is_empty():
		var names: PackedStringArray = []
		for t in tries:
			names.append(str(h.room(str(t))["name"]))
		var good := h.good_room(gid)
		var hint := _wrap("Tried: %s. Hint: the %s has everything %s needs." % [", ".join(names), str(h.room(good)["name"]), str(g["short"])], 15, Pal.INK, true)
		hint.name = "HintText"
		md.add(hint)
	md.add_button("Choose a room", "primary", "ok", Callable(), "arrow_up")
	return md


## A room up close: its features in words, who is staying, and the way into their memory.
static func room_info(h: Hotel, room_id: String) -> KitModal:
	var r := h.room(room_id)
	var md := KitModal.new(str(r["name"]), true, 400.0)
	md.name = "RoomModal"
	var pic := RoomPicture.new(h, room_id)
	md.add(pic)
	md.add(chips(h, r["traits"]))
	var who := h.occupant(room_id)
	if not h.room_open(room_id):
		md.add(_wrap("Still under dust sheets. Restore this floor to open it.", 15))
		md.add_button("Close", "secondary", "ok")
	elif not who.is_empty():
		var g := h.guest(who)
		md.add(_wrap("%s is settled in. %s" % [str(g["name"]), str(g["story"])], 15))
		var kind := str(h.puzzle(who)["type"])
		md.add(_wrap("Help with the memory: %s." % ("put the old photos in order" if kind == "sort" else "find what belongs on %s" % str(h.puzzle(who)["spot"])), 15, Pal.INK, true))
		md.add_button("Help with the memory", "primary", "help", Callable(), "heart")
		md.add_button("Not yet", "ghost", "ok")
	else:
		var stayed := ""
		for g in h.guests():
			if h.state_of(str(g["id"])) == "gone" and str(h.gs(str(g["id"]))["stayed"]) == room_id:
				stayed = str(g["name"])
		md.add(_wrap("Restored: %s stayed here and moved on." % stayed if not stayed.is_empty() else "Empty. Drag a waiting guest here if it has everything they need.", 15))
		md.add_button("Close", "secondary", "ok")
	return md


class RoomPicture extends Control:
	var h: Hotel
	var room_id: String
	var _t: float = 0.0

	func _init(p_h: Hotel, p_room: String) -> void:
		h = p_h
		room_id = p_room
		custom_minimum_size = Vector2(0, 150)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var restored := false
		for g in h.guests():
			if h.state_of(str(g["id"])) == "gone" and str(h.gs(str(g["id"]))["stayed"]) == room_id:
				restored = true
		RoomArt.draw(self, r, room_id, restored, _t, App.reduced_motion())
		var who := h.occupant(room_id)
		if not who.is_empty():
			GhostArt.draw(self, Vector2(size.x * 0.5, size.y * 0.55), size.y * 0.24, h.guest(who), _t, App.reduced_motion())


## A guest has moved on: what they did, what they left, what it earned.
static func moved_on(h: Hotel, gid: String) -> KitModal:
	var g := h.guest(gid)
	var md := KitModal.new("%s moves on" % who(g), false, 400.0)
	md.name = "MovedOnModal"
	var port := Portrait.new(g, 110.0, "happy")
	port.glow = 0.8
	port.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	md.add(port)
	md.add(_wrap(str(g["farewell"]), 16, Pal.INK, false, HORIZONTAL_ALIGNMENT_CENTER))
	var k: Dictionary = g["keepsake"]
	var row := UI.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(GlyphBox.new(str(k["glyph"]), 40.0))
	var kl := UI.label("Keepsake: %s" % str(k["name"]), 15, Pal.INK, true)
	kl.name = "KeepsakeLabel"
	row.add_child(kl)
	md.add(row)
	var gl := UI.label("+%d gratitude" % int(h.db["tuning"]["gratitude_per_guest"]), 15, Pal.MINT_DEEP.darkened(0.25), true, HORIZONTAL_ALIGNMENT_CENTER)
	gl.name = "GratitudeGain"
	md.add(gl)
	var ch := h.chapter(str(g["chapter"]))
	md.add(UI.label("%s: %d of %d guests at peace" % [str(ch["name"]), h.at_peace(str(ch["id"])), (ch["guests"] as Array).size()], 14, Pal.INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER))
	md.add_button("Continue", "primary", "ok", Callable(), "play")
	md.add_button("Journal", "secondary", "open_journal", Callable(), "book")
	return md


## Every guest on a floor has moved on: the floor is at peace, and the next can be restored.
static func chapter_done(h: Hotel, chapter_id: String) -> KitModal:
	var ch := h.chapter(chapter_id)
	var md := KitModal.new("%s is at peace" % str(ch["name"]), false, 400.0)
	md.name = "ChapterModal"
	var row := UI.hbox(4)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for gid in ch["guests"]:
		row.add_child(Portrait.new(h.guest(str(gid)), 72.0, "happy"))
	md.add(row)
	var nxt := h.next_floor()
	if nxt >= 0:
		md.add(_wrap("Every guest on this floor has moved on, and their rooms are restored. Restoring %s takes %d gratitude - you have %d." % [str(h.chapters()[nxt]["name"]).to_lower(), h.floor_cost(nxt), int(h.s["gratitude"])], 15, Pal.INK, false, HORIZONTAL_ALIGNMENT_CENTER))
		md.add_button("Restore the next floor", "primary", "restore_next", Callable(), "arrow_up")
		md.add_button("Later", "ghost", "ok")
	else:
		md.add_button("Continue", "primary", "ok", Callable(), "play")
	return md


static func finale(h: Hotel) -> KitModal:
	var md := KitModal.new("The hotel is whole again", false, 400.0)
	md.name = "FinaleModal"
	md.add(_wrap("Every door stands open. Nine guests found their way home from here, and each left something behind. The founder's key hangs on its hook; the lamps are lit on every floor.\n\nThe hotel will always have a room for whoever comes next.", 16, Pal.INK, false, HORIZONTAL_ALIGNMENT_CENTER))
	md.add(UI.label("%d keepsakes in the journal" % (h.s["keepsakes"] as Array).size(), 15, Pal.INK_SOFT, true, HORIZONTAL_ALIGNMENT_CENTER))
	md.add_button("Open the journal", "primary", "open_journal", Callable(), "book")
	md.add_button("Stay a while", "secondary", "ok")
	return md
