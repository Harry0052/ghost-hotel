class_name HotelView
extends Control
## The dollhouse cutaway: three floors of three rooms over the lobby, with
## the elevator up the side. Every room shows its features as icons (named in
## words wherever a guest is being placed); guests wait in the lobby and stay
## in their rooms; a keepsake left behind sparkles where its guest stayed.
## Answers "what is under this finger?" from the same layout it draws.

const ROOF := 0.06
const FLOOR_H := 0.205

var hotel: Hotel
var area: Rect2 = Rect2(0, 0, 390, 600)
var calm: bool = false
var drag_guest: String = ""
var drag_pos: Vector2 = Vector2.ZERO
var hover_room: String = ""
var hint_room: String = ""
var focus_guest: String = ""           # the tutorial's ring
## The animation being played, if any: {"kind": "arrive"|"farewell"|"floor", "guests"|"guest"|"floor", "k": 0..1}
var seq: Dictionary = {}
var elevator_floor: float = -1.0       # -1 is the lobby; eases towards the floor last used

var _t: float = 0.0
var _cage: float = -1.0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	_cage = elevator_floor if calm else lerpf(_cage, elevator_floor, clampf(delta * 3.0, 0.0, 1.0))
	queue_redraw()


# ---- layout ----------------------------------------------------------------------------------------------
func building() -> Rect2:
	return Rect2(area.position + Vector2(6, 0), area.size - Vector2(12, 0))


func shaft() -> Rect2:
	var b := building()
	var w := clampf(b.size.x * 0.075, 22.0, 34.0)
	return Rect2(b.end.x - w, b.position.y + b.size.y * ROOF, w, b.size.y * (1.0 - ROOF))


func floor_rect(f: int) -> Rect2:
	var b := building()
	var top := b.position.y + b.size.y * ROOF + b.size.y * FLOOR_H * float(2 - f)
	return Rect2(b.position.x, top, b.size.x - shaft().size.x - 4.0, b.size.y * FLOOR_H)


func lobby_rect() -> Rect2:
	var b := building()
	var top := floor_rect(0).end.y
	return Rect2(b.position.x, top, b.size.x - shaft().size.x - 4.0, b.end.y - top)


func room_rect(room_id: String) -> Rect2:
	var r := hotel.room(room_id)
	if r.is_empty():
		return Rect2()
	var fr := floor_rect(int(r["floor"]))
	var on := hotel.rooms_on(int(r["floor"]))
	var i := on.find(r)
	var gap := 4.0
	var w := (fr.size.x - gap * float(on.size() + 1)) / float(on.size())
	return Rect2(fr.position.x + gap + float(i) * (w + gap), fr.position.y + gap, w, fr.size.y - gap)


## Where a lobby guest stands: spread along the lobby floor, right of the desk.
func lobby_slot(i: int, n: int) -> Vector2:
	var l := lobby_rect()
	var x0 := l.position.x + l.size.x * 0.36
	var x1 := l.end.x - l.size.x * 0.1
	var x := (x0 + x1) * 0.5 if n <= 1 else lerpf(x0, x1, float(i) / float(n - 1))
	return Vector2(x, l.end.y - l.size.y * 0.36)


func ghost_r() -> float:
	return clampf(minf(lobby_rect().size.y * 0.2, lobby_rect().size.x * 0.075), 16.0, 30.0)


func guest_pos(gid: String) -> Vector2:
	var st := hotel.state_of(gid)
	if st == "lobby":
		var l := hotel.lobby()
		return lobby_slot(l.find(gid), l.size())
	if st == "room":
		var rr := room_rect(hotel.room_of(gid))
		return Vector2(rr.get_center().x, rr.end.y - rr.size.y * 0.42)
	if st == "gone":
		var rr := room_rect(str(hotel.gs(gid)["stayed"]))
		return Vector2(rr.get_center().x, rr.end.y - rr.size.y * 0.42)
	return Vector2(lobby_rect().end.x, lobby_rect().end.y - lobby_rect().size.y * 0.36)


func guest_at(p: Vector2) -> String:
	var best := ""
	var best_d := ghost_r() * 1.6
	for gid in hotel.lobby() + hotel.staying():
		if str(gid) == drag_guest:
			continue
		var d := p.distance_to(guest_pos(str(gid)))
		if d < best_d:
			best_d = d
			best = str(gid)
	return best


func room_at(p: Vector2) -> String:
	for r in hotel.rooms():
		if room_rect(str(r["id"])).grow(2.0).has_point(p):
			return str(r["id"])
	return ""


