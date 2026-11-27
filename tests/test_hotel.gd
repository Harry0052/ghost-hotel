extends TestCase
## The hotel's rules: the blueprint tests that live in the rules (T01-T05, and
## the rules' half of T06: nothing waits on an animation - the screen half is
## walked through in test_flow.gd and by the play-test bot), and the content
## itself - every guest fits exactly one room, every puzzle is well made, and
## the gratitude adds up.


func _db() -> Dictionary:
	return GameData.db()


func _hotel() -> Hotel:
	return Hotel.new(_db(), (Progress.DEFAULTS["hotel"] as Dictionary).duplicate(true))


func _ids(h: Hotel) -> Array:
	var out: Array = []
	for g in h.guests():
		out.append(str(g["id"]))
	return out


## Every guest who is staying, and their room: no room may appear twice.
func _no_overlap(h: Hotel) -> bool:
	var seen := {}
	for gid in h.staying():
		var r := h.room_of(str(gid))
		if seen.has(r):
			return false
		seen[r] = true
	return true


# ---- the content ----------------------------------------------------------------------------------------
func test_the_content_matches_the_blueprint() -> void:
	var h := _hotel()
	eq(h.chapters().size(), 3, "three hotel floors")
	eq(h.guests().size(), 9, "nine guests, three to a floor")
	eq(h.rooms().size(), 9, "three rooms on each floor")
	for c in h.chapters():
		eq((c["guests"] as Array).size(), 3, "%s: help three guests move on" % str(c["id"]))
		eq(h.rooms_on(int(c["floor"])).size(), 3, "%s: three rooms" % str(c["id"]))
	var kinds := {}
	for g in h.guests():
		kinds[str(h.puzzle(str(g["id"]))["type"])] = true
	eq(kinds.keys().size(), 2, "two puzzle types: sort the photos, place the keepsake")
	ge((_db()["hotel"]["furniture"] as Array).size(), 3, "furniture to unlock")
	ge((_db()["hotel"]["skins"] as Array).size(), 3, "elevator skins")
	eq(h.floors_open(), 1, "a new hotel opens with the ground floor")
	eq(h.lobby(), ["agatha", "barty", "fern"], "and its three guests waiting in the lobby")


func test_every_guest_fits_exactly_one_room_on_their_own_floor() -> void:
	var h := _hotel()
	for g in h.guests():
		var gid := str(g["id"])
		var fitting: Array = []
		for r in h.rooms():
			if bool(h.fits(gid, str(r["id"]))["ok"]):
				fitting.append(str(r["id"]))
		eq(fitting.size(), 1, "%s fits exactly one room (%s)" % [gid, ", ".join(PackedStringArray(fitting))])
		if fitting.size() == 1:
			eq(int(h.room(str(fitting[0]))["floor"]), int(h.chapter(str(g["chapter"]))["floor"]), "%s's room is on their own floor" % gid)
		for t in (g["needs"] as Array) + (g["dislikes"] as Array):
			ok(not h.trait_def(str(t)).is_empty(), "%s: trait %s is defined" % [gid, str(t)])
		for rid in (g["wrong"] as Dictionary).keys():
			no(bool(h.fits(gid, str(rid))["ok"]), "%s's line for the %s is for a room that doesn't suit them" % [gid, str(rid)])
		# on their own floor, at least one other room is a near miss: it has something they need
		var near := false
		for r in h.rooms_on(int(h.chapter(str(g["chapter"]))["floor"])):
			if str(r["id"]) != h.good_room(gid):
				for n in g["needs"]:
					if (r["traits"] as Array).has(n):
						near = true
		ok(near or (g["needs"] as Array).size() == 1, "%s: some other room on the floor is tempting" % gid)


func test_every_puzzle_is_well_made() -> void:
	var h := _hotel()
	for g in h.guests():
		var gid := str(g["id"])
		var p := h.puzzle(gid)
		ok(not str(p["memory"]).is_empty(), "%s: the memory is told" % gid)
		if str(p["type"]) == "sort":
			var ids := {}
			for ph in p["photos"]:
				ids[str(ph["id"])] = true
				ok(not str(ph["caption"]).is_empty(), "%s: every photo has a caption" % gid)
			eq(ids.size(), 4, "%s: four different photos" % gid)
			var fresh := Hotel.fresh_puzzle(p, gid)
			var right: Array = []
			for ph in p["photos"]:
				right.append(str(ph["id"]))
			ne(fresh["order"], right, "%s: the photos are never dealt already in order" % gid)
			eq(Hotel.fresh_puzzle(p, gid), fresh, "%s: and always dealt the same way" % gid)
		else:
			var answers := 0
			for o in p["objects"]:
				if str(o["id"]) == str(p["answer"]):
					answers += 1
				else:
					ok(not str(o.get("no", "")).is_empty(), "%s: wrong object %s says why" % [gid, str(o["id"])])
			eq(answers, 1, "%s: exactly one right object" % gid)
			eq((p["objects"] as Array).size(), 4, "%s: four objects to choose from" % gid)
		ok(not str(g["keepsake"]["name"]).is_empty(), "%s: leaves a keepsake" % gid)
		ok(not str(g["farewell"]).is_empty(), "%s: a farewell" % gid)


