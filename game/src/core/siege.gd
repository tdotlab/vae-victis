class_name Siege
extends RefCounted
## Act III's siege rules, pure: hunger inside the town, capture (the player's
## gear goes into someone else's chest), Caesar's traps and ditches, and
## Brigodunon's people (who is where). The screens call these and show what
## they return.



# --- Hunger -------------------------------------------------------------------

## Settles the days since the last check. On a hungry map (its def's
## "hunger_if" conditions hold) each day costs one meal from the pack, or a
## point of hunger (max HP); anywhere else each day takes a point of hunger
## back. Returns messages [[text, kind]].
static func hunger_tick(gs: GameState, hungry_here: bool) -> Array:
	var out: Array = []
	var last := gs.flag("hunger_day")
	var today := gs.day()
	if last == 0 or last > today:
		gs.set_flag("hunger_day", today)
		return out
	var p := gs.player
	for d in range(today - last):
		if hungry_here:
			var ate := ""
			for id in p.inventory.ids():
				if DB.item(id).get("food", false):
					p.inventory.remove(id, 1)
					ate = id
					break
			if ate != "":
				out.append([_t("ate", "You eat the last of your %s, slowly.") % DB.item_name_lc(ate), "info"])
			else:
				p.hunger += 1
				p.hp = mini(p.hp, p.max_hp())
				out.append([_t("hungry", "There is nothing to eat. You are weaker for it."), "bad"])
		elif p.hunger > 0:
			p.hunger -= 1
	gs.set_flag("hunger_day", today)
	return out


static func _t(key: String, fallback: String) -> String:
	return String(DB.story().get("siege_text", {}).get(key, fallback))


# --- Capture --------------------------------------------------------------------

## Takes everything the player carries and wears, and their silver, and puts
## it in a chest (a container `mark` on map `to_map`, which the map's def must
## declare, locked). Sets captured to the day.
static func strip(gs: GameState, to_map: String, mark: String) -> void:
	var p := gs.player
	for slot in CharacterSheet.SLOTS:
		p.unequip(slot)
	if not gs.map_states.has(to_map):
		gs.map_states[to_map] = {}
	var ms: Dictionary = gs.map_states[to_map]
	if not ms.has("containers"):
		ms["containers"] = {}
	var st: Dictionary = ms["containers"].get(mark, {"items": [], "silver": 0, "unlocked": false})
	var inv := Inventory.from_array(st.get("items", []))
	inv.merge(p.inventory)
	st["items"] = inv.to_array()
	st["silver"] = int(st.get("silver", 0)) + p.silver
	st["unlocked"] = false
	ms["containers"][mark] = st
	p.inventory.clear()
	p.silver = 0
	gs.set_flag("captured", gs.day())
	gs.set_flag("gear_" + to_map, 1)


# --- Traps and ditches -------------------------------------------------------------

## True if the terrain is one of Caesar's traps.
static func is_trap(tid: String) -> bool:
	return DB.terrain().get(tid, {}).has("trap")


## A trap the player can see: with the engineers' trap map, every trap on
## the lines; otherwise the ones noticed.
static func trap_seen(gs: GameState, map_id: String, c: Vector2i) -> bool:
	if gs.flag("trap_map") != 0:
		return true
	return gs.map_states.get(map_id, {}).get("seen_traps", {}).has(_key(c))


static func mark_seen(gs: GameState, map_id: String, c: Vector2i) -> void:
	if not gs.map_states.has(map_id):
		gs.map_states[map_id] = {}
	var seen: Dictionary = gs.map_states[map_id].get("seen_traps", {})
	seen[_key(c)] = 1
	gs.map_states[map_id]["seen_traps"] = seen


## Chance to notice a hidden trap within two hexes: Perception and Traps.
static func notice_chance(sheet: CharacterSheet) -> int:
	return clampi(sheet.attr("PER") * 6 + sheet.skill("traps") / 2 - 10, 5, 90)


## Walking into a trap: a hidden one wounds and stops the walker; a seen one
## is stepped round. Returns damage done (0 if none).
static func trap_damage(gs: GameState, tid: String, seen: bool) -> int:
	if seen or not is_trap(tid):
		return 0
	var r: Array = DB.terrain()[tid]["trap"].get("damage", [2, 6])
	return gs.dice.range_i(int(r[0]), int(r[1]))


## The terrain a filler (an item) turns this cell into, or "" if none.
static func fill_to(tid: String, gs: GameState) -> String:
	var t: Dictionary = DB.terrain().get(tid, {})
	if not t.has("fill"):
		return ""
	if gs.player.inventory.count(String(t["fill"]["item"])) <= 0:
		return ""
	return String(t["fill"]["to"])


## Cells a map has had changed (filled ditches), "x,y" -> terrain.
static func changed_cells(gs: GameState, map_id: String) -> Dictionary:
	return gs.map_states.get(map_id, {}).get("cells", {})


static func change_cell(gs: GameState, map_id: String, c: Vector2i, tid: String) -> void:
	if not gs.map_states.has(map_id):
		gs.map_states[map_id] = {}
	var cells: Dictionary = gs.map_states[map_id].get("cells", {})
	cells[_key(c)] = tid
	gs.map_states[map_id]["cells"] = cells


static func _key(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


static func from_key(k: String) -> Vector2i:
	var p := k.split(",")
	return Vector2i(int(p[0]), int(p[1]))


# --- Brigodunon's people ------------------------------------------------------------

## Lines for the journal: each person (data/folk.json) whose flag is set, with
## the words for where they are. [[name, state words]].
static func folk_lines(gs: GameState) -> Array:
	var d: Dictionary = DB.load_json("folk.json")
	var out: Array = []
	for p in d.get("people", []):
		var v := gs.flag("folk_" + String(p["id"]))
		if v == 0:
			continue
		out.append([Dialogue.fill(gs, String(p["name"])), String(d.get("states", {}).get(str(v), "?"))])
	return out


## The number of Brigodunon's people in a state (folk.json "states"), counting
## each person's "count".
static func folk_count(gs: GameState, state: int) -> int:
	var n := 0
	for p in DB.load_json("folk.json").get("people", []):
		if gs.flag("folk_" + String(p["id"])) == state:
			n += int(p.get("count", 1))
	return n