## A keepsake still waiting to be picked up, under the finger.
func keepsake_at(p: Vector2) -> String:
	for gid in hotel.s["unclaimed"]:
		if _hidden_by_seq(str(gid)):
			continue
		if p.distance_to(keepsake_pos(str(gid))) < 30.0:
			return str(gid)
	return ""


func keepsake_pos(gid: String) -> Vector2:
	var rr := room_rect(str(hotel.gs(gid)["stayed"]))
	return Vector2(rr.get_center().x, rr.end.y - rr.size.y * 0.4)


func closed_floor_at(p: Vector2) -> int:
	for f in range(hotel.floors_open(), hotel.floor_count()):
		if floor_rect(f).has_point(p):
			return f
	return -1


# ---- drawing ----------------------------------------------------------------------------------------------
func _draw() -> void:
	if hotel == null:
		return
	var b := building()
	# the roof and the walls behind everything
	var roof_top := b.position.y
	var roof_base := b.position.y + b.size.y * ROOF
	Draw.shadow(self, Rect2(b.position.x, roof_base, b.size.x, b.end.y - roof_base), 10.0, Vector2(0, 6), 10.0, 0.4)
	ci_polygon([Vector2(b.position.x - 6, roof_base + 2), Vector2(b.get_center().x, roof_top - 4), Vector2(b.end.x + 6, roof_base + 2)], Color("4A2E3E"))
	Draw.rounded_rect(self, Rect2(b.position.x, roof_base, b.size.x, b.end.y - roof_base), Color("3A2A3E"), 6.0)
	for f in hotel.floor_count():
		_draw_floor(f)
	_draw_lobby()
	_draw_shaft()
	for gid in hotel.staying():
		if str(gid) != drag_guest and not _hidden_by_seq(str(gid)):
			_draw_guest(str(gid), guest_pos(str(gid)), "calm", true)
	for gid in hotel.s["unclaimed"]:
		if not _hidden_by_seq(str(gid)):
			_draw_keepsake(str(gid), keepsake_pos(str(gid)))
	_draw_sequence()
	if not drag_guest.is_empty():
		var g := hotel.guest(drag_guest)
		GhostArt.draw(self, drag_pos + Vector2(0, -ghost_r() * 1.6), ghost_r() * 1.1, g, _t, calm)
		if not hover_room.is_empty():
			_draw_room_tag(hover_room)


func ci_polygon(pts: Array, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array(pts), col)


func _draw_floor(f: int) -> void:
	var fr := floor_rect(f)
	if f >= hotel.floors_open():
		var floor_seq := str(seq.get("kind", "")) == "floor" and int(seq.get("floor", -1)) == f
		RoomArt.boarded(self, fr.grow(-2.0))
		var sign := Rect2(fr.get_center() - Vector2(70, 22), Vector2(140, 44))
		Draw.rounded_rect(self, sign, Pal.LINEN, 8.0)
		Draw.rounded_outline(self, sign, Pal.GOLD_DEEP, 8.0, 2.0)
		if UI.font_bold != null:
			var nxt := f == hotel.next_floor()
			Draw.text(self, UI.font_bold, sign.get_center() + Vector2(0, -8), "RESTORE" if nxt else "CLOSED", UI.fs(13), Pal.INK)
			Draw.text(self, UI.font, sign.get_center() + Vector2(0, 10), "%d gratitude" % hotel.floor_cost(f) if nxt else "floor %d" % (f + 1), UI.fs(12), Pal.INK_SOFT)
		if not floor_seq:
			return
	for r in hotel.rooms_on(f):
		var id := str(r["id"])
		var rr := room_rect(id)
		var restored := _restored(id)
		RoomArt.draw(self, rr, id, restored, _t, calm)
		# features as icons on a little linen strip along the skirting
		var tr: Array = r["traits"]
		var ir := clampf(rr.size.y * 0.085, 7.0, 11.0)
		var strip := Rect2(rr.position.x + 3, rr.end.y - ir * 2.0 - 6.0, rr.size.x - 6, ir * 2.0 + 4.0)
		Draw.rounded_rect(self, strip, Draw.alpha(Pal.LINEN, 0.92), ir + 2.0)
		for k in tr.size():
			var cx := strip.position.x + strip.size.x * (float(k) + 0.5) / float(tr.size())
			Glyph.draw(self, Vector2(cx, strip.get_center().y), ir, str(tr[k]), Pal.INK)
		if UI.font_bold != null:
			Draw.text(self, UI.font_bold, Vector2(rr.get_center().x, rr.position.y + 11.0), str(r["name"]).to_upper(), UI.fs(12), Pal.LINEN, 4, Draw.alpha(Pal.PLUM_DEEP, 0.85))
		if id == hint_room:
			Draw.rounded_outline(self, rr.grow(2.0), Draw.alpha(Pal.GOLD, 0.7 + (0.0 if calm else 0.3 * sin(_t * 5.0))), 6.0, 3.5)
		if id == hover_room:
			var ok := hotel.occupant(id).is_empty() and hotel.room_open(id)
			Draw.rounded_outline(self, rr.grow(1.0), Pal.MINT if ok else Pal.ROSE, 6.0, 3.0)
	if str(seq.get("kind", "")) == "floor" and int(seq.get("floor", -1)) == f:
		# the dust sheets lifting away
		var k := float(seq.get("k", 0.0))
		var lift := fr.grow(-2.0)
		lift.position.y -= fr.size.y * k * 0.6
		var a := clampf(1.0 - k * 1.2, 0.0, 1.0)
		Draw.rounded_rect(self, lift, Draw.alpha(Pal.LINEN_DEEP, a * 0.95), 6.0)
		for i in 6:
			Draw.star(self, fr.position + Vector2(fr.size.x * (0.1 + 0.16 * i), fr.size.y * (0.3 + 0.4 * fmod(i * 0.37, 1.0)) - fr.size.y * k * 0.3), 5.0 * (1.0 - k) + 2.0, Draw.alpha(Pal.GOLD_PALE, 1.0 - k), 2.0)