func test_the_gratitude_adds_up() -> void:
	var h := _hotel()
	var earned := h.guests().size() * int(_db()["tuning"]["gratitude_per_guest"])
	var costs := 0
	for f in range(1, h.floor_count()):
		costs += h.floor_cost(f)
	var shop := 0
	for d in _db()["hotel"]["furniture"] + _db()["hotel"]["skins"]:
		shop += int(d["cost"])
	ge(earned, costs + shop, "helping every guest pays for every floor and everything in the shop")
	ge(int(_db()["tuning"]["gratitude_per_guest"]) * 3, h.floor_cost(1), "one floor's guests pay for the next floor")
	ge(int(_db()["tuning"]["gratitude_per_guest"]) * 6 - h.floor_cost(1), h.floor_cost(2), "and so on up")
	HotelPilot.play_all(h)
	ok(h.finished(), "the reference player helps every guest")
	eq((h.s["keepsakes"] as Array).size(), 9, "nine keepsakes")
	eq((h.s["furniture"] as Array).size(), (_db()["hotel"]["furniture"] as Array).size(), "all the furniture")
	eq((h.s["skins"] as Array).size(), (_db()["hotel"]["skins"] as Array).size(), "every elevator skin")
	eq(int(h.s["gratitude"]), earned - costs - shop, "gratitude spent exactly")


func test_furniture_never_eats_the_next_floor() -> void:
	var h := _hotel()
	for gid in ["agatha", "barty", "fern"]:
		h.assign(gid, h.good_room(gid))
		HotelPilot.solve(h, gid)
	eq(int(h.s["gratitude"]), 90, "the ground floor's guests leave 90 gratitude")
	eq(h.reserve(), 60, "60 of it is kept for the middle floor")
	ok(bool(h.buy("rug")["ok"]), "a rug (10) is fine")
	ok(bool(h.buy("fern_pot")["ok"]), "a potted fern (10) is fine: 70 left")
	var r := h.buy("portrait")
	no(bool(r["ok"]), "but not the portrait, which would leave less than 60")
	eq(str(r["why"]), "reserve", "it says why")
	ok(str(r["text"]).contains("60"), "and how much is kept: %s" % str(r["text"]))
	ok(bool(h.restore_floor(1)["ok"]), "the middle floor can always be restored")


# ---- T01 ----------------------------------------------------------------------------------------------------
func test_t01_a_wrong_room_is_explained_and_costs_nothing() -> void:
	var h := _hotel()
	HotelPilot.play_all(h, false)
	# check every guest against every room that doesn't suit them, with every floor open
	for g in h.guests():
		var gid := str(g["id"])
		for r in h.rooms():
			var rid := str(r["id"])
			var f := h.fits(gid, rid)
			if bool(f["ok"]):
				continue
			var text := h.explain(gid, rid)
			ok(text.contains(str(r["name"])), "%s in the %s: the explanation names the room" % [gid, rid])
			var reason := ""
			if not (f["clash"] as Array).is_empty():
				reason = str(h.trait_def(str(f["clash"][0]))["dislike"])
			else:
				reason = str(h.trait_def(str(f["missing"][0]))["need"])
			ok(text.contains(reason), "%s in the %s: and says what's wrong ('%s'): %s" % [gid, rid, reason, text])
	# and through the real check-in, on a fresh hotel
	var h2 := _hotel()
	var gratitude := int(h2.s["gratitude"])
	var r := h2.assign("agatha", "music_room")
	no(bool(r["ok"]), "Agatha can't stay in the Music Room")
	eq(str(r["why"]), "mismatch", "because it doesn't suit her")
	ok(str(r["text"]).contains("noise"), "and the explanation says why: %s" % str(r["text"]))
	eq(str(r["hint"]), "library", "with the right room pointed out")
	eq(h2.state_of("agatha"), "lobby", "she waits in the lobby again - never removed")
	eq(h2.gs("agatha")["tries"], ["music_room"], "the try is remembered for her card")
	eq(int(h2.s["gratitude"]), gratitude, "and nothing is taken away")
	ok(bool(h2.assign("agatha", "library")["ok"]), "the right room works straight after")
	var closed := h2.assign("barty", "kitchen")
	eq(str(closed["why"]), "closed", "a room on a floor not yet restored is refused")
	ok(not str(closed["text"]).is_empty(), "with a reason")


