class_name Hotel
extends RefCounted
## The hotel's rules. Guests arrive in the lobby when their floor opens; each
## is checked into a room that has everything they need and nothing they
## dislike (a wrong room is explained and costs nothing - blueprint T01); a
## room holds one guest at a time (T04, and where a guest is staying is the
## only record of who is in a room, so two can never share one). In their room
## each guest has a small memory puzzle; solving it lets them move on, leaving
## gratitude and a keepsake that can be claimed exactly once (T03). A chapter
## is done when every one of its guests has actually moved on (T05). Gratitude
## restores the next floor, then buys furniture and elevator skins.
## Everything lives in one saved dictionary, so a guest and their half-done
## puzzle are exactly as they were after pausing or reopening (T02).

const STATES := ["away", "lobby", "room", "gone"]

var db: Dictionary
var s: Dictionary
var events: Array[Dictionary] = []


func _init(p_db: Dictionary, state: Dictionary) -> void:
	db = p_db
	s = state
	repair()
	events.clear()


# ---- content ---------------------------------------------------------------------------------------
func guests() -> Array:
	return db["hotel"]["guests"]


func rooms() -> Array:
	return db["hotel"]["rooms"]


func chapters() -> Array:
	return db["hotel"]["chapters"]


func guest(id: String) -> Dictionary:
	for g in guests():
		if str(g["id"]) == id:
			return g
	return {}


func room(id: String) -> Dictionary:
	for r in rooms():
		if str(r["id"]) == id:
			return r
	return {}


func chapter(id: String) -> Dictionary:
	for c in chapters():
		if str(c["id"]) == id:
			return c
	return {}


func trait_def(id: String) -> Dictionary:
	return db["hotel"]["traits"].get(id, {})


func rooms_on(floor: int) -> Array:
	return rooms().filter(func(r: Dictionary) -> bool: return int(r["floor"]) == floor)


func floor_count() -> int:
	return chapters().size()


# ---- where everyone is ---------------------------------------------------------------------------------
func gs(id: String) -> Dictionary:
	return s["guests"][id]


func state_of(id: String) -> String:
	return str(gs(id)["state"])


func room_of(id: String) -> String:
	return str(gs(id)["room"]) if state_of(id) == "room" else ""


## Who is staying in a room ("" if nobody). Worked out from the guests, so a room can't hold two.
func occupant(room_id: String) -> String:
	for g in guests():
		if room_of(str(g["id"])) == room_id:
			return str(g["id"])
	return ""


func floors_open() -> int:
	return int(s["floors"])


func room_open(room_id: String) -> bool:
	var r := room(room_id)
	return not r.is_empty() and int(r["floor"]) < floors_open()


func lobby() -> Array:
	var out: Array = []
	for g in guests():
		if state_of(str(g["id"])) == "lobby":
			out.append(str(g["id"]))
	return out


func staying() -> Array:
	var out: Array = []
	for g in guests():
		if state_of(str(g["id"])) == "room":
			out.append(str(g["id"]))
	return out


# ---- fitting a guest to a room --------------------------------------------------------------------------
## What a room lacks that a guest needs, and what it has that they can't stand.
func fits(guest_id: String, room_id: String) -> Dictionary:
	var g := guest(guest_id)
	var r := room(room_id)
	var missing: Array = []
	var clash: Array = []
	for n in g.get("needs", []):
		if not (r.get("traits", []) as Array).has(n):
			missing.append(str(n))
	for d in g.get("dislikes", []):
		if (r.get("traits", []) as Array).has(d):
			clash.append(str(d))
	return {"ok": missing.is_empty() and clash.is_empty() and not r.is_empty(), "missing": missing, "clash": clash}


## The one room in the hotel that suits a guest (the content is checked to have exactly one).
func good_room(guest_id: String) -> String:
	for r in rooms():
		if bool(fits(guest_id, str(r["id"]))["ok"]):
			return str(r["id"])
	return ""