## A room is restored once a guest has moved on from it.
func _restored(room_id: String) -> bool:
	for g in hotel.guests():
		var gid := str(g["id"])
		if hotel.state_of(gid) == "gone" and str(hotel.gs(gid)["stayed"]) == room_id:
			if str(seq.get("kind", "")) == "farewell" and str(seq.get("guest", "")) == gid and float(seq.get("k", 1.0)) < 0.6:
				return false
			return true
	return false


func _draw_lobby() -> void:
	var l := lobby_rect()
	Draw.rounded_rect(self, l, Color("5E3F55"), 4.0)
	var fl := Rect2(l.position.x, l.end.y - l.size.y * 0.24, l.size.x, l.size.y * 0.24)
	Draw.rounded_rect(self, fl, Pal.FLOOR, 3.0)
	var owned := func(id: String) -> bool: return (hotel.s["furniture"] as Array).has(id)
	if owned.call("rug"):
		Draw.ellipse(self, Vector2(l.get_center().x + l.size.x * 0.1, fl.position.y + fl.size.y * 0.5), Vector2(l.size.x * 0.32, fl.size.y * 0.3), Color("A33A4A"), 24)
		Draw.ellipse(self, Vector2(l.get_center().x + l.size.x * 0.1, fl.position.y + fl.size.y * 0.5), Vector2(l.size.x * 0.27, fl.size.y * 0.2), Color("C9504F"), 24)
	if owned.call("chandelier"):
		var ch := Vector2(l.get_center().x + l.size.x * 0.1, l.position.y + 18)
		draw_line(Vector2(ch.x, l.position.y), ch, Pal.GOLD, 1.5)
		Draw.glow(self, ch + Vector2(0, 6), 40.0, Draw.alpha(Pal.GOLD, 0.25), 16)
		for k in 5:
			var a := 0.2 + (PI - 0.4) * k / 4.0
			draw_circle(ch + Vector2(cos(a), sin(a)) * 14.0, 3.0, Pal.GOLD_PALE)
	if owned.call("portrait"):
		var pr := Rect2(l.position.x + l.size.x * 0.44, l.position.y + 10, 30, 36)
		Draw.rounded_rect(self, pr, Pal.GOLD_DEEP, 3.0)
		Draw.rounded_rect(self, pr.grow(-3), Color("3A4A3E"), 2.0)
		GhostArt.draw(self, pr.get_center() + Vector2(0, -2), 9.0, {"color": "D9D2C5", "hat": "tophat"}, 0.0, true)
	if owned.call("clock"):
		var cr := Rect2(l.end.x - 30, fl.position.y - 56, 20, 58)
		Draw.rounded_rect(self, cr, Color("6B4A2E"), 4.0)
		draw_circle(cr.position + Vector2(10, 12), 7.0, Pal.LINEN)
		draw_line(cr.position + Vector2(10, 12), cr.position + Vector2(10, 7), Pal.INK, 1.5)
		var sw := 0.0 if calm else sin(_t * 3.0) * 4.0
		draw_line(cr.position + Vector2(10, 24), cr.position + Vector2(10 + sw, 46), Pal.GOLD, 2.0)
	if owned.call("fern_pot"):
		var fp := Vector2(l.position.x + l.size.x * 0.3, fl.position.y + 4)
		Draw.rounded_rect(self, Rect2(fp - Vector2(8, 10), Vector2(16, 14)), Color("B8643E"), 3.0)
		for k in 5:
			var a := -PI * 0.5 + (k - 2) * 0.45
			Draw.capsule(self, fp - Vector2(0, 10), fp - Vector2(0, 10) + Vector2(cos(a), sin(a)) * 18.0, 5.0, Color("5FA36B"))
	# the check-in desk with its bell
	var desk := Rect2(l.position.x + 8, fl.position.y - l.size.y * 0.22, l.size.x * 0.24, l.size.y * 0.22 + 6)
	Draw.rounded_rect(self, desk, Color("8C5A3E"), 4.0)
	Draw.rounded_rect(self, Rect2(desk.position - Vector2(4, 4), Vector2(desk.size.x + 8, 8)), Color("A8714E"), 3.0)
	Draw.arc(self, desk.position + Vector2(desk.size.x * 0.7, -4), 6.0, PI, TAU, Pal.GOLD, 5.0)
	draw_circle(desk.position + Vector2(desk.size.x * 0.7, -11), 1.8, Pal.GOLD)
	if UI.font_bold != null:
		Draw.text(self, UI.font_bold, Vector2(desk.get_center().x, desk.get_center().y + 3), "LOBBY", UI.fs(12), Pal.LINEN)
	# the front door
	var door := Rect2(l.end.x - l.size.x * 0.13, fl.position.y - l.size.y * 0.42, l.size.x * 0.1, l.size.y * 0.42)
	if not owned.call("clock"):
		Draw.rounded_rect(self, door, Color("3A2230"), door.size.x * 0.5)
		draw_circle(door.position + Vector2(door.size.x * 0.25, door.size.y * 0.55), 2.0, Pal.GOLD)
	var waiting := hotel.lobby()
	for i in waiting.size():
		var gid := str(waiting[i])
		if gid == drag_guest or _hidden_by_seq(gid):
			continue
		_draw_guest(gid, lobby_slot(i, waiting.size()), "sad" if not (hotel.gs(gid)["tries"] as Array).is_empty() else "calm", false)
		if UI.font_bold != null:
			var p := lobby_slot(i, waiting.size())
			Draw.text(self, UI.font_bold, p + Vector2(0, ghost_r() * 1.55), HotelPanels.who(hotel.guest(gid)), UI.fs(12), Pal.LINEN, 4, Draw.alpha(Pal.PLUM_DEEP, 0.85))


