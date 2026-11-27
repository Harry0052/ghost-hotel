extends Screen
## Home: the hotel at night, lamps lit in every restored room. The title, one
## big PLAY / CONTINUE button, a progress badge, and settings.

var _view: HotelView


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	var h := Progress.hotel(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.PLUM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var sky := NightSky.new()
	add_child(sky)
	_view = HotelView.new()
	_view.name = "HomeHotel"
	_view.hotel = h
	add_child(_view)
	var safe := UI.safe_area(20.0, 520.0)
	add_child(safe)
	var col := UI.vbox(8)
	safe.add_child(col)
	var top := UI.hbox(8)
	col.add_child(top)
	var badge := UI.badge("%d of %d guests at peace" % [(h.s["keepsakes"] as Array).size() + (h.s["unclaimed"] as Array).size(), h.guests().size()], Pal.LINEN, Pal.INK, 15)
	badge.name = "ProgressBadge"
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(badge)
	top.add_child(UI.spacer(true))
	var settings := UI.icon_button("gear", 52.0, "secondary")
	settings.name = "SettingsButton"
	settings.pressed.connect(func() -> void: Panels.open_settings())
	top.add_child(settings)
	var logo := UI.vbox(0)
	logo.name = "Logo"
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(logo)
	logo.add_child(UI.snug(UI.fit(UI.title("GHOST", 46.0 / UI.text_scale, Pal.LINEN)), 0.8))
	logo.add_child(UI.snug(UI.fit(UI.title("HOTEL", 46.0 / UI.text_scale, Pal.GOLD)), 0.8))
	var tag := UI.label("Every guest has one unfinished story.", 16, Pal.LINEN, true)
	tag.name = "Tagline"
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(tag)
	col.add_child(UI.spacer(true))
	var next := UI.card(10.0, Pal.LINEN, false)
	next.name = "NextCard"
	var line := UI.label(_progress_line(h), 15, Pal.INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	line.name = "ProgressLine"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next.add_child(line)
	col.add_child(next)
	var play := UI.button("CONTINUE" if Progress.has_played(Save.data) else "PLAY", "primary", "play")
	play.name = "PlayButton"
	play.custom_minimum_size.y = 68
	play.pressed.connect(func() -> void: App.go("hotel", {}))
	col.add_child(play)
	Fx.rise_in(play, 0.05)


func _progress_line(h: Hotel) -> String:
	if not Progress.has_played(Save.data):
		return "The old hotel is opening its doors again, and three guests are already waiting in the lobby."
	if h.finished():
		return "Every guest has moved on, and every floor is restored. The hotel is whole again."
	var ch := h.current_chapter()
	var waiting := h.lobby().size()
	return "Chapter %d, %s: %d of %d guests at peace%s." % [h.chapters().find(ch) + 1, str(ch["name"]).to_lower(), h.at_peace(str(ch["id"])), (ch["guests"] as Array).size(), (", %d waiting in the lobby" % waiting) if waiting > 0 else ""]


func _process(_delta: float) -> void:
	_view.calm = App.reduced_motion()
	var tag := find_child("Tagline", true, false) as Control
	var next := find_child("NextCard", true, false) as Control
	if tag == null or next == null:
		return
	var top := tag.get_global_rect().end.y + 10.0
	var w := minf(App.viewport_size().x - 40.0, 420.0)
	_view.area = Rect2((App.viewport_size().x - w) * 0.5, top, w, maxf(120.0, next.get_global_rect().position.y - 12.0 - top))


func on_back() -> bool:
	return false


## Stars over the hotel.
class NightSky extends Control:
	var _t: float = 0.0

	func _init() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _draw() -> void:
		Draw.v_gradient(self, Rect2(Vector2.ZERO, size), [Pal.PLUM_DEEP, Pal.PLUM, Pal.PLUM_SOFT])
		for i in 40:
			var p := Vector2(fmod(i * 97.3, size.x), fmod(i * 53.7, size.y * 0.7))
			var a := 0.5 if App.reduced_motion() else 0.35 + 0.3 * sin(_t * 1.5 + i)
			draw_circle(p, 1.2 + fmod(i * 0.37, 1.0), Draw.alpha(Pal.LINEN, a))
		Draw.glow(self, Vector2(size.x * 0.82, size.y * 0.1), 50.0, Draw.alpha(Pal.GOLD_PALE, 0.25), 16)
		draw_circle(Vector2(size.x * 0.82, size.y * 0.1), 20.0, Color("F3EBC8"))
