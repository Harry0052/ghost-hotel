extends Screen
## Renovation: gratitude restores the next floor (once every guest on the floor
## below has moved on), then buys furniture for the lobby and new paint for the
## elevator. Everything bought shows in the hotel at once and after a restart.

var hotel: Hotel
var _list: VBoxContainer
var _left: Label


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	hotel = Progress.hotel(Save.data)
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
	var title := UI.fit(UI.title("Renovate", 30, Pal.GOLD))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var grat := UI.card(8.0, Pal.LINEN, false)
	var gr := UI.hbox(4)
	grat.add_child(gr)
	gr.add_child(HotelPanels.GlyphBox.new("heart", 22.0))
	_left = UI.label("", 17, Pal.INK, true)
	_left.name = "GratitudeLabel"
	gr.add_child(_left)
	head.add_child(grat)
	_list = UI.vbox(10)
	_list.name = "Items"
	col.add_child(UI.scroll(_list))
	_build()


func _build() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_left.text = str(int(hotel.s["gratitude"]))
	_list.add_child(_heading("FLOORS"))
	for f in hotel.floor_count():
		var ch: Dictionary = hotel.chapters()[f]
		var open := f < hotel.floors_open()
		var text := ""
		if open:
			text = "Open. %d of %d guests at peace." % [hotel.at_peace(str(ch["id"])), (ch["guests"] as Array).size()]
		elif f == hotel.next_floor():
			var r := hotel.can_restore(f)
			text = "Restore for %d gratitude." % hotel.floor_cost(f) if bool(r["ok"]) else str(r["text"])
		else:
			text = "Restore the floor below first."
		var card := _row("Floor %d: %s" % [f + 1, str(ch["name"])], text, "home")
		card.name = "Floor%d" % (f + 1)
		if not open and f == hotel.next_floor():
			var b := UI.button("Restore - %d" % hotel.floor_cost(f), "primary", "arrow_up")
			b.name = "RestoreButton"
			var can := bool(hotel.can_restore(f)["ok"])
			b.disabled = not can
			var floor := f
			b.pressed.connect(func() -> void: restore(floor))
			(card.get_child(0) as Container).add_child(b)
		_list.add_child(card)
	_list.add_child(_heading("LOBBY FURNITURE"))
	if hotel.reserve() > 0:
		var keep := UI.label("%d gratitude is kept aside for restoring the next floor. You can spend %d." % [hotel.reserve(), maxi(0, int(hotel.s["gratitude"]) - hotel.reserve())], 14, Pal.LINEN, false, HORIZONTAL_ALIGNMENT_LEFT)
		keep.name = "ReserveNote"
		keep.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(keep)
	for d in hotel.db["hotel"]["furniture"]:
		_list.add_child(_shop_row(d, "Furniture"))
	_list.add_child(_heading("ELEVATOR"))
	for d in hotel.db["hotel"]["skins"]:
		_list.add_child(_shop_row(d, "Skin"))


func _heading(text: String) -> Label:
	return UI.label(text, 14, Pal.GOLD_PALE, true, HORIZONTAL_ALIGNMENT_LEFT)


func _row(title: String, text: String, icon: String) -> PanelContainer:
	var card := UI.card(12.0, Pal.LINEN, false)
	var c := UI.vbox(6)
	card.add_child(c)
	var t := UI.label(title, 17, Pal.INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(t)
	var l := UI.label(text, 15, Pal.INK_SOFT, false, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(l)
	return card


func _shop_row(d: Dictionary, kind: String) -> PanelContainer:
	var id := str(d["id"])
	var owned := hotel.owns(id)
	var text := str(d.get("text", "Paint for the elevator cage."))
	var card := _row(str(d["name"]), text, "")
	card.name = "%s%s" % [kind, id.to_pascal_case()]
	var c := card.get_child(0) as Container
	if kind == "Skin" and owned:
		var using := str(hotel.s["skin"]) == id
		var b := UI.button("In use" if using else "Use", "secondary", "check" if using else "")
		b.name = "Use%sButton" % id.to_pascal_case()
		b.disabled = using
		b.pressed.connect(func() -> void:
			hotel.use_skin(id)
			Audio.play("tap")
			Save.flush()
			_build())
		c.add_child(b)
	elif owned:
		c.add_child(UI.label("In the lobby", 15, Pal.MINT_DEEP.darkened(0.3), true, HORIZONTAL_ALIGNMENT_LEFT))
	else:
		var b := UI.button("Buy - %d" % int(d["cost"]), "primary", "heart")
		b.name = "Buy%sButton" % id.to_pascal_case()
		b.pressed.connect(func() -> void: buy(id))
		c.add_child(b)
	return card


func buy(id: String) -> void:
	var r := hotel.buy(id)
	hotel.events.clear()
	if not bool(r["ok"]):
		App.toast(str(r["text"]))
		Audio.play("nope")
		return
	Audio.play("buy")
	App.haptic(15)
	Save.flush()
	_build()


func restore(floor: int) -> void:
	var r := hotel.restore_floor(floor)
	hotel.events.clear()
	if not bool(r["ok"]):
		App.toast(str(r["text"]))
		Audio.play("nope")
		return
	Save.flush()
	App.go("hotel", {"restored": floor})


func on_back() -> bool:
	App.go("hotel", {})
	return true