func _draw_shaft() -> void:
	var sh := shaft()
	Draw.rounded_rect(self, sh, Color("231B2E"), 4.0)
	draw_line(Vector2(sh.get_center().x, sh.position.y), Vector2(sh.get_center().x, sh.end.y), Draw.alpha(Pal.LINEN, 0.15), 1.0)
	var col := Color(str(hotel.skin_def(str(hotel.s["skin"])).get("color", "ECC585")))
	var y_of := func(f: float) -> float:
		if f < 0.0:
			return lobby_rect().end.y - lobby_rect().size.y * 0.55
		var top := floor_rect(int(floor(f))).get_center().y
		var bot := floor_rect(int(ceil(f))).get_center().y
		return lerpf(top, bot, f - floor(f))
	var y: float = y_of.call(_cage) if _cage >= 0.0 else lerpf(y_of.call(0.0), y_of.call(-1.0), clampf(-_cage, 0.0, 1.0))
	var cage := Rect2(sh.position.x + 3, y - 18, sh.size.x - 6, 36)
	Draw.rounded_rect(self, cage, col, 4.0)
	for k in 3:
		var x := cage.position.x + cage.size.x * (0.25 + 0.25 * k)
		draw_line(Vector2(x, cage.position.y + 3), Vector2(x, cage.end.y - 3), Draw.darken(col, 0.35), 1.5)
	draw_line(Vector2(cage.get_center().x, sh.position.y), Vector2(cage.get_center().x, cage.position.y), Draw.darken(col, 0.2), 1.5)


func _draw_guest(gid: String, p: Vector2, mood: String, in_room: bool) -> void:
	var g := hotel.guest(gid)
	var r := ghost_r() * (0.78 if in_room else 1.0)
	if gid == focus_guest:
		Draw.ring(self, p, r * 1.7 + (0.0 if calm else 2.0 * sin(_t * 4.0)), Pal.GOLD, 3.0)
	GhostArt.draw(self, p, r, g, _t, calm, 0.0, 1.0, mood)
	if in_room:
		# a thought bubble: there's a memory to help with
		var b := p + Vector2(r * 1.05, -r * 1.25)
		draw_circle(b, r * 0.55, Pal.LINEN)
		draw_circle(b + Vector2(-r * 0.45, r * 0.5), r * 0.12, Pal.LINEN)
		var kind := str(hotel.puzzle(gid)["type"])
		Glyph.draw(self, b, r * 0.4, "card" if kind == "sort" else "heart")