# ---- T02 ----------------------------------------------------------------------------------------------------
func test_t02_guests_survive_pause_and_reopen_exactly() -> void:
	var data: Dictionary = Progress.DEFAULTS.duplicate(true)
	var h := Hotel.new(_db(), data["hotel"])
	h.assign("agatha", "music_room")
	h.assign("barty", "music_room")
	h.assign("agatha", "library")
	h.sort_swap("barty", 0, 3)
	h.sort_check("barty")
	h.place_try("agatha", "tea")
	h.place_try("agatha", "card")
	var before: Dictionary = h.s.duplicate(true)
	# through the same text the save file holds
	var back: Variant = JSON.parse_string(JSON.stringify(data))
	var h2 := Hotel.new(_db(), back["hotel"])
	eq(h2.state_of("agatha"), "room", "Agatha is still in her room")
	eq(h2.room_of("agatha"), "library", "the Library")
	eq(h2.room_of("barty"), "music_room", "Barty is still in the Music Room")
	eq(h2.lobby(), ["fern"], "Fern is still waiting")
	eq(h2.puzzle_state("barty")["order"], before["guests"]["barty"]["puzzle"]["order"], "Barty's photos are in the same order")
	eq(h2.puzzle_state("barty")["checked"], before["guests"]["barty"]["puzzle"]["checked"], "with the same ticks")
	eq(h2.puzzle_state("agatha")["tried"], ["tea", "card"], "Agatha's tried objects are remembered")
	eq(h2.gs("agatha")["tries"], ["music_room"], "and the room she didn't like")
	eq(JSON.stringify(JSON.parse_string(JSON.stringify(h2.s))), JSON.stringify(JSON.parse_string(JSON.stringify(before))), "the whole hotel comes back exactly")
	# and plays on the same
	ok(bool(HotelPilot.solve(h, "barty")["correct"]) and bool(HotelPilot.solve(h2, "barty")["correct"]), "both finish Barty's puzzle the same way")


# ---- T03 ----------------------------------------------------------------------------------------------------
func test_t03_a_keepsake_is_claimed_once() -> void:
	var h := _hotel()
	h.assign("fern", "conservatory")
	ok(bool(HotelPilot.solve(h, "fern")["correct"]), "Fern's acorn is planted")
	eq(h.s["unclaimed"], ["fern"], "her keepsake waits")
	var g0 := int(h.s["gratitude"])
	var r := h.claim_keepsake("fern")
	ok(bool(r["ok"]), "claimed")
	eq(str(r["keepsake"]["id"]), "sapling", "the sapling")
	no(bool(h.claim_keepsake("fern")["ok"]), "and never again")
	no(bool(h.claim_keepsake("agatha")["ok"]), "a keepsake not yet left can't be claimed")
	eq(h.s["keepsakes"], ["fern"], "one keepsake in the journal")
	eq(int(h.s["gratitude"]), g0, "claiming pays nothing more")
	# solving again isn't possible either: she's gone
	no(bool(h.place_try("fern", "acorn")["ok"]), "a guest who moved on has no puzzle left")
	# a damaged save can't double it, or lose it
	var bad := h.s.duplicate(true)
	bad["keepsakes"] = ["fern", "fern", "agatha"]
	bad["unclaimed"] = ["fern"]
	var h2 := Hotel.new(_db(), bad)
	eq(h2.s["keepsakes"], ["fern"], "duplicates and keepsakes of guests still here are dropped")
	eq(h2.s["unclaimed"], [], "a claimed keepsake can't also be waiting")
	var lost := h.s.duplicate(true)
	lost["keepsakes"] = []
	lost["unclaimed"] = []
	var h3 := Hotel.new(_db(), lost)
	eq(h3.s["unclaimed"], ["fern"], "a keepsake missing from a damaged save is waiting again, not lost")


