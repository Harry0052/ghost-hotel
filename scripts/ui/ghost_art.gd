class_name GhostArt
extends RefCounted
## The guests: plush little sheet-ghosts, each tinted in their own colour AND
## wearing their own hat or accessory, so no two look alike even without
## colour. `glow` (0..1) is the moving-on light.


static func body_color(g: Dictionary) -> Color:
	return Pal.GHOST.lerp(Color(str(g.get("color", "FFFFFF"))), 0.38)


static func draw(ci: CanvasItem, c: Vector2, r: float, g: Dictionary, t: float = 0.0, calm: bool = false, glow: float = 0.0, alpha: float = 1.0, mood: String = "calm") -> void:
	var bob := 0.0 if calm else sin(t * 2.2 + c.x * 0.03) * r * 0.06
	var p := c + Vector2(0, bob)
	var col := body_color(g)
	col.a = alpha
	if glow > 0.0:
		Draw.glow(ci, p, r * (1.6 + glow), Draw.alpha(Pal.GOLD, 0.45 * glow * alpha), 18)
	# shadow on the floor
	Draw.ellipse(ci, c + Vector2(0, r * 1.15), Vector2(r * 0.7, r * 0.16), Color(0, 0, 0, 0.18 * alpha), 16)
	# the sheet: a dome over a skirt with a wavy hem
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI + PI * float(i) / 16.0
		pts.append(p + Vector2(cos(a) * r * 0.8, sin(a) * r * 0.85 - r * 0.05))
	var hem := 4
	for i in range(hem * 4 + 1):
		var x := r * 0.8 - r * 1.6 * float(i) / float(hem * 4)
		var wave := 0.0 if calm else sin(t * 4.0 + float(i) * 0.9) * r * 0.04
		var y := r * 0.85 + (r * 0.14 if i % 4 == 2 else (0.0 if i % 4 == 0 else r * 0.08)) + wave
		pts.append(p + Vector2(x, y))
	ci.draw_colored_polygon(pts, col)
	var outline := pts.duplicate()
	outline.append(pts[0])
	ci.draw_polyline(outline, Draw.alpha(Draw.darken(Color(str(g.get("color", "FFFFFF"))), 0.35), 0.55 * alpha), maxf(1.5, r * 0.06), true)
	# little arms
	Draw.ellipse(ci, p + Vector2(-r * 0.78, r * 0.28), Vector2(r * 0.16, r * 0.11), col, 10)
	Draw.ellipse(ci, p + Vector2(r * 0.78, r * 0.28), Vector2(r * 0.16, r * 0.11), col, 10)
	# face
	var face := Draw.alpha(Pal.INK, alpha)
	if mood == "sad":
		Draw.arc(ci, p + Vector2(-r * 0.27, -r * 0.08), r * 0.1, PI * 1.1, PI * 1.9, face, maxf(1.5, r * 0.07))
		Draw.arc(ci, p + Vector2(r * 0.27, -r * 0.08), r * 0.1, PI * 1.1, PI * 1.9, face, maxf(1.5, r * 0.07))
		Draw.arc(ci, p + Vector2(0, r * 0.3), r * 0.12, PI * 1.15, PI * 1.85, face, maxf(1.5, r * 0.06))
	else:
		var blink := not calm and fmod(t + c.x * 0.01, 4.0) < 0.12
		if blink:
			ci.draw_line(p + Vector2(-r * 0.35, -r * 0.08), p + Vector2(-r * 0.19, -r * 0.08), face, maxf(1.5, r * 0.06))
			ci.draw_line(p + Vector2(r * 0.19, -r * 0.08), p + Vector2(r * 0.35, -r * 0.08), face, maxf(1.5, r * 0.06))
		else:
			Draw.ellipse(ci, p + Vector2(-r * 0.27, -r * 0.08), Vector2(r * 0.09, r * 0.12), face, 12)
			Draw.ellipse(ci, p + Vector2(r * 0.27, -r * 0.08), Vector2(r * 0.09, r * 0.12), face, 12)
			ci.draw_circle(p + Vector2(-r * 0.24, -r * 0.12), r * 0.03, Draw.alpha(Pal.WHITE, alpha))
			ci.draw_circle(p + Vector2(r * 0.3, -r * 0.12), r * 0.03, Draw.alpha(Pal.WHITE, alpha))
		Draw.arc(ci, p + Vector2(0, r * 0.1), r * 0.14, PI * 0.15, PI * 0.85, face, maxf(1.5, r * 0.06))
		if mood == "happy":
			Draw.ellipse(ci, p + Vector2(0, r * 0.2), Vector2(r * 0.09, r * 0.07), Draw.alpha(Pal.ROSE, alpha), 10)
	ci.draw_circle(p + Vector2(-r * 0.45, r * 0.1), r * 0.09, Draw.alpha(Color("F2A7B4"), 0.7 * alpha))
	ci.draw_circle(p + Vector2(r * 0.45, r * 0.1), r * 0.09, Draw.alpha(Color("F2A7B4"), 0.7 * alpha))
	_hat(ci, p, r, str(g.get("hat", "")), alpha)


