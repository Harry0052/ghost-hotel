class_name RoomArt
extends RefCounted
## The rooms of the dollhouse cutaway: each with its own wallpaper and
## furniture. A room whose guest hasn't moved on yet is dusty and dim; once a
## guest has moved on from it, it is restored - warm, lamp lit, a little
## plaque by the door. A floor still closed is boarded up under dust sheets.

const WALLS := {
	"library": Color("7A4E4E"), "conservatory": Color("4E7A68"), "music_room": Color("6E4F7D"),
	"kitchen": Color("A0704E"), "nursery": Color("7D8FB3"), "bathhouse": Color("4F7F8C"),
	"observatory": Color("2E3566"), "ballroom": Color("8C5A74"), "attic": Color("7A6A55"),
}


static func wall(room_id: String) -> Color:
	return WALLS.get(room_id, Pal.WALL)


static func draw(ci: CanvasItem, r: Rect2, room_id: String, restored: bool, t: float, calm: bool) -> void:
	var w := wall(room_id)
	Draw.rounded_rect(ci, r, w, 4.0)
	# wallpaper stripes
	var x := r.position.x + 8.0
	while x < r.end.x:
		ci.draw_line(Vector2(x, r.position.y + 2), Vector2(x, r.end.y - r.size.y * 0.2), Draw.lighten(w, 0.06), 3.0)
		x += 14.0
	# floorboards
	var fl := Rect2(r.position.x, r.end.y - r.size.y * 0.2, r.size.x, r.size.y * 0.2)
	Draw.rounded_rect(ci, fl, Pal.FLOOR if room_id != "bathhouse" else Color("9FB7BE"), 3.0)
	ci.draw_line(fl.position, fl.position + Vector2(fl.size.x, 0), Draw.darken(Pal.FLOOR, 0.25), 2.0)
	_furniture(ci, r, fl.position.y, room_id, t, calm, restored)
	if restored:
		# a lamp glow and a little brass plaque
		Draw.glow(ci, Vector2(r.position.x + r.size.x * 0.82, r.position.y + r.size.y * 0.2), r.size.y * 0.45, Draw.alpha(Pal.GOLD, 0.22), 16)
		ci.draw_circle(Vector2(r.position.x + r.size.x * 0.82, r.position.y + r.size.y * 0.2), 4.0, Pal.GOLD_PALE)
	else:
		Draw.rounded_rect(ci, r, Draw.alpha(Pal.PLUM_DEEP, 0.35), 4.0)
		_cobweb(ci, r.position + Vector2(2, 2), 16.0)


static func _cobweb(ci: CanvasItem, corner: Vector2, s: float) -> void:
	var col := Draw.alpha(Pal.LINEN, 0.35)
	for k in 4:
		var a := PI * 0.5 * float(k) / 3.0
		ci.draw_line(corner, corner + Vector2(cos(a), sin(a)) * s, col, 1.0)
	for ring in [0.45, 0.8]:
		var pts := PackedVector2Array()
		for k in 4:
			var a := PI * 0.5 * float(k) / 3.0
			pts.append(corner + Vector2(cos(a), sin(a)) * s * float(ring))
		ci.draw_polyline(pts, col, 1.0)


static func boarded(ci: CanvasItem, r: Rect2) -> void:
	Draw.rounded_rect(ci, r, Pal.WALL_DUSTY, 4.0)
	for k in 3:
		var y := r.position.y + r.size.y * (0.25 + 0.25 * k)
		var tilt := 6.0 if k % 2 == 0 else -6.0
		Draw.capsule(ci, Vector2(r.position.x + 6, y - tilt), Vector2(r.end.x - 6, y + tilt), 12.0, Color("8C6D55"))
		ci.draw_circle(Vector2(r.position.x + 12, y - tilt * 0.8), 2.0, Color("4A3A2E"))
		ci.draw_circle(Vector2(r.end.x - 12, y + tilt * 0.8), 2.0, Color("4A3A2E"))