# ---- T04 ----------------------------------------------------------------------------------------------------
func test_t04_a_room_holds_one_guest() -> void:
	var h := _hotel()
	ok(bool(h.assign("agatha", "library")["ok"]), "Agatha takes the Library")
	var r := h.assign("barty", "library")
	no(bool(r["ok"]), "Barty can't share it")
	eq(str(r["why"]), "taken", "because it's taken")
	ok(str(r["text"]).contains("Agatha"), "and says by whom: %s" % str(r["text"]))
	eq(h.occupant("library"), "agatha", "Agatha keeps it")
	no(bool(h.assign("agatha", "conservatory")["ok"]), "a guest already in a room can't be checked in again")
	ok(_no_overlap(h), "no room holds two")
	# a damaged save with two guests in one room
	var bad := h.s.duplicate(true)
	bad["guests"]["barty"] = {"state": "room", "room": "library"}
	bad["guests"]["fern"] = {"state": "room", "room": "library"}
	var h2 := Hotel.new(_db(), bad)
	eq(h2.occupant("library"), "agatha", "the first stays")
	eq(h2.state_of("barty"), "lobby", "the others go back to the lobby")
	eq(h2.state_of("fern"), "lobby", "both of them")
	ok(_no_overlap(h2), "no overlap after repair")


# ---- T05 ----------------------------------------------------------------------------------------------------
func test_t05_a_chapter_is_done_only_when_its_guests_have_moved_on() -> void:
	var h := _hotel()
	no(h.chapter_done("ch1"), "not done at the start")
	for gid in ["agatha", "barty"]:
		h.assign(gid, h.good_room(gid))
		HotelPilot.solve(h, gid)
	no(h.chapter_done("ch1"), "two of three is not done")
	h.assign("fern", "conservatory")
	no(h.chapter_done("ch1"), "the third checked in is not done either")
	h.s["gratitude"] = 999
	var r := h.restore_floor(1)
	no(bool(r["ok"]), "the next floor can't be restored, however much gratitude")
	eq(str(r["why"]), "guests", "because a guest is still here")
	HotelPilot.solve(h, "fern")
	ok(h.chapter_done("ch1"), "done when the last one moves on")
	var ev := h.events.filter(func(e: Dictionary) -> bool: return str(e["type"]) == "chapter_done")
	eq(ev.size(), 1, "the chapter announces itself once")
	ok(bool(h.restore_floor(1)["ok"]), "and the next floor can be restored")
	eq(h.lobby(), ["rosalind", "pip", "brine"], "its guests arrive")
	no(h.chapter_done("ch2"), "the new chapter starts undone")
	# nothing else can mark a chapter done: not a save that says so, not counts
	var forged: Dictionary = Progress.DEFAULTS.duplicate(true)
	forged["completed_level_ids"] = ["ch1", "ch2", "ch3"]
	forged["hotel"] = {"started": true, "floors": 3, "told": ["ch1", "ch2", "ch3"], "gratitude": 500}
	var h2 := Hotel.new(_db(), forged["hotel"])
	eq(h2.chapters_done(), 0, "a save claiming done chapters, with no guests moved on, has none done")
	no(h2.finished(), "and the hotel isn't finished")
	eq(h2.lobby().size(), 9, "every guest of an open floor is waiting")


# ---- T06: the rules' half -------------------------------------------------------------------------------------------
func test_t06_nothing_in_the_rules_waits_for_an_animation() -> void:
	var h := _hotel()
	h.assign("agatha", "library")
	var g0 := int(h.s["gratitude"])
	ok(bool(h.place_try("agatha", "daisy")["correct"]), "the right object")
	# at once - before any farewell could have played - everything has happened
	eq(h.state_of("agatha"), "gone", "Agatha has moved on")
	eq(int(h.s["gratitude"]), g0 + int(_db()["tuning"]["gratitude_per_guest"]), "the gratitude is given")
	eq(h.occupant("library"), "", "the Library is free")
	eq(h.s["unclaimed"], ["agatha"], "the keepsake is waiting (the farewell picks it up, or a tap does)")
	h.s["gratitude"] = 999
	for gid in ["barty", "fern"]:
		h.assign(gid, h.good_room(gid))
		HotelPilot.solve(h, gid)
	ok(bool(h.restore_floor(1)["ok"]), "a floor restored")
	eq(h.lobby().size(), 3, "its guests are in the lobby at once (the arrival animation only shows it)")


