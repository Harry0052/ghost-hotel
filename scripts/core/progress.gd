class_name Progress
extends RefCounted
## SaveV1: what Ghost Hotel keeps between sessions - the floors restored, where
## every guest is (away, waiting in the lobby, staying in a room, or moved on)
## with their half-done memory puzzle (blueprint T02), the keepsakes claimed
## and still waiting (T03), gratitude, furniture and the elevator skin.

const SAVE_VERSION := 1

const DEFAULTS := {
	"settings": {},
	# empty on purpose: the save store keeps an empty-default dictionary whole, and Hotel.repair()
	# checks every field of it (a listed key here would make the store drop every unlisted one)
	"hotel": {},
}


static func sanitize(d: Dictionary) -> void:
	if typeof(d.get("hotel")) != TYPE_DICTIONARY:
		d["hotel"] = (DEFAULTS["hotel"] as Dictionary).duplicate(true)
	var h := Hotel.new(GameData.db(), d["hotel"])
	if typeof(d.get("completed_level_ids")) == TYPE_ARRAY:
		for c in h.chapters():
			if h.chapter_done(str(c["id"])) and not (d["completed_level_ids"] as Array).has(str(c["id"])):
				(d["completed_level_ids"] as Array).append(str(c["id"]))
	if typeof(d.get("unlocked_content_ids")) == TYPE_ARRAY:
		for k in h.s["keepsakes"]:
			if not (d["unlocked_content_ids"] as Array).has(str(k)):
				(d["unlocked_content_ids"] as Array).append(str(k))


static func hotel(d: Dictionary) -> Hotel:
	return Hotel.new(GameData.db(), d["hotel"])


static func has_played(d: Dictionary) -> bool:
	var h := hotel(d)
	if h.floors_open() > 1 or not (h.s["keepsakes"] as Array).is_empty() or not (h.s["unclaimed"] as Array).is_empty():
		return true
	for g in h.guests():
		var st: Dictionary = h.gs(str(g["id"]))
		if str(st["state"]) == "room" or not (st["tries"] as Array).is_empty():
			return true
	return false