static func _furniture(ci: CanvasItem, r: Rect2, floor_y: float, id: String, t: float, calm: bool, restored: bool) -> void:
	var u := minf(r.size.x, r.size.y * 1.4) / 100.0
	var left := r.position.x
	var right := r.end.x
	match id:
		"library":
			for k in 2:
				var sx := left + 6 * u + k * 30 * u
				var shelf := Rect2(sx, r.position.y + 10 * u, 26 * u, floor_y - r.position.y - 10 * u)
				Draw.rounded_rect(ci, shelf, Color("4A2E25"), 2.0)
				for row in 4:
					var y := shelf.position.y + 4 * u + row * shelf.size.y / 4.0
					var bx := shelf.position.x + 2 * u
					var i := 0
					while bx < shelf.end.x - 4 * u:
						var bw := (3 + (i * 7 + row * 3) % 3) * u
						ci.draw_rect(Rect2(bx, y, bw, shelf.size.y / 4.0 - 5 * u), [Color("B04A4A"), Color("4A6FA8"), Color("D6A84E"), Color("5FA36B")][(i + row) % 4])
						bx += bw + 1.0
						i += 1
			# the reading chair
			Draw.rounded_rect(ci, Rect2(right - 34 * u, floor_y - 22 * u, 26 * u, 22 * u), Color("9C3D4E"), 5 * u)
			Draw.rounded_rect(ci, Rect2(right - 36 * u, floor_y - 34 * u, 30 * u, 16 * u), Color("B04A5E"), 6 * u)
		"conservatory":
			# arched glass window with the moon
			var win := Rect2(left + r.size.x * 0.22, r.position.y + 8 * u, r.size.x * 0.56, floor_y - r.position.y - 16 * u)
			Draw.rounded_rect(ci, win, Color("1E2347"), win.size.x * 0.45)
			ci.draw_circle(win.position + Vector2(win.size.x * 0.7, win.size.y * 0.3), 6 * u, Color("F3EBC8"))
			ci.draw_line(Vector2(win.get_center().x, win.position.y + 4), Vector2(win.get_center().x, win.end.y), Draw.alpha(Pal.LINEN, 0.5), 2.0)
			for k in 3:
				var px := left + 12 * u + k * (r.size.x - 24 * u) / 2.0
				Draw.rounded_rect(ci, Rect2(px - 7 * u, floor_y - 10 * u, 14 * u, 10 * u), Color("B8643E"), 2.0)
				var sway := 0.0 if calm else sin(t * 1.5 + k) * 2.0
				for l in 3:
					Draw.ellipse(ci, Vector2(px + (l - 1) * 5 * u + sway, floor_y - 16 * u - l % 2 * 5 * u), Vector2(5 * u, 9 * u), Color("5FA36B") if restored else Color("6E8A6A"), 10)
		"music_room":
			Draw.rounded_rect(ci, Rect2(left + 8 * u, floor_y - 30 * u, 46 * u, 26 * u), Color("231F3B"), 3 * u)
			ci.draw_rect(Rect2(left + 10 * u, floor_y - 18 * u, 42 * u, 6 * u), Pal.WHITE)
			for k in 7:
				ci.draw_line(Vector2(left + 10 * u + k * 6 * u, floor_y - 18 * u), Vector2(left + 10 * u + k * 6 * u, floor_y - 12 * u), Color("8D8A9E"), 1.0)
			ci.draw_rect(Rect2(left + 10 * u, floor_y - 4 * u, 3 * u, 4 * u), Color("231F3B"))
			ci.draw_rect(Rect2(left + 49 * u, floor_y - 4 * u, 3 * u, 4 * u), Color("231F3B"))
			# a gramophone
			Draw.rounded_rect(ci, Rect2(right - 26 * u, floor_y - 12 * u, 16 * u, 12 * u), Color("6B4E3A"), 2.0)
			Draw.triangle(ci, Vector2(right - 18 * u, floor_y - 12 * u), Vector2(right - 32 * u, floor_y - 36 * u), Vector2(right - 6 * u, floor_y - 34 * u), Color("D6A84E"))
			if restored and not calm:
				Glyph.draw(ci, Vector2(right - 20 * u, floor_y - 46 * u + sin(t * 2.0) * 3.0), 6 * u, "note", Pal.GOLD_PALE)
		"kitchen":
			Draw.rounded_rect(ci, Rect2(left + 8 * u, floor_y - 30 * u, 30 * u, 30 * u), Color("3D3A4F"), 2 * u)
			Draw.rounded_rect(ci, Rect2(left + 12 * u, floor_y - 20 * u, 22 * u, 14 * u), Color("F2A65A") if restored else Color("6B5A4A"), 2 * u)
			for k in 3:
				ci.draw_circle(Vector2(left + 14 * u + k * 9 * u, floor_y - 25 * u), 2.5 * u, Pal.LINEN_DEEP)
			ci.draw_rect(Rect2(left + 44 * u, floor_y - 16 * u, right - left - 52 * u, 16 * u), Color("C9A27E"))
			# pots on hooks
			for k in 3:
				var hx := left + 48 * u + k * 12 * u
				if hx < right - 6 * u:
					ci.draw_line(Vector2(hx, r.position.y + 10 * u), Vector2(hx, r.position.y + 16 * u), Color("8D8A9E"), 1.0)
					Draw.ellipse(ci, Vector2(hx, r.position.y + 20 * u), Vector2(5 * u, 4 * u), Color("B87333"), 10)
		"nursery":
			# a little bed with a pillow
			Draw.rounded_rect(ci, Rect2(left + 8 * u, floor_y - 16 * u, 40 * u, 14 * u), Color("F2B5C4"), 3 * u)
			Draw.rounded_rect(ci, Rect2(left + 10 * u, floor_y - 20 * u, 14 * u, 8 * u), Pal.WHITE, 3 * u)
			ci.draw_rect(Rect2(left + 6 * u, floor_y - 26 * u, 3 * u, 26 * u), Color("C9A27E"))
			ci.draw_rect(Rect2(left + 47 * u, floor_y - 20 * u, 3 * u, 20 * u), Color("C9A27E"))
			Glyph.draw(ci, Vector2(right - 18 * u, floor_y - 8 * u), 8 * u, "toys")
			# a mobile of stars
			for k in 3:
				var sx := right - 38 * u + k * 10 * u
				ci.draw_line(Vector2(sx, r.position.y + 4), Vector2(sx, r.position.y + 14 * u), Draw.alpha(Pal.LINEN, 0.6), 1.0)
				Draw.star(ci, Vector2(sx, r.position.y + 16 * u + (0.0 if calm else sin(t * 1.3 + k) * 1.5)), 3.5 * u, Color("F2C94C"), 1.5 * u)
		"bathhouse":
			Draw.rounded_rect(ci, Rect2(left + 10 * u, floor_y - 18 * u, right - left - 20 * u, 18 * u), Pal.WHITE, 8 * u)
			var wave := PackedVector2Array()
			for i in 13:
				var xx := left + 14 * u + (right - left - 28 * u) * float(i) / 12.0
				wave.append(Vector2(xx, floor_y - 14 * u + (0.0 if calm else sin(t * 2.0 + i) * 1.2)))
			ci.draw_polyline(wave, Color("6FB3C9") if restored else Color("8FA3A8"), 4.0)
			ci.draw_circle(Vector2(left + 20 * u, floor_y - 24 * u), 3 * u, Pal.LINEN)
			ci.draw_circle(Vector2(left + 26 * u, floor_y - 30 * u), 2 * u, Pal.LINEN)
			# a porthole window
			ci.draw_circle(Vector2(right - 20 * u, r.position.y + 18 * u), 9 * u, Color("D6A84E"))
			ci.draw_circle(Vector2(right - 20 * u, r.position.y + 18 * u), 7 * u, Color("1E2347"))
		"observatory":
			# the dome's open slit full of stars
			var slit := Rect2(left + r.size.x * 0.35, r.position.y + 2, r.size.x * 0.3, floor_y - r.position.y - 30 * u)
			ci.draw_rect(slit, Color("10132E"))
			for k in 6:
				var sp := slit.position + Vector2(fmod(k * 37.0, slit.size.x), fmod(k * 23.0 + 5.0, slit.size.y))
				Draw.star(ci, sp, 2.5 + (0.0 if calm else 0.8 * sin(t * 3.0 + k)), Color("F3EBC8"), 1.0)
			# the telescope
			Draw.capsule(ci, Vector2(left + r.size.x * 0.45, floor_y - 14 * u), Vector2(left + r.size.x * 0.65, floor_y - 40 * u), 7 * u, Color("D6A84E"))
			ci.draw_line(Vector2(left + r.size.x * 0.45, floor_y - 14 * u), Vector2(left + r.size.x * 0.38, floor_y), Color("4A3A2E"), 2.0)
			ci.draw_line(Vector2(left + r.size.x * 0.45, floor_y - 14 * u), Vector2(left + r.size.x * 0.52, floor_y), Color("4A3A2E"), 2.0)
		"ballroom":
			# chequered floor and a chandelier
			var cell := 8.0 * u
			var cx := left
			var i := 0
			while cx < right:
				if i % 2 == 0:
					ci.draw_rect(Rect2(cx, floor_y, minf(cell, right - cx), r.end.y - floor_y), Color("E2D4C5"))
				cx += cell
				i += 1
			var ch := Vector2(r.get_center().x, r.position.y + 14 * u)
			ci.draw_line(Vector2(ch.x, r.position.y), ch, Color("D6A84E"), 1.5)
			Draw.arc(ci, ch, 12 * u, 0.2, PI - 0.2, Color("D6A84E"), 2.0)
			for k in 5:
				var a := 0.2 + (PI - 0.4) * k / 4.0
				var cp := ch + Vector2(cos(a), sin(a)) * 12 * u
				ci.draw_circle(cp, 2.2 * u, Pal.GOLD_PALE if restored else Color("9A928A"))
			# tall windows
			for k in 2:
				var wx := left + 8 * u + k * (r.size.x - 30 * u)
				Draw.rounded_rect(ci, Rect2(wx, r.position.y + 10 * u, 14 * u, floor_y - r.position.y - 16 * u), Color("1E2347"), 7 * u)
		"attic":
			# the slanted roof beams and old trunks
			ci.draw_line(Vector2(left, r.position.y + r.size.y * 0.5), Vector2(left + r.size.x * 0.35, r.position.y), Color("4A3A2E"), 5.0)
			ci.draw_line(Vector2(right, r.position.y + r.size.y * 0.5), Vector2(right - r.size.x * 0.35, r.position.y), Color("4A3A2E"), 5.0)
			Draw.rounded_rect(ci, Rect2(left + 8 * u, floor_y - 14 * u, 26 * u, 14 * u), Color("6B4A2E"), 2 * u)
			ci.draw_rect(Rect2(left + 8 * u, floor_y - 9 * u, 26 * u, 2 * u), Color("D6A84E"))
			Draw.rounded_rect(ci, Rect2(left + 14 * u, floor_y - 24 * u, 18 * u, 10 * u), Color("7D5A3A"), 2 * u)
			# the round window with its key hook
			var wc := Vector2(right - 22 * u, r.position.y + r.size.y * 0.4)
			ci.draw_circle(wc, 9 * u, Color("4A3A2E"))
			ci.draw_circle(wc, 7 * u, Color("1E2347"))
			Draw.arc(ci, wc + Vector2(-14 * u, 4 * u), 2.5 * u, 0.0, PI, Color("D6A84E"), 1.5)
			if restored:
				Glyph.draw(ci, wc + Vector2(-14 * u, 12 * u), 6 * u, "key_brass")