## Why a room doesn't suit a guest, in two sentences at most: their own reaction if they have one, then
## the plainest reason (something they can't stand comes first, then the first thing missing).
func explain(guest_id: String, room_id: String) -> String:
	var g := guest(guest_id)
	var r := room(room_id)
	var f := fits(guest_id, room_id)
	var parts: PackedStringArray = []
	var own := str((g.get("wrong", {}) as Dictionary).get(room_id, ""))
	if not own.is_empty():
		parts.append(own)
	if not (f["clash"] as Array).is_empty():
		var d := str(f["clash"][0])
		parts.append("%s can't bear %s, and the %s is %s." % [_who(g), str(trait_def(d)["dislike"]), str(r["name"]), str(trait_def(d)["is"])])
	elif not (f["missing"] as Array).is_empty():
		var n := str(f["missing"][0])
		parts.append("%s needs %s, and the %s isn't %s." % [_who(g), str(trait_def(n)["need"]), str(r["name"]), str(trait_def(n)["is"])])
	return " ".join(parts)


func _who(g: Dictionary) -> String:
	var n := str(g["short"])
	return n.substr(0, 1).to_upper() + n.substr(1)


## Checks a guest from the lobby into a room. A room that doesn't suit them is explained (T01), and the
## guest simply waits in the lobby again, with the right room pointed out. A taken room is refused (T04).
func assign(guest_id: String, room_id: String) -> Dictionary:
	if guest(guest_id).is_empty() or room(room_id).is_empty():
		return _no("unknown", "There's no such guest or room.")
	if state_of(guest_id) != "lobby":
		return _no("not_waiting", "%s isn't waiting in the lobby." % _who(guest(guest_id)))
	if not room_open(room_id):
		return _no("closed", "The %s is still under dust sheets. Restore its floor first." % str(room(room_id)["name"]))
	var who := occupant(room_id)
	if not who.is_empty():
		return _no("taken", "%s is already staying in the %s. One guest to a room." % [_who(guest(who)), str(room(room_id)["name"])])
	if not bool(fits(guest_id, room_id)["ok"]):
		var tries: Array = gs(guest_id)["tries"]
		if not tries.has(room_id):
			tries.append(room_id)
		gs(guest_id)["hint"] = true
		events.append({"type": "mismatch", "guest": guest_id, "room": room_id})
		var good := good_room(guest_id)
		return {"ok": false, "why": "mismatch", "text": explain(guest_id, room_id), "hint": good if room_open(good) else ""}
	gs(guest_id)["state"] = "room"
	gs(guest_id)["room"] = room_id
	events.append({"type": "checked_in", "guest": guest_id, "room": room_id})
	return {"ok": true}


# ---- the memory puzzles ------------------------------------------------------------------------------------
func puzzle(guest_id: String) -> Dictionary:
	return guest(guest_id)["puzzle"]


## The guest's puzzle as it stands (set up the first time it's opened, then kept in the save).
func puzzle_state(guest_id: String) -> Dictionary:
	var g := gs(guest_id)
	if typeof(g.get("puzzle")) != TYPE_DICTIONARY or (g["puzzle"] as Dictionary).is_empty():
		g["puzzle"] = fresh_puzzle(puzzle(guest_id), guest_id)
	return g["puzzle"]