func _draw_keepsake(gid: String, p: Vector2) -> void:
	var k: Dictionary = hotel.guest(gid)["keepsake"]
	var pulse := 0.0 if calm else sin(_t * 4.0) * 0.15
	Draw.glow(self, p, 24.0 * (1.0 + pulse), Draw.alpha(Pal.GOLD, 0.5), 14)
	draw_circle(p, 14.0, Pal.LINEN)
	Draw.ring(self, p, 14.0, Pal.GOLD, 2.5)
	Glyph.draw(self, p, 10.0, str(k["glyph"]))


## A name, the room's features in words, and whether it's taken: shown over the room under a dragged guest.
func _draw_room_tag(room_id: String) -> void:
	if UI.font == null:
		return
	var r := hotel.room(room_id)
	var rr := room_rect(room_id)
	var lines: PackedStringArray = []
	for t in r["traits"]:
		lines.append(str(hotel.trait_def(str(t))["name"]))
	var who := hotel.occupant(room_id)
	var head := str(r["name"])
	var sub := ", ".join(lines)
	if not hotel.room_open(room_id):
		sub = "Not restored yet"
	elif not who.is_empty():
		sub = "Taken: %s" % str(hotel.guest(who)["short"])
	var fs := UI.fs(13)
	var w := maxf(UI.font_bold.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, UI.font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) + 20.0
	var box := Rect2(Vector2(clampf(rr.get_center().x - w * 0.5, 4.0, size.x - w - 4.0), maxf(4.0, rr.position.y - fs * 3.2)), Vector2(w, fs * 3.0))
	Draw.rounded_rect(self, box, Pal.LINEN, 8.0)
	Draw.text(self, UI.font_bold, box.get_center() + Vector2(0, -fs * 0.6), head, fs, Pal.INK)
	Draw.text(self, UI.font, box.get_center() + Vector2(0, fs * 0.65), sub, fs, Pal.INK_SOFT)


# ---- the animations (always skippable; the rules never wait on them) ---------------------------------------
func _hidden_by_seq(gid: String) -> bool:
	var kind := str(seq.get("kind", ""))
	if kind == "arrive":
		return (seq.get("guests", []) as Array).has(gid)
	if kind == "farewell":
		return str(seq.get("guest", "")) == gid
	return false


func _draw_sequence() -> void:
	var kind := str(seq.get("kind", ""))
	var k := float(seq.get("k", 0.0))
	if kind == "arrive":
		var gl: Array = seq.get("guests", [])
		var waiting := hotel.lobby()
		var door := Vector2(lobby_rect().end.x - lobby_rect().size.x * 0.08, lobby_rect().end.y - lobby_rect().size.y * 0.36)
		for i in gl.size():
			var gid := str(gl[i])
			var kk := clampf(k * 1.4 - float(i) * 0.2, 0.0, 1.0)
			var to := lobby_slot(waiting.find(gid), waiting.size()) if waiting.has(gid) else door
			var p := door.lerp(to, ease(kk, -2.0)) + Vector2(0, -sin(kk * PI) * 20.0)
			GhostArt.draw(self, p, ghost_r(), hotel.guest(gid), _t, calm, 0.0, clampf(kk * 2.0, 0.0, 1.0))
	elif kind == "farewell":
		var gid := str(seq.get("guest", ""))
		var p := guest_pos(gid)
		var rise := ease(clampf((k - 0.35) / 0.65, 0.0, 1.0), 2.0)
		var glow := clampf(k / 0.35, 0.0, 1.0)
		GhostArt.draw(self, p + Vector2(0, -rise * 80.0), ghost_r() * 0.9, hotel.guest(gid), _t, calm, glow, 1.0 - rise, "happy")
		if k > 0.5:
			var kp := keepsake_pos(gid)
			Draw.glow(self, kp, 30.0 * (k - 0.5) * 2.0, Draw.alpha(Pal.GOLD, 0.6), 14)
		for i in 8:
			var a := TAU * float(i) / 8.0 + _t
			Draw.star(self, p + Vector2(cos(a), sin(a)) * (20.0 + 50.0 * k) + Vector2(0, -rise * 60.0), 4.0, Draw.alpha(Pal.GOLD_PALE, 1.0 - k), 1.6)