# ---- repair and random play ---------------------------------------------------------------------------------
func test_a_damaged_save_is_repaired() -> void:
	var bad := {"started": true, "floors": 7, "gratitude": -5, "junk": 1, "skin": "gold", "skins": ["mint", 3, "mint"],
		"furniture": ["rug", "throne"], "told": ["ch1", 4, "nope"],
		"guests": {"agatha": {"state": "room", "room": "music_room", "puzzle": "x", "extra": 1},
			"barty": {"state": "flying", "room": 4}, "fern": "broken", "ghost": {"state": "lobby"},
			"pip": {"state": "room", "room": "nursery", "puzzle": {"tried": ["ball", "buttons", "ball", "nope"]}},
			"rosalind": {"state": "room", "room": "kitchen", "puzzle": {"order": ["eggs", "eggs", "bake", "cream"]}}}}
	var h := Hotel.new(_db(), bad)
	eq(h.floors_open(), 3, "floors clamped")
	eq(int(h.s["gratitude"]), 0, "gratitude can't be negative")
	no(h.s.has("junk"), "unknown keys dropped")
	no((h.s["guests"] as Dictionary).has("ghost"), "unknown guests dropped")
	eq(h.state_of("agatha"), "lobby", "a guest in a room that doesn't suit them goes back to the lobby")
	eq(h.state_of("barty"), "lobby", "a nonsense state becomes the lobby on an open floor")
	eq(h.state_of("fern"), "lobby", "a broken guest is rebuilt")
	eq(h.room_of("pip"), "nursery", "a sound stay is kept")
	eq(h.puzzle_state("pip")["tried"], ["ball"], "tried objects: known wrong ones, once (never the answer)")
	var order: Array = h.puzzle_state("rosalind")["order"]
	var sorted := order.duplicate()
	sorted.sort()
	eq(sorted, ["bake", "cream", "eggs", "flour"], "a broken photo order is dealt afresh")
	eq(h.s["skins"], ["brass", "mint"], "skins: known, once, and the brass cage always")
	eq(str(h.s["skin"]), "brass", "an unknown skin falls back to brass")
	eq(h.s["furniture"], ["rug"], "furniture: known only")
	eq(h.s["told"], ["ch1"], "told: known only")
	var copy: Dictionary = h.s.duplicate(true)
	h.repair()
	eq(h.s, copy, "repair is stable")


func test_random_play_never_breaks_the_hotel() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1616
	for run in 20:
		var h := _hotel()
		var rooms: Array = []
		for r in h.rooms():
			rooms.append(str(r["id"]))
		var ids := _ids(h)
		var claimed := {}
		for k in 600:
			var gid := str(ids[rng.randi() % ids.size()])
			match rng.randi() % 8:
				0, 1:
					h.assign(gid, str(rooms[rng.randi() % rooms.size()]))
				2:
					if str(h.puzzle(gid)["type"]) == "sort":
						h.sort_swap(gid, rng.randi_range(-1, 4), rng.randi_range(-1, 4))
					else:
						var objs: Array = h.puzzle(gid)["objects"]
						h.place_try(gid, str(objs[rng.randi() % objs.size()]["id"]))
				3:
					if str(h.puzzle(gid)["type"]) == "sort":
						h.sort_check(gid)
				4:
					var r := h.claim_keepsake(gid)
					if bool(r["ok"]):
						if claimed.has(gid):
							fail("run %d: %s's keepsake claimed twice" % [run, gid])
						claimed[gid] = true
				5:
					h.restore_floor(rng.randi_range(0, 3))
				6:
					var shop: Array = _db()["hotel"]["furniture"] + _db()["hotel"]["skins"]
					h.buy(str(shop[rng.randi() % shop.size()]["id"]))
				7:
					h.assign(gid, h.good_room(gid))
			if not _no_overlap(h):
				fail("run %d: two guests share a room at step %d" % [run, k])
				break
			if int(h.s["gratitude"]) < 0:
				fail("run %d: gratitude below zero" % run)
				break
			for c in h.chapters():
				var all_gone := true
				for g in c["guests"]:
					if h.state_of(str(g)) != "gone":
						all_gone = false
				if h.chapter_done(str(c["id"])) != all_gone:
					fail("run %d: %s done=%s but guests say %s" % [run, str(c["id"]), h.chapter_done(str(c["id"])), all_gone])
		var copy: Dictionary = h.s.duplicate(true)
		h.repair()
		eq(h.s, copy, "run %d: random play leaves a state repair doesn't need to touch" % run)
		# whatever happened, the hotel can still be finished
		HotelPilot.play_all(h)
		ok(h.finished(), "run %d: and the hotel can always still be finished" % run)
		eq((h.s["keepsakes"] as Array).size(), 9, "run %d: with every keepsake exactly once" % run)