## A new puzzle: photos dealt in a fixed jumble (never already right), or nothing tried yet.
static func fresh_puzzle(p: Dictionary, seed_text: String) -> Dictionary:
	if str(p["type"]) == "sort":
		var ids: Array = []
		for ph in p["photos"]:
			ids.append(str(ph["id"]))
		var right := ids.duplicate()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(seed_text)
		var order := ids.duplicate()
		while order == right:
			for i in range(order.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var t: Variant = order[i]
				order[i] = order[j]
				order[j] = t
		return {"order": order, "checked": [], "checks": 0}
	return {"tried": []}


func sort_swap(guest_id: String, i: int, j: int) -> Dictionary:
	if state_of(guest_id) != "room" or str(puzzle(guest_id)["type"]) != "sort":
		return _no("not_now", "There's nothing to sort.")
	var order: Array = puzzle_state(guest_id)["order"]
	if i < 0 or j < 0 or i >= order.size() or j >= order.size() or i == j:
		return _no("bad", "")
	var t: Variant = order[i]
	order[i] = order[j]
	order[j] = t
	puzzle_state(guest_id)["checked"] = []
	return {"ok": true}


## Checks the photos' order. Right: the guest moves on. Wrong: the photos already in place get a tick.
func sort_check(guest_id: String) -> Dictionary:
	if state_of(guest_id) != "room" or str(puzzle(guest_id)["type"]) != "sort":
		return _no("not_now", "There's nothing to sort.")
	var ps := puzzle_state(guest_id)
	var order: Array = ps["order"]
	var photos: Array = puzzle(guest_id)["photos"]
	var right: Array = []
	var n := 0
	for i in photos.size():
		var ok := str(order[i]) == str(photos[i]["id"])
		right.append(ok)
		if ok:
			n += 1
	ps["checks"] = int(ps["checks"]) + 1
	if n == photos.size():
		_resolve(guest_id)
		return {"ok": true, "correct": true}
	ps["checked"] = right
	var text := "%d of %d in the right place (ticked). Read %s memory again: what happened first?" % [n, photos.size(), _their(guest(guest_id))]
	if n == 0:
		text = "None in the right place yet. Read %s memory again: what happened first?" % _their(guest(guest_id))
	return {"ok": true, "correct": false, "right": right, "text": text}


func _their(g: Dictionary) -> String:
	return "the %s's" % str(g["short"]).trim_prefix("the ") if str(g["short"]).begins_with("the ") else "%s's" % str(g["short"])


## Offers an object for the place puzzle. The right one lets the guest move on; a wrong one says why.
func place_try(guest_id: String, object_id: String) -> Dictionary:
	if state_of(guest_id) != "room" or str(puzzle(guest_id)["type"]) != "place":
		return _no("not_now", "There's nothing to place.")
	var p := puzzle(guest_id)
	var obj: Dictionary = {}
	for o in p["objects"]:
		if str(o["id"]) == object_id:
			obj = o
	if obj.is_empty():
		return _no("unknown", "")
	if object_id == str(p["answer"]):
		_resolve(guest_id)
		return {"ok": true, "correct": true}
	var tried: Array = puzzle_state(guest_id)["tried"]
	if not tried.has(object_id):
		tried.append(object_id)
	return {"ok": true, "correct": false, "text": str(obj.get("no", "Not that one."))}


func _resolve(guest_id: String) -> void:
	var g := gs(guest_id)
	var ch := str(guest(guest_id)["chapter"])
	var was_done := chapter_done(ch)
	g["stayed"] = str(g["room"])   # where they stayed, kept for the journal
	g["state"] = "gone"
	g["room"] = ""
	g["puzzle"] = {}
	s["gratitude"] = int(s["gratitude"]) + int(db["tuning"]["gratitude_per_guest"])
	if not (s["unclaimed"] as Array).has(guest_id) and not (s["keepsakes"] as Array).has(guest_id):
		(s["unclaimed"] as Array).append(guest_id)
	events.append({"type": "moved_on", "guest": guest_id})
	if not was_done and chapter_done(ch):
		events.append({"type": "chapter_done", "chapter": ch})


## Takes the keepsake a guest left behind. Only once, ever (T03).
func claim_keepsake(guest_id: String) -> Dictionary:
	if not (s["unclaimed"] as Array).has(guest_id):
		return _no("none", "There's no keepsake waiting there.")
	(s["unclaimed"] as Array).erase(guest_id)
	(s["keepsakes"] as Array).append(guest_id)
	events.append({"type": "keepsake", "guest": guest_id})
	return {"ok": true, "keepsake": guest(guest_id)["keepsake"]}


# ---- chapters and floors -------------------------------------------------------------------------------------
## Done when every guest of the chapter has actually moved on (T05) - never a counter that could drift.
func chapter_done(chapter_id: String) -> bool:
	var c := chapter(chapter_id)
	if c.is_empty():
		return false
	for gid in c["guests"]:
		if state_of(str(gid)) != "gone":
			return false
	return true


func chapters_done() -> int:
	var n := 0
	for c in chapters():
		if chapter_done(str(c["id"])):
			n += 1
	return n


## The chapter being played: the first one not done (or the last, when all are).
func current_chapter() -> Dictionary:
	for c in chapters():
		if not chapter_done(str(c["id"])):
			return c
	return chapters()[chapters().size() - 1]


func at_peace(chapter_id: String) -> int:
	var n := 0
	for gid in chapter(chapter_id)["guests"]:
		if state_of(str(gid)) == "gone":
			n += 1
	return n


func finished() -> bool:
	return chapters_done() == chapters().size()


## The next floor to restore, or -1. It needs the chapter below it done and enough gratitude.
func next_floor() -> int:
	return floors_open() if floors_open() < floor_count() else -1


func floor_cost(floor: int) -> int:
	return int(chapters()[floor]["cost"])


func can_restore(floor: int) -> Dictionary:
	if floor != next_floor():
		return _no("order", "Floors are restored from the bottom up.")
	if not chapter_done(str(chapters()[floor - 1]["id"])):
		return _no("guests", "Help every guest on the floor below to move on first.")
	if int(s["gratitude"]) < floor_cost(floor):
		return _no("gratitude", "Restoring it takes %d gratitude; you have %d." % [floor_cost(floor), int(s["gratitude"])])
	return {"ok": true}


func restore_floor(floor: int) -> Dictionary:
	var r := can_restore(floor)
	if not bool(r["ok"]):
		return r
	s["gratitude"] = int(s["gratitude"]) - floor_cost(floor)
	s["floors"] = floor + 1
	for gid in chapters()[floor]["guests"]:
		if state_of(str(gid)) == "away":
			gs(str(gid))["state"] = "lobby"
	events.append({"type": "floor_restored", "floor": floor})
	return {"ok": true}


# ---- furniture and the elevator --------------------------------------------------------------------------------
func furniture_def(id: String) -> Dictionary:
	for f in db["hotel"]["furniture"]:
		if str(f["id"]) == id:
			return f
	return {}


func skin_def(id: String) -> Dictionary:
	for k in db["hotel"]["skins"]:
		if str(k["id"]) == id:
			return k
	return {}


func owns(id: String) -> bool:
	return (s["furniture"] as Array).has(id) or (s["skins"] as Array).has(id)


func buy(id: String) -> Dictionary:
	var d := furniture_def(id)
	var list := "furniture"
	if d.is_empty():
		d = skin_def(id)
		list = "skins"
	if d.is_empty():
		return _no("unknown", "")
	if owns(id):
		return _no("owned", "You already have the %s." % str(d["name"]).to_lower())
	if int(s["gratitude"]) < int(d["cost"]):
		return _no("gratitude", "That takes %d gratitude; you have %d." % [int(d["cost"]), int(s["gratitude"])])
	# what the next floor needs is never spent on furniture, so a floor can always be restored
	var keep := reserve()
	if int(s["gratitude"]) - int(d["cost"]) < keep:
		return _no("reserve", "Keep %d gratitude for restoring %s first. You can spend %d now." % [keep, str(chapters()[next_floor()]["name"]).to_lower(), maxi(0, int(s["gratitude"]) - keep)])
	s["gratitude"] = int(s["gratitude"]) - int(d["cost"])
	(s[list] as Array).append(id)
	if list == "skins":
		s["skin"] = id
	events.append({"type": "bought", "id": id})
	return {"ok": true}


## Gratitude set aside for the next floor still to restore (none once every floor is open).
func reserve() -> int:
	var f := next_floor()
	return floor_cost(f) if f >= 0 else 0


func use_skin(id: String) -> Dictionary:
	if not (s["skins"] as Array).has(id):
		return _no("locked", "Buy that elevator first.")
	s["skin"] = id
	return {"ok": true}


# ---- repair ---------------------------------------------------------------------------------------------------
func repair() -> void:
	var fresh := not (typeof(s.get("started")) == TYPE_BOOL and bool(s["started"]))
	s["started"] = true
	s["floors"] = clampi(int(_num(s.get("floors"), 1.0)), 1, floor_count())
	var all: Dictionary = s["guests"] if typeof(s.get("guests")) == TYPE_DICTIONARY else {}
	for k in all.keys():
		if guest(str(k)).is_empty() or typeof(all[k]) != TYPE_DICTIONARY:
			all.erase(k)
	s["guests"] = all
	var taken := {}
	for g in guests():
		var id := str(g["id"])
		if not all.has(id):
			all[id] = {}
		var st: Dictionary = all[id]
		var floor := int(chapter(str(g["chapter"]))["floor"])
		var state := str(st.get("state", ""))
		if not STATES.has(state):
			state = "away"
		# a guest on a floor that isn't open yet is still away; on an open floor, never away
		if floor >= floors_open():
			state = "away"
		elif state == "away":
			state = "lobby"
		var rid := str(st.get("room", "")) if typeof(st.get("room")) == TYPE_STRING else ""
		if state == "room":
			# a room holds one guest, and only one that suits it (T04)
			if not room_open(rid) or taken.has(rid) or not bool(fits(id, rid)["ok"]):
				state = "lobby"
				rid = ""
			else:
				taken[rid] = true
		else:
			rid = ""
		st["state"] = state
		st["room"] = rid
		st["stayed"] = str(st.get("stayed", "")) if typeof(st.get("stayed")) == TYPE_STRING and not room(str(st.get("stayed", ""))).is_empty() else (good_room(id) if state == "gone" else "")
		var tries: Array = []
		if typeof(st.get("tries")) == TYPE_ARRAY:
			for t in st["tries"]:
				if typeof(t) == TYPE_STRING and not room(str(t)).is_empty() and not tries.has(t):
					tries.append(t)
		st["tries"] = tries
		st["hint"] = typeof(st.get("hint")) == TYPE_BOOL and bool(st["hint"])
		st["puzzle"] = _repair_puzzle(id, st.get("puzzle")) if state == "room" else {}
		for k in st.keys():
			if not ["state", "room", "stayed", "tries", "hint", "puzzle"].has(k):
				st.erase(k)
	var ids: Array = []
	for g in guests():
		ids.append(str(g["id"]))
	var kept := _clean(s.get("keepsakes"), ids).filter(func(k: Variant) -> bool: return state_of(str(k)) == "gone")
	s["keepsakes"] = kept
	var unclaimed := _clean(s.get("unclaimed"), ids).filter(func(k: Variant) -> bool: return state_of(str(k)) == "gone" and not kept.has(k))
	# a guest who moved on left a keepsake: it is either claimed or waiting, never lost and never doubled
	for id in ids:
		if state_of(str(id)) == "gone" and not kept.has(id) and not unclaimed.has(id):
			unclaimed.append(id)
	s["unclaimed"] = unclaimed
	s["gratitude"] = clampi(int(_num(s.get("gratitude"), 0.0)), 0, 99999)
	var fids: Array = []
	for f in db["hotel"]["furniture"]:
		fids.append(str(f["id"]))
	s["furniture"] = _clean(s.get("furniture"), fids)
	var kids: Array = []
	for k in db["hotel"]["skins"]:
		kids.append(str(k["id"]))
	var skins := _clean(s.get("skins"), kids)
	if not skins.has("brass"):
		skins.push_front("brass")
	s["skins"] = skins
	s["skin"] = str(s.get("skin", "brass")) if skins.has(s.get("skin", "")) else "brass"
	var chids: Array = []
	for c in chapters():
		chids.append(str(c["id"]))
	s["told"] = _clean(s.get("told"), chids + ["intro", "finale"])
	if fresh:
		s["gratitude"] = 0
	for k in s.keys():
		if not ["started", "floors", "guests", "keepsakes", "unclaimed", "gratitude", "furniture", "skins", "skin", "told"].has(k):
			s.erase(k)


func _repair_puzzle(id: String, v: Variant) -> Dictionary:
	var p := puzzle(id)
	var fresh := fresh_puzzle(p, id)
	if typeof(v) != TYPE_DICTIONARY:
		return fresh
	var d: Dictionary = v
	if str(p["type"]) == "sort":
		var want: Array = (fresh["order"] as Array).duplicate()
		want.sort()
		var got: Array = d.get("order", []) if typeof(d.get("order")) == TYPE_ARRAY else []
		var check := got.duplicate()
		check.sort()
		if check != want:
			return fresh
		var checked: Array = d.get("checked", []) if typeof(d.get("checked")) == TYPE_ARRAY else []
		if checked.size() != got.size() or checked.any(func(c: Variant) -> bool: return typeof(c) != TYPE_BOOL):
			checked = []
		return {"order": got, "checked": checked, "checks": maxi(0, int(_num(d.get("checks"), 0.0)))}
	var oids: Array = []
	for o in p["objects"]:
		if str(o["id"]) != str(p["answer"]):
			oids.append(str(o["id"]))
	return {"tried": _clean(d.get("tried"), oids)}


static func _clean(v: Variant, known: Array) -> Array:
	var out: Array = v if typeof(v) == TYPE_ARRAY else []
	var seen := {}
	for item in out.duplicate():
		if typeof(item) != TYPE_STRING or not known.has(str(item)) or seen.has(str(item)):
			out.erase(item)
		else:
			seen[str(item)] = true
	return out


static func _num(v: Variant, fallback: float) -> float:
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return float(v) if is_finite(float(v)) else fallback
	return fallback


func _no(why: String, text: String) -> Dictionary:
	return {"ok": false, "why": why, "text": text}
