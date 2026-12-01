class_name Escort
extends RefCounted
## People walking with the player who are too many to be actors on a map:
## the sixty out of the Pens. Pure rules, no scene.
##
## An escort is a count, a destination (a world location id) and the time it
## has spent on the road. It starts from dialogue (`~ escort <key> <location>`,
## the count read from the flag <key>_out). Every full day of walking on the
## world map, the player rolls Survival: a failed roll loses a few to riders,
## to catchers or to the woods; a trail broken at the start (the flag
## <key>_easy, e.g. the boats across the river) makes the roll easier and the
## losses smaller. Entering the destination delivers whoever is left. If the
## player spends too long getting there, the people give up on them and
## scatter, and most of them are caught again.
##
## State is GameState.escort = {key, to, n, lost, start, hours}. Flags it sets
## for content: <key>_escort while on the road; on arrival <key>_saved (how
## many arrived), <key>_lost and <key>_at_<location>; on scattering
## <key>_scattered, with <key>_saved the few who got away; <key>_done
## whenever it ends. All text comes from
## data/escort.json, one block per key.

## Days on the road before the people scatter.
const MAX_DAYS := 24
## Survival bonus when the trail was broken at the start.
const EASY_BONUS := 25


static func active(gs: GameState) -> bool:
	return not gs.escort.is_empty()


static func text(key: String, what: String) -> String:
	var all = DB.load_json("escort.json")
	if all == null:
		return ""
	return String(all.get(key, {}).get(what, all.get("default", {}).get(what, "")))


## One line for the world map's side panel: who is walking with you, and
## where to. Empty when nobody is.
static func panel_line(gs: GameState, world: WorldData) -> String:
	if not active(gs):
		return ""
	var t := text(String(gs.escort["key"]), "panel")
	if t == "":
		return ""
	var dest: String = String(gs.escort["to"])
	for l in world.locations:
		if l["id"] == dest:
			dest = l["name"]
	return t % [int(gs.escort["n"]), dest]


## Starts an escort of the people counted in <key>_out toward location `to`.
static func start(gs: GameState, key: String, to: String) -> Array:
	var n := gs.flag(key + "_out")
	if n <= 0:
		return []
	gs.escort = {"key": key, "to": to, "n": n, "lost": 0, "start": gs.day(), "hours": 0.0}
	gs.set_flag(key + "_escort")
	var t := text(key, "start")
	return [[t % n if t.find("%d") >= 0 else t, "info"]] if t != "" else []


## Called for each stretch of road the player walks. Rolls one day's losses
## for every full 24 hours on the road; scatters the escort once it has taken
## too long.
static func walk(gs: GameState, hours: float) -> Array:
	if not active(gs):
		return []
	var out: Array = []
	var e := gs.escort
	e["hours"] = float(e.get("hours", 0.0)) + hours
	while float(e["hours"]) >= 24.0 and active(gs):
		e["hours"] = float(e["hours"]) - 24.0
		out.append_array(_road_day(gs))
	if active(gs) and gs.day() - int(e["start"]) > MAX_DAYS:
		out.append_array(scatter(gs))
	return out


static func _road_day(gs: GameState) -> Array:
	var e := gs.escort
	var key: String = e["key"]
	var easy := gs.flag(key + "_easy") != 0
	var chance := gs.player.skill("survival") + (EASY_BONUS if easy else 0)
	if gs.dice.chance(clampi(chance, 10, 95)):
		return []
	var lost := gs.dice.range_i(1, 3) if easy else gs.dice.range_i(2, 5)
	lost = mini(lost, int(e["n"]))
	e["n"] = int(e["n"]) - lost
	e["lost"] = int(e["lost"]) + lost
	if int(e["n"]) <= 0:
		return _end(gs, "lost_all", false)
	var t := text(key, "lost")
	return [[t % [lost, int(e["n"])], "bad"]] if t != "" else []


## Delivers the escort if `loc` is where it was going. Returns messages.
static func arrive(gs: GameState, loc: String) -> Array:
	if not active(gs) or String(gs.escort["to"]) != loc:
		return []
	var key: String = gs.escort["key"]
	gs.set_flag(key + "_at_" + loc)
	return _end(gs, "arrive", true)


## The people give up and go their own ways; about a third get clear.
static func scatter(gs: GameState) -> Array:
	if not active(gs):
		return []
	gs.escort["lost"] = int(gs.escort["lost"]) + int(gs.escort["n"]) - int(gs.escort["n"]) / 3
	gs.escort["n"] = int(gs.escort["n"]) / 3
	gs.set_flag(String(gs.escort["key"]) + "_scattered")
	return _end(gs, "scatter", false)


static func _end(gs: GameState, what: String, good: bool) -> Array:
	var key: String = gs.escort["key"]
	var n := int(gs.escort["n"])
	gs.set_flag(key + "_saved", n)
	gs.set_flag(key + "_lost", int(gs.escort["lost"]))
	gs.set_flag(key + "_done")
	gs.flags.erase(key + "_escort")
	gs.escort = {}
	var out: Array = []
	var q = _quests(key).get(what, [])
	if q is Array and q.size() >= 2:
		var status: String = q[2] if q.size() > 2 else "active"
		gs.set_quest(q[0], q[1], status)
		var stage_text: String = DB.quest(q[0]).get("stages", {}).get(q[1], "")
		if stage_text != "":
			gs.quest_log.append({"day": gs.day(), "quest": q[0], "text": stage_text})
	var t := text(key, what)
	if t != "":
		out.append([t % n if t.find("%d") >= 0 else t, "good" if good else "bad"])
	return out


## Quest stages an escort's end sets, from escort.json: {"quests": {"scatter":
## [quest, stage, status], "lost_all": [...]}}. Arrival is left to the
## destination's own scene.
static func _quests(key: String) -> Dictionary:
	var all = DB.load_json("escort.json")
	if all == null:
		return {}
	return all.get(key, {}).get("quests", {})
