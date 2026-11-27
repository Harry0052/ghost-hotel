class_name HotelPilot
extends RefCounted
## The reference player: checks each waiting guest into the one room that
## suits them, solves their memory puzzle, keeps every keepsake and restores
## each floor as soon as it can. Used by the tests, the content report and the
## screenshot bot. It only does what a player could.


## Solves a guest's puzzle the way a player would: by swapping photos into the right order, or placing the right thing.
static func solve(h: Hotel, gid: String) -> Dictionary:
	var p := h.puzzle(gid)
	if str(p["type"]) == "sort":
		var photos: Array = p["photos"]
		for i in photos.size():
			var order: Array = h.puzzle_state(gid)["order"]
			var j := order.find(str(photos[i]["id"]))
			if j != i:
				h.sort_swap(gid, i, j)
		return h.sort_check(gid)
	return h.place_try(gid, str(p["answer"]))


## Plays the whole hotel to the end. Returns how many actions it took.
static func play_all(h: Hotel, buy_everything: bool = true) -> int:
	var actions := 0
	for guard in 100:
		if h.finished() and (h.s["unclaimed"] as Array).is_empty():
			break
		for gid in h.lobby():
			h.assign(str(gid), h.good_room(str(gid)))
			actions += 1
		for gid in h.staying():
			solve(h, str(gid))
			actions += 1
		for gid in (h.s["unclaimed"] as Array).duplicate():
			h.claim_keepsake(str(gid))
			actions += 1
		var f := h.next_floor()
		if f >= 0 and bool(h.can_restore(f)["ok"]):
			h.restore_floor(f)
			actions += 1
	if buy_everything:
		for d in h.db["hotel"]["furniture"] + h.db["hotel"]["skins"]:
			if not h.owns(str(d["id"])):
				h.buy(str(d["id"]))
				actions += 1
	return actions
