extends SceneTree
## Content report: every guest checked as a puzzle. For each: the one room in
## the hotel that suits them (and that it's on their floor), the tempting
## rooms on their floor and what the explanation says there, their puzzle
## (photos dealt out of order / one right object, a reason for every wrong
## one), and that the reference player helps them. Then the gratitude: one
## floor's guests pay for the next, and the whole hotel pays for everything.
##   godot --headless --path . --script res://tools/hotel_report.gd
## Writes docs/hotel_report.txt.

var _out: PackedStringArray = []


func _initialize() -> void:
	GameData.load_all()
	var db := GameData.db()
	var ok := true
	_say("Ghost Hotel content report: every guest as a puzzle.")
	_say("")
	var h := Hotel.new(db, {})
	for g in h.guests():
		var gid := str(g["id"])
		var fitting: PackedStringArray = []
		for r in h.rooms():
			if bool(h.fits(gid, str(r["id"]))["ok"]):
				fitting.append(str(r["id"]))
		var floor := int(h.chapter(str(g["chapter"]))["floor"])
		var own_floor := fitting.size() == 1 and int(h.room(fitting[0])["floor"]) == floor
		var near: PackedStringArray = []
		for r in h.rooms_on(floor):
			var rid := str(r["id"])
			if fitting.has(rid):
				continue
			var shared := 0
			for n in g["needs"]:
				if (r["traits"] as Array).has(n):
					shared += 1
			if shared > 0:
				near.append(str(r["name"]))
		var explained := true
		for r in h.rooms():
			if not fitting.has(str(r["id"])) and not h.explain(gid, str(r["id"])).contains(str(r["name"])):
				explained = false
		var p := h.puzzle(gid)
		var puzzle_ok := false
		var puzzle_text := ""
		if str(p["type"]) == "sort":
			var right: Array = []
			for ph in p["photos"]:
				right.append(str(ph["id"]))
			puzzle_ok = (Hotel.fresh_puzzle(p, gid)["order"] as Array) != right and right.size() == 4
			puzzle_text = "sort %d photos" % right.size()
		else:
			var reasons := 0
			for o in p["objects"]:
				if str(o["id"]) != str(p["answer"]) and not str(o.get("no", "")).is_empty():
					reasons += 1
			puzzle_ok = reasons == (p["objects"] as Array).size() - 1
			puzzle_text = "place 1 of %d objects, %d wrong ones explained" % [(p["objects"] as Array).size(), reasons]
		var trial := Hotel.new(db, {"started": true, "floors": 3})
		trial.assign(gid, trial.good_room(gid))
		var solved := bool(HotelPilot.solve(trial, gid).get("correct", false))
		var good := own_floor and explained and puzzle_ok and solved and (not near.is_empty() or (g["needs"] as Array).size() == 1)
		if not good:
			ok = false
		_say("  %-22s %s  room: %s; tempting on the floor: %s; wrong rooms explained: %s; puzzle: %s; reference player: %s" % [
			str(g["name"]), "OK  " if good else "FAIL", ", ".join(fitting) if not fitting.is_empty() else "NONE", ", ".join(near) if not near.is_empty() else "none",
			"yes" if explained else "NO", puzzle_text, "helped" if solved else "NOT helped"])
	var full := Hotel.new(db, {})
	HotelPilot.play_all(full)
	_say("")
	_say("  Whole hotel, reference player: %d of %d guests at peace, %d keepsakes, %d furniture, %d elevator skins, %d gratitude left" % [
		(full.s["keepsakes"] as Array).size(), full.guests().size(), (full.s["keepsakes"] as Array).size(), (full.s["furniture"] as Array).size(), (full.s["skins"] as Array).size(), int(full.s["gratitude"])])
	var all_ok := full.finished() and (full.s["furniture"] as Array).size() == (db["hotel"]["furniture"] as Array).size() and (full.s["skins"] as Array).size() == (db["hotel"]["skins"] as Array).size()
	if not all_ok:
		ok = false
	_say("")
	_say("RESULT: %s" % ("every guest fits exactly one room on their floor, every wrong room is explained, every puzzle is fair, and the gratitude pays for the whole hotel" if ok else "the content needs work"))
	var f := FileAccess.open("res://docs/hotel_report.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out) + "\n")
	f.close()
	quit(0 if ok else 1)


func _say(line: String) -> void:
	_out.append(line)
	print(line)
