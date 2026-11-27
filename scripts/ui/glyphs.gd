class_name Glyph
extends RefCounted
## Small drawn pictures: an icon for every room feature (always shown with
## its word, never colour alone), and every photo and object in the memory
## puzzles. Each is drawn inside a circle of radius r around c.

const INK := Color("231F3B")
const BROWN := Color("8A5E4A")
const BROWN_L := Color("B98A6A")
const RED := Color("C9504F")
const GREEN := Color("5FA36B")
const GREEN_L := Color("9ED6A1")
const BLUE := Color("5C8FC9")
const BLUE_L := Color("A7D3F2")
const YELLOW := Color("F2C94C")
const CREAM := Color("FBF3E4")
const GREY := Color("8D8A9E")
const BRASS := Color("D6A84E")
const SILVER := Color("C3C8D4")
const WHITE := Color("FFFFFF")
const IRON := Color("6D6A73")


static func draw(ci: CanvasItem, c: Vector2, r: float, glyph: String, ink: Color = INK) -> void:
	var w := maxf(1.5, r * 0.13)
	match glyph:
		# ---- room features -------------------------------------------------------------------------------
		"quiet":
			Draw.arc(ci, c + Vector2(r * 0.05, 0), r * 0.62, PI * 0.35, PI * 1.65, ink, w)
			if UI.font_bold != null:
				Draw.text(ci, UI.font_bold, c + Vector2(r * 0.45, -r * 0.35), "z", int(r * 0.7), ink)
		"loud":
			Draw.triangle(ci, c + Vector2(-r * 0.75, -r * 0.25), c + Vector2(-r * 0.75, r * 0.25), c + Vector2(-r * 0.2, 0), ink)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.85, -r * 0.22), Vector2(r * 0.3, r * 0.44)), ink)
			Draw.arc(ci, c + Vector2(-r * 0.2, 0), r * 0.45, -0.8, 0.8, ink, w)
			Draw.arc(ci, c + Vector2(-r * 0.2, 0), r * 0.8, -0.8, 0.8, ink, w)
		"books", "book":
			var col := ink if glyph == "books" else Color("5A6FA8")
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.75, -r * 0.55), Vector2(r * 0.7, r * 1.1)), col, r * 0.1)
			Draw.rounded_rect(ci, Rect2(c + Vector2(r * 0.05, -r * 0.55), Vector2(r * 0.7, r * 1.1)), col, r * 0.1)
			ci.draw_line(c + Vector2(0, -r * 0.55), c + Vector2(0, r * 0.55), CREAM, w * 0.8)
			for k in 3:
				var y := -r * 0.3 + r * 0.25 * k
				ci.draw_line(c + Vector2(-r * 0.6, y), c + Vector2(-r * 0.2, y), CREAM, w * 0.5)
				ci.draw_line(c + Vector2(r * 0.2, y), c + Vector2(r * 0.6, y), CREAM, w * 0.5)
		"music", "note":
			ci.draw_circle(c + Vector2(-r * 0.3, r * 0.45), r * 0.25, ink)
			ci.draw_line(c + Vector2(-r * 0.08, r * 0.45), c + Vector2(-r * 0.08, -r * 0.65), ink, w)
			Draw.capsule(ci, c + Vector2(-r * 0.08, -r * 0.62), c + Vector2(r * 0.5, -r * 0.35), w * 1.3, ink)
		"warm":
			var pts := PackedVector2Array([c + Vector2(0, -r * 0.85), c + Vector2(r * 0.55, r * 0.1), c + Vector2(r * 0.4, r * 0.65), c + Vector2(0, r * 0.8), c + Vector2(-r * 0.4, r * 0.65), c + Vector2(-r * 0.55, r * 0.1)])
			ci.draw_colored_polygon(pts, ink)
			Draw.ellipse(ci, c + Vector2(0, r * 0.4), Vector2(r * 0.22, r * 0.32), CREAM, 12)
		"plants":
			ci.draw_line(c + Vector2(0, r * 0.85), c + Vector2(0, -r * 0.2), ink, w)
			Draw.ellipse(ci, c + Vector2(-r * 0.35, -r * 0.2), Vector2(r * 0.38, r * 0.2), ink, 14)
			Draw.ellipse(ci, c + Vector2(r * 0.35, -r * 0.45), Vector2(r * 0.38, r * 0.2), ink, 14)
			Draw.ellipse(ci, c + Vector2(0, -r * 0.7), Vector2(r * 0.18, r * 0.25), ink, 12)
		"moonlight", "moon":
			var mc := ink if glyph == "moonlight" else Color("D9D3B8")
			ci.draw_circle(c, r * 0.72, mc)
			if glyph == "moonlight":
				ci.draw_circle(c + Vector2(r * 0.32, -r * 0.2), r * 0.6, CREAM)
			else:
				ci.draw_circle(c + Vector2(-r * 0.25, -r * 0.15), r * 0.15, Draw.darken(mc, 0.15))
				ci.draw_circle(c + Vector2(r * 0.25, r * 0.25), r * 0.1, Draw.darken(mc, 0.15))
				ci.draw_circle(c + Vector2(r * 0.15, -r * 0.35), r * 0.08, Draw.darken(mc, 0.15))
		"food":
			Draw.ellipse(ci, c + Vector2(0, r * 0.25), Vector2(r * 0.8, r * 0.18), ink, 18)
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.6, -r * 0.2), Vector2(r * 1.2, r * 0.45)), ink, r * 0.12)
			for k in 3:
				Draw.arc(ci, c + Vector2(-r * 0.35 + r * 0.35 * k, -r * 0.55), r * 0.12, PI * 0.5, PI * 1.5, ink, w * 0.7)
		"toys":
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.75, r * 0.0), Vector2(r * 0.65, r * 0.65)), ink, r * 0.1)
			Draw.rounded_rect(ci, Rect2(c + Vector2(r * 0.1, r * 0.0), Vector2(r * 0.65, r * 0.65)), ink, r * 0.1)
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.32, -r * 0.7), Vector2(r * 0.65, r * 0.65)), ink, r * 0.1)
		"soft":
			ci.draw_circle(c + Vector2(-r * 0.35, r * 0.1), r * 0.38, ink)
			ci.draw_circle(c + Vector2(r * 0.15, -r * 0.15), r * 0.48, ink)
			ci.draw_circle(c + Vector2(r * 0.5, r * 0.2), r * 0.32, ink)
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.7, r * 0.1), Vector2(r * 1.5, r * 0.4)), ink, r * 0.2)
		"water":
			for k in 3:
				var y := -r * 0.45 + r * 0.42 * k
				var pts := PackedVector2Array()
				for i in 13:
					var x := -r * 0.8 + r * 1.6 * float(i) / 12.0
					pts.append(c + Vector2(x, y + sin(float(i) / 12.0 * TAU * 1.5) * r * 0.12))
				ci.draw_polyline(pts, ink, w)
		"stars":
			Draw.star(ci, c + Vector2(-r * 0.2, r * 0.1), r * 0.62, ink, r * 0.27)
			Draw.star(ci, c + Vector2(r * 0.55, -r * 0.5), r * 0.28, ink, r * 0.12)
		"high":
			Draw.triangle(ci, c + Vector2(0, -r * 0.85), c + Vector2(-r * 0.55, -r * 0.15), c + Vector2(r * 0.55, -r * 0.15), ink)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.15, -r * 0.2), Vector2(r * 0.3, r * 0.6)), ink)
			ci.draw_line(c + Vector2(-r * 0.75, r * 0.7), c + Vector2(r * 0.75, r * 0.7), ink, w)
		"dance":
			Draw.ellipse(ci, c + Vector2(-r * 0.1, r * 0.35), Vector2(r * 0.6, r * 0.28), ink, 16)
			Draw.capsule(ci, c + Vector2(r * 0.35, r * 0.3), c + Vector2(r * 0.45, -r * 0.55), w * 1.6, ink)
			Draw.arc(ci, c + Vector2(-r * 0.25, -r * 0.2), r * 0.45, PI * 1.05, PI * 1.75, ink, w * 0.8)
		"old":
			Draw.triangle(ci, c + Vector2(-r * 0.5, -r * 0.75), c + Vector2(r * 0.5, -r * 0.75), c + Vector2(0, 0), ink)
			Draw.triangle(ci, c + Vector2(-r * 0.5, r * 0.75), c + Vector2(r * 0.5, r * 0.75), c + Vector2(0, 0), ink)
			ci.draw_line(c + Vector2(-r * 0.6, -r * 0.8), c + Vector2(r * 0.6, -r * 0.8), ink, w)
			ci.draw_line(c + Vector2(-r * 0.6, r * 0.8), c + Vector2(r * 0.6, r * 0.8), ink, w)
		# ---- puzzle photos and objects -------------------------------------------------------------------
		"daisy":
			ci.draw_line(c + Vector2(0, r * 0.1), c + Vector2(r * 0.1, r * 0.85), GREEN, w)
			for k in 8:
				var a := TAU * k / 8.0
				Draw.ellipse(ci, c + Vector2(0, -r * 0.2) + Vector2(cos(a), sin(a)) * r * 0.38, Vector2(r * 0.2, r * 0.2), WHITE if ink == INK else CREAM, 10)
			ci.draw_circle(c + Vector2(0, -r * 0.2), r * 0.2, YELLOW)
		"glasses":
			Draw.ring(ci, c + Vector2(-r * 0.4, 0), r * 0.32, INK, w)
			Draw.ring(ci, c + Vector2(r * 0.4, 0), r * 0.32, INK, w)
			ci.draw_line(c + Vector2(-r * 0.08, -r * 0.05), c + Vector2(r * 0.08, -r * 0.05), INK, w)
		"card":
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.75, -r * 0.5), Vector2(r * 1.5, r * 1.0)), CREAM, r * 0.1)
			Draw.rounded_outline(ci, Rect2(c + Vector2(-r * 0.75, -r * 0.5), Vector2(r * 1.5, r * 1.0)), BROWN, r * 0.1, w * 0.6)
			for k in 3:
				ci.draw_line(c + Vector2(-r * 0.55, -r * 0.2 + r * 0.22 * k), c + Vector2(r * 0.5, -r * 0.2 + r * 0.22 * k), GREY, w * 0.5)
		"teacup":
			Draw.ellipse(ci, c + Vector2(0, r * 0.55), Vector2(r * 0.75, r * 0.15), CREAM, 16)
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.5, -r * 0.2), Vector2(r * 0.9, r * 0.7)), Color("E9A0A6"), r * 0.25)
			Draw.ring(ci, c + Vector2(r * 0.48, r * 0.12), r * 0.2, Color("E9A0A6"), w)
			Draw.arc(ci, c + Vector2(-r * 0.05, -r * 0.5), r * 0.15, PI * 0.5, PI * 1.5, GREY, w * 0.6)
		"accordion":
			for k in 5:
				var x := -r * 0.6 + r * 0.3 * k
				ci.draw_rect(Rect2(c + Vector2(x, -r * 0.4 - (0.1 * r if k % 2 == 0 else 0.0)), Vector2(r * 0.22, r * 0.8 + (0.2 * r if k % 2 == 0 else 0.0))), RED if k % 2 == 0 else CREAM)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.85, -r * 0.55), Vector2(r * 0.25, r * 1.1)), BROWN)
			ci.draw_rect(Rect2(c + Vector2(r * 0.65, -r * 0.55), Vector2(r * 0.25, r * 1.1)), BROWN)
		"handshake":
			Draw.capsule(ci, c + Vector2(-r * 0.8, r * 0.1), c + Vector2(r * 0.1, -r * 0.1), r * 0.35, Color("E7C9A9"))
			Draw.capsule(ci, c + Vector2(r * 0.8, r * 0.1), c + Vector2(-r * 0.1, r * 0.05), r * 0.35, Color("C9A27E"))
			ci.draw_rect(Rect2(c + Vector2(-r * 0.95, -r * 0.05), Vector2(r * 0.25, r * 0.4)), BLUE)
			ci.draw_rect(Rect2(c + Vector2(r * 0.7, -r * 0.05), Vector2(r * 0.25, r * 0.4)), INK)
		"piano":
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.8, -r * 0.55), Vector2(r * 1.6, r * 1.0)), INK, r * 0.1)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.7, r * 0.05), Vector2(r * 1.4, r * 0.35)), WHITE)
			for k in 6:
				ci.draw_line(c + Vector2(-r * 0.7 + r * 0.2 * (k + 1), r * 0.05), c + Vector2(-r * 0.7 + r * 0.2 * (k + 1), r * 0.4), GREY, 1.0)
				if k % 3 != 2:
					ci.draw_rect(Rect2(c + Vector2(-r * 0.62 + r * 0.2 * k, r * 0.05), Vector2(r * 0.1, r * 0.2)), INK)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.7, r * 0.45), Vector2(r * 0.1, r * 0.35)), INK)
			ci.draw_rect(Rect2(c + Vector2(r * 0.6, r * 0.45), Vector2(r * 0.1, r * 0.35)), INK)
		"bouquet":
			for k in 3:
				var p := c + Vector2(-r * 0.35 + r * 0.35 * k, -r * 0.35 - (r * 0.15 if k == 1 else 0.0))
				ci.draw_line(p, c + Vector2(0, r * 0.75), GREEN, w)
				ci.draw_circle(p, r * 0.25, [RED, YELLOW, Color("E9A0A6")][k])
			Draw.triangle(ci, c + Vector2(-r * 0.3, r * 0.15), c + Vector2(r * 0.3, r * 0.15), c + Vector2(0, r * 0.8), CREAM)
		"acorn":
			Draw.ellipse(ci, c + Vector2(0, r * 0.2), Vector2(r * 0.45, r * 0.55), BROWN_L, 18)
			Draw.ellipse(ci, c + Vector2(0, -r * 0.25), Vector2(r * 0.55, r * 0.28), BROWN, 18)
			ci.draw_line(c + Vector2(0, -r * 0.5), c + Vector2(r * 0.1, -r * 0.8), BROWN, w)
		"rose":
			ci.draw_line(c + Vector2(0, -r * 0.1), c + Vector2(0, r * 0.85), GREEN, w)
			Draw.ellipse(ci, c + Vector2(r * 0.25, r * 0.35), Vector2(r * 0.22, r * 0.1), GREEN, 10)
			ci.draw_circle(c + Vector2(0, -r * 0.35), r * 0.4, RED)
			Draw.arc(ci, c + Vector2(0, -r * 0.35), r * 0.2, 0.0, PI * 1.5, Draw.darken(RED, 0.25), w * 0.7)
		"watering_can":
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.55, -r * 0.3), Vector2(r * 0.8, r * 0.8)), Color("7FA9B8"), r * 0.12)
			Draw.capsule(ci, c + Vector2(r * 0.2, r * 0.2), c + Vector2(r * 0.8, -r * 0.4), w * 1.2, Color("7FA9B8"))
			Draw.arc(ci, c + Vector2(-r * 0.15, -r * 0.3), r * 0.35, PI, TAU, Color("5E8798"), w)
		"seed_packet":
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.5, -r * 0.7), Vector2(r * 1.0, r * 1.4)), CREAM, r * 0.08)
			for k in 10:
				var a := TAU * k / 10.0
				Draw.ellipse(ci, c + Vector2(0, -r * 0.1) + Vector2(cos(a), sin(a)) * r * 0.3, Vector2(r * 0.12, r * 0.12), YELLOW, 8)
			ci.draw_circle(c + Vector2(0, -r * 0.1), r * 0.16, BROWN)
		"sapling":
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.4, r * 0.2), Vector2(r * 0.8, r * 0.6)), Color("B8643E"), r * 0.1)
			ci.draw_line(c + Vector2(0, r * 0.2), c + Vector2(0, -r * 0.5), BROWN, w)
			Draw.ellipse(ci, c + Vector2(-r * 0.25, -r * 0.45), Vector2(r * 0.25, r * 0.14), GREEN, 12)
			Draw.ellipse(ci, c + Vector2(r * 0.25, -r * 0.6), Vector2(r * 0.25, r * 0.14), GREEN, 12)
		"bowl":
			Draw.arc(ci, c + Vector2(0, -r * 0.1), r * 0.75, 0.0, PI, Color("8FB8C9"), r * 0.35)
			Draw.ellipse(ci, c + Vector2(0, -r * 0.1), Vector2(r * 0.6, r * 0.15), Color("F6E3A1"), 16)
			Draw.capsule(ci, c + Vector2(r * 0.2, -r * 0.1), c + Vector2(r * 0.65, -r * 0.8), w, BROWN_L)
		"egg":
			Draw.ellipse(ci, c + Vector2(-r * 0.3, r * 0.1), Vector2(r * 0.35, r * 0.48), CREAM, 18)
			Draw.ellipse(ci, c + Vector2(r * 0.35, r * 0.2), Vector2(r * 0.32, r * 0.42), Color("E8D2B0"), 18)
		"flour":
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.5, -r * 0.55), Vector2(r * 1.0, r * 1.3)), CREAM, r * 0.15)
			Draw.rounded_outline(ci, Rect2(c + Vector2(-r * 0.5, -r * 0.55), Vector2(r * 1.0, r * 1.3)), BROWN_L, r * 0.15, w * 0.6)
			Draw.ellipse(ci, c + Vector2(0, -r * 0.55), Vector2(r * 0.5, r * 0.12), WHITE, 14)
			ci.draw_line(c + Vector2(-r * 0.3, r * 0.15), c + Vector2(r * 0.3, r * 0.15), BROWN_L, w * 0.6)
		"oven":
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.75, -r * 0.7), Vector2(r * 1.5, r * 1.45)), Color("4A4458"), r * 0.1)
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.55, -r * 0.25), Vector2(r * 1.1, r * 0.8)), Color("F2A65A"), r * 0.08)
			for k in 3:
				ci.draw_circle(c + Vector2(-r * 0.4 + r * 0.4 * k, -r * 0.48), r * 0.09, CREAM)
		"teddy_red", "teddy_bow":
			var fur := BROWN_L
			ci.draw_circle(c + Vector2(-r * 0.42, -r * 0.55), r * 0.2, fur)
			ci.draw_circle(c + Vector2(r * 0.42, -r * 0.55), r * 0.2, fur)
			ci.draw_circle(c + Vector2(0, -r * 0.3), r * 0.42, fur)
			Draw.ellipse(ci, c + Vector2(0, r * 0.45), Vector2(r * 0.45, r * 0.42), fur, 16)
			ci.draw_circle(c + Vector2(-r * 0.15, -r * 0.35), r * 0.06, INK)
			ci.draw_circle(c + Vector2(r * 0.15, -r * 0.35), r * 0.06, INK)
			ci.draw_circle(c + Vector2(0, -r * 0.18), r * 0.08, INK)
			if glyph == "teddy_red":
				# the red-stitched ear
				for k in 3:
					ci.draw_line(c + Vector2(r * 0.3 + r * 0.08 * k, -r * 0.72), c + Vector2(r * 0.34 + r * 0.08 * k, -r * 0.5), RED, w * 0.7)
			else:
				Draw.triangle(ci, c + Vector2(0, r * 0.02), c + Vector2(-r * 0.35, -r * 0.12), c + Vector2(-r * 0.35, r * 0.18), BLUE)
				Draw.triangle(ci, c + Vector2(0, r * 0.02), c + Vector2(r * 0.35, -r * 0.12), c + Vector2(r * 0.35, r * 0.18), BLUE)
		"rabbit":
			Draw.ellipse(ci, c + Vector2(-r * 0.18, -r * 0.6), Vector2(r * 0.12, r * 0.35), CREAM, 12)
			Draw.ellipse(ci, c + Vector2(r * 0.18, -r * 0.6), Vector2(r * 0.12, r * 0.35), CREAM, 12)
			ci.draw_circle(c + Vector2(0, -r * 0.15), r * 0.35, CREAM)
			Draw.ellipse(ci, c + Vector2(0, r * 0.5), Vector2(r * 0.42, r * 0.38), CREAM, 16)
			ci.draw_circle(c + Vector2(-r * 0.12, -r * 0.2), r * 0.05, INK)
			ci.draw_circle(c + Vector2(r * 0.12, -r * 0.2), r * 0.05, INK)
			ci.draw_circle(c + Vector2(0, -r * 0.06), r * 0.06, Color("E9A0A6"))
		"ball":
			ci.draw_circle(c, r * 0.7, RED)
			Draw.arc(ci, c, r * 0.7, -PI * 0.25, PI * 0.25, YELLOW, r * 0.25)
			Draw.arc(ci, c, r * 0.7, PI * 0.75, PI * 1.25, YELLOW, r * 0.25)
			ci.draw_circle(c + Vector2(-r * 0.25, -r * 0.3), r * 0.12, Draw.alpha(WHITE, 0.6))
		"button":
			ci.draw_circle(c, r * 0.7, Color("6B4E5E"))
			Draw.ring(ci, c, r * 0.55, Draw.lighten(Color("6B4E5E"), 0.2), w * 0.6)
			for k in 4:
				ci.draw_circle(c + Vector2(cos(TAU * k / 4.0 + 0.78), sin(TAU * k / 4.0 + 0.78)) * r * 0.2, r * 0.08, CREAM)
		"ship":
			var hull := PackedVector2Array([c + Vector2(-r * 0.85, r * 0.25), c + Vector2(r * 0.85, r * 0.25), c + Vector2(r * 0.55, r * 0.65), c + Vector2(-r * 0.55, r * 0.65)])
			ci.draw_colored_polygon(hull, BROWN)
			ci.draw_line(c + Vector2(0, r * 0.25), c + Vector2(0, -r * 0.85), BROWN, w)
			Draw.triangle(ci, c + Vector2(r * 0.05, -r * 0.8), c + Vector2(r * 0.05, r * 0.15), c + Vector2(r * 0.65, r * 0.15), CREAM)
			Draw.triangle(ci, c + Vector2(-r * 0.05, -r * 0.6), c + Vector2(-r * 0.05, r * 0.15), c + Vector2(-r * 0.5, r * 0.15), CREAM)
		"storm":
			ci.draw_circle(c + Vector2(-r * 0.3, -r * 0.3), r * 0.35, GREY)
			ci.draw_circle(c + Vector2(r * 0.2, -r * 0.4), r * 0.42, GREY)
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.75, -r * 0.35), Vector2(r * 1.5, r * 0.4)), GREY, r * 0.2)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, 0), c + Vector2(r * 0.3, 0), c + Vector2(r * 0.05, r * 0.35), c + Vector2(r * 0.3, r * 0.35), c + Vector2(-r * 0.15, r * 0.9), c + Vector2(0, r * 0.45), c + Vector2(-r * 0.2, r * 0.45)]), YELLOW)
		"lighthouse":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3, r * 0.8), c + Vector2(r * 0.3, r * 0.8), c + Vector2(r * 0.18, -r * 0.35), c + Vector2(-r * 0.18, -r * 0.35)]), CREAM)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.26, r * 0.15), Vector2(r * 0.52, r * 0.18)), RED)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.22, -r * 0.2), Vector2(r * 0.44, r * 0.16)), RED)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.2, -r * 0.6), Vector2(r * 0.4, r * 0.25)), YELLOW)
			Draw.triangle(ci, c + Vector2(-r * 0.28, -r * 0.6), c + Vector2(r * 0.28, -r * 0.6), c + Vector2(0, -r * 0.85), RED)
			Draw.triangle(ci, c + Vector2(r * 0.2, -r * 0.5), c + Vector2(r * 0.9, -r * 0.75), c + Vector2(r * 0.9, -r * 0.25), Draw.alpha(YELLOW, 0.6))
		"anchor":
			ci.draw_line(c + Vector2(0, -r * 0.55), c + Vector2(0, r * 0.7), IRON, w * 1.3)
			Draw.ring(ci, c + Vector2(0, -r * 0.68), r * 0.15, IRON, w)
			ci.draw_line(c + Vector2(-r * 0.35, -r * 0.3), c + Vector2(r * 0.35, -r * 0.3), IRON, w * 1.2)
			Draw.arc(ci, c + Vector2(0, r * 0.15), r * 0.6, PI * 0.15, PI * 0.85, IRON, w * 1.3)
		"chart_swan", "chart_bear":
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.8, -r * 0.65), Vector2(r * 1.6, r * 1.3)), Color("2F2C55"), r * 0.08)
			var pts: Array = [Vector2(0, -0.45), Vector2(0, 0.0), Vector2(0, 0.45), Vector2(-0.5, -0.1), Vector2(0.5, -0.1)] if glyph == "chart_swan" else [Vector2(-0.6, -0.3), Vector2(-0.3, -0.25), Vector2(0.0, -0.15), Vector2(0.15, 0.2), Vector2(0.55, 0.25), Vector2(0.6, -0.1)]
			var links: Array = [[0, 1], [1, 2], [3, 1], [1, 4]] if glyph == "chart_swan" else [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 2]]
			for l in links:
				ci.draw_line(c + (pts[l[0]] as Vector2) * r, c + (pts[l[1]] as Vector2) * r, Draw.alpha(CREAM, 0.6), 1.2)
			for p in pts:
				Draw.star(ci, c + (p as Vector2) * r, r * 0.12, YELLOW, r * 0.05)
		"sundial":
			Draw.ellipse(ci, c + Vector2(0, r * 0.3), Vector2(r * 0.8, r * 0.35), Color("BDB6A8"), 20)
			Draw.triangle(ci, c + Vector2(-r * 0.05, r * 0.3), c + Vector2(r * 0.4, r * 0.3), c + Vector2(-r * 0.05, -r * 0.45), Color("8A8273"))
			for k in 5:
				var a := PI + PI * k / 4.0
				ci.draw_line(c + Vector2(0, r * 0.3) + Vector2(cos(a), sin(a) * 0.4) * r * 0.55, c + Vector2(0, r * 0.3) + Vector2(cos(a), sin(a) * 0.4) * r * 0.7, INK, 1.0)
		"comet":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.35, -r * 0.35), c + Vector2(-r * 0.85, r * 0.55), c + Vector2(r * 0.2, -r * 0.05)]), Draw.alpha(BLUE_L, 0.8))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.35, -r * 0.35), c + Vector2(-r * 0.5, r * 0.8), c + Vector2(r * 0.45, -r * 0.1)]), Draw.alpha(CREAM, 0.7))
			ci.draw_circle(c + Vector2(r * 0.4, -r * 0.35), r * 0.25, YELLOW)
		"swirl":
			var pts := PackedVector2Array()
			for i in 40:
				var t := float(i) / 39.0
				var a := t * TAU * 1.6
				pts.append(c + Vector2(cos(a), sin(a)) * r * (0.12 + 0.65 * t))
			ci.draw_polyline(pts, Color("9C7BC8"), w)
		"dots":
			Draw.rounded_rect(ci, Rect2(c + Vector2(-r * 0.7, -r * 0.7), Vector2(r * 1.4, r * 1.4)), CREAM, r * 0.2)
			for i in 3:
				for j in 3:
					ci.draw_circle(c + Vector2(-r * 0.42 + r * 0.42 * i, -r * 0.42 + r * 0.42 * j), r * 0.13, RED)
		"heart":
			Draw.heart(ci, c, r * 1.3, Color("E07A8B"))
		"key_brass", "key_small", "key_iron", "key_plain":
			var kc: Color = {"key_brass": BRASS, "key_small": SILVER, "key_iron": IRON, "key_plain": Color("A89F8C")}[glyph]
			var sc := 0.65 if glyph == "key_small" else 1.0
			var bow := c + Vector2(-r * 0.45, 0) * sc
			Draw.ring(ci, bow, r * 0.3 * sc, kc, w * 1.2)
			ci.draw_line(bow + Vector2(r * 0.3 * sc, 0), c + Vector2(r * 0.8, 0) * sc, kc, w * 1.3)
			ci.draw_line(c + Vector2(r * 0.6, 0) * sc, c + Vector2(r * 0.6, r * 0.25) * sc, kc, w * 1.2)
			ci.draw_line(c + Vector2(r * 0.8, 0) * sc, c + Vector2(r * 0.8, r * 0.3) * sc, kc, w * 1.2)
			if glyph == "key_brass" and UI.font_bold != null:
				Draw.text(ci, UI.font_bold, bow, "GH", maxi(6, int(r * 0.28)), Color("6B4A16"))
			if glyph == "key_iron":
				ci.draw_circle(c + Vector2(r * 0.1, -r * 0.05), r * 0.07, Color("A0522D"))
				ci.draw_circle(c + Vector2(r * 0.35, r * 0.04), r * 0.05, Color("A0522D"))
		"unknown":
			Draw.ring(ci, c, r * 0.7, ink, w)
			if UI.font_bold != null:
				Draw.text(ci, UI.font_bold, c, "?", int(r * 0.9), ink)
		_:
			ci.draw_circle(c, r * 0.5, ink)