static func _hat(ci: CanvasItem, p: Vector2, r: float, hat: String, alpha: float) -> void:
	var top := p + Vector2(0, -r * 0.88)
	var a := func(c: Color) -> Color: return Draw.alpha(c, alpha)
	match hat:
		"glasses":
			Draw.ring(ci, p + Vector2(-r * 0.27, -r * 0.08), r * 0.2, a.call(Pal.INK), maxf(1.5, r * 0.06))
			Draw.ring(ci, p + Vector2(r * 0.27, -r * 0.08), r * 0.2, a.call(Pal.INK), maxf(1.5, r * 0.06))
			ci.draw_line(p + Vector2(-r * 0.07, -r * 0.1), p + Vector2(r * 0.07, -r * 0.1), a.call(Pal.INK), maxf(1.5, r * 0.05))
			# a neat grey bun
			ci.draw_circle(top + Vector2(0, -r * 0.05), r * 0.2, a.call(Color("A9A4B5")))
		"bowler":
			Draw.ellipse(ci, top + Vector2(0, r * 0.12), Vector2(r * 0.6, r * 0.1), a.call(Color("3A2E2A")), 16)
			Draw.arc(ci, top + Vector2(0, r * 0.12), r * 0.36, PI, TAU, a.call(Color("3A2E2A")), r * 0.34)
			ci.draw_line(top + Vector2(-r * 0.4, r * 0.03), top + Vector2(r * 0.4, r * 0.03), a.call(Pal.ROSE), maxf(2.0, r * 0.07))
		"flower":
			for k in 5:
				var ang := TAU * k / 5.0
				ci.draw_circle(top + Vector2(r * 0.35, r * 0.05) + Vector2(cos(ang), sin(ang)) * r * 0.14, r * 0.11, a.call(Color("F2A7B4")))
			ci.draw_circle(top + Vector2(r * 0.35, r * 0.05), r * 0.09, a.call(Color("F2C94C")))
			Draw.ellipse(ci, top + Vector2(r * 0.08, r * 0.12), Vector2(r * 0.14, r * 0.07), a.call(Color("5FA36B")), 10)
		"chef":
			Draw.rounded_rect(ci, Rect2(top + Vector2(-r * 0.32, -r * 0.05), Vector2(r * 0.64, r * 0.22)), a.call(Pal.WHITE), r * 0.05)
			ci.draw_circle(top + Vector2(-r * 0.22, -r * 0.15), r * 0.2, a.call(Pal.WHITE))
			ci.draw_circle(top + Vector2(r * 0.22, -r * 0.15), r * 0.2, a.call(Pal.WHITE))
			ci.draw_circle(top + Vector2(0, -r * 0.3), r * 0.24, a.call(Pal.WHITE))
		"cap":
			Draw.arc(ci, top + Vector2(0, r * 0.2), r * 0.38, PI, TAU, a.call(Color("5C8FC9")), r * 0.3)
			Draw.ellipse(ci, top + Vector2(r * 0.35, r * 0.18), Vector2(r * 0.3, r * 0.08), a.call(Color("5C8FC9")), 12)
			ci.draw_circle(top + Vector2(0, -r * 0.12), r * 0.07, a.call(Color("F2C94C")))
		"captain":
			Draw.rounded_rect(ci, Rect2(top + Vector2(-r * 0.45, -r * 0.12), Vector2(r * 0.9, r * 0.28)), a.call(Pal.WHITE), r * 0.1)
			Draw.ellipse(ci, top + Vector2(0, r * 0.17), Vector2(r * 0.5, r * 0.09), a.call(Color("23305A")), 14)
			ci.draw_circle(top + Vector2(0, 0.0), r * 0.08, a.call(Color("D6A84E")))
			# a fine white beard
			Draw.arc(ci, p + Vector2(0, r * 0.25), r * 0.4, PI * 0.1, PI * 0.9, a.call(Pal.WHITE), r * 0.14)
		"star":
			Draw.star(ci, top + Vector2(r * 0.3, r * 0.05), r * 0.22, a.call(Color("F2C94C")), r * 0.1)
			Draw.ring(ci, p + Vector2(r * 0.27, -r * 0.08), r * 0.18, a.call(Color("D6A84E")), maxf(1.5, r * 0.05))
		"tiara":
			var pts := PackedVector2Array([top + Vector2(-r * 0.35, r * 0.12), top + Vector2(-r * 0.3, -r * 0.1), top + Vector2(-r * 0.15, r * 0.02), top + Vector2(0, -r * 0.22), top + Vector2(r * 0.15, r * 0.02), top + Vector2(r * 0.3, -r * 0.1), top + Vector2(r * 0.35, r * 0.12)])
			ci.draw_colored_polygon(pts, a.call(Color("F2C94C")))
			ci.draw_circle(top + Vector2(0, -r * 0.05), r * 0.06, a.call(Pal.ROSE))
		"tophat":
			Draw.ellipse(ci, top + Vector2(0, r * 0.12), Vector2(r * 0.55, r * 0.09), a.call(Color("2B2440")), 16)
			ci.draw_rect(Rect2(top + Vector2(-r * 0.32, -r * 0.5), Vector2(r * 0.64, r * 0.62)), a.call(Color("2B2440")))
			ci.draw_rect(Rect2(top + Vector2(-r * 0.32, -r * 0.02), Vector2(r * 0.64, r * 0.1)), a.call(Color("8A5E4A")))
			# a monocle
			Draw.ring(ci, p + Vector2(r * 0.27, -r * 0.08), r * 0.17, a.call(Color("D6A84E")), maxf(1.5, r * 0.05))
