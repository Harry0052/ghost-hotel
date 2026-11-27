extends Screen
## The keepsake journal: a shelf of every keepsake kept, then every guest -
## their whole story once they have moved on, where they are while they stay,
## and a silhouette for those still to arrive.

func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	var h := Progress.hotel(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.PLUM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(16.0, 560.0)
	add_child(safe)
	var col := UI.vbox(10)
	safe.add_child(col)
	var head := UI.hbox(10)
	col.add_child(head)
	var back := UI.icon_button("back", 52.0, "secondary")
	back.name = "BackButton"
	back.sound = "back"
	back.pressed.connect(func() -> void: App.go("hotel", {}))
	head.add_child(back)
	var title := UI.fit(UI.title("Guest Journal", 30, Pal.GOLD))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var list := UI.vbox(10)
	list.name = "Entries"
	col.add_child(UI.scroll(list))
	# the shelf
	list.add_child(_heading("KEEPSAKES (%d of %d)" % [(h.s["keepsakes"] as Array).size(), h.guests().size()]))
	var shelf := HFlowContainer.new()
	shelf.name = "Shelf"
	shelf.add_theme_constant_override("h_separation", 6)
	shelf.add_theme_constant_override("v_separation", 6)
	for g in h.guests():
		var gid := str(g["id"])
		var box := PanelContainer.new()
		var kept := (h.s["keepsakes"] as Array).has(gid)
		box.add_theme_stylebox_override("panel", UI.box_style(Pal.LINEN if kept else Pal.PLUM_SOFT, 10.0, 4.0))
		box.add_child(HotelPanels.GlyphBox.new(str(g["keepsake"]["glyph"]) if kept else "unknown", 46.0, Pal.PLUM_PALE))
		box.name = "Keepsake%s" % gid.to_pascal_case()
		shelf.add_child(box)
	list.add_child(shelf)
	# the guests
	list.add_child(_heading("GUESTS"))
	for g in h.guests():
		var gid := str(g["id"])
		var st := h.state_of(gid)
		var card := UI.card(12.0, Pal.LINEN if st != "away" else Pal.PLUM_SOFT, false)
		card.name = "Guest%s" % gid.to_pascal_case()
		var row := UI.hbox(10)
		card.add_child(row)
		if st == "away":
			var ch := h.chapter(str(g["chapter"]))
			row.add_child(_wrap("A guest yet to arrive - when %s is restored." % str(ch["name"]).to_lower(), 15, Pal.LINEN))
		else:
			row.add_child(HotelPanels.Portrait.new(g, 64.0, "happy" if st == "gone" else "calm"))
			var c := UI.vbox(2)
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c.add_child(_wrap(str(g["name"]), 17, Pal.INK, true))
			c.add_child(_wrap(HotelPanels.who(g, str(g["role"])), 14, Pal.INK_SOFT, true))
			c.add_child(_wrap(str(g["story"]), 15, Pal.INK_SOFT))
			match st:
				"gone":
					c.add_child(_wrap(str(g["farewell"]), 15, Pal.INK))
					var kept := (h.s["keepsakes"] as Array).has(gid)
					c.add_child(_wrap(("Left behind: %s." if kept else "Left behind: %s - still waiting in the %s.") % ([str(g["keepsake"]["name"]).to_lower()] if kept else [str(g["keepsake"]["name"]).to_lower(), str(h.room(str(h.gs(gid)["stayed"]))["name"])]), 14, Pal.MINT_DEEP.darkened(0.35), true))
				"room":
					c.add_child(_wrap("Staying in the %s." % str(h.room(h.room_of(gid))["name"]), 14, Pal.INK, true))
				_:
					c.add_child(_wrap("Waiting in the lobby.", 14, Pal.INK, true))
			row.add_child(c)
		list.add_child(card)


func _heading(text: String) -> Label:
	return UI.label(text, 14, Pal.GOLD_PALE, true, HORIZONTAL_ALIGNMENT_LEFT)


func _wrap(text: String, px: float, color: Color, bold: bool = false) -> Label:
	var l := UI.label(text, px, color, bold, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func on_back() -> bool:
	App.go("hotel", {})
	return true
