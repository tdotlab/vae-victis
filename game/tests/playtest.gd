extends SceneTree
## Bot playtest. Not a test (the runner only picks up test_*.gd): run it with
##   tools/playtest.sh [--runs=N] [--only=<dialogue id substring>]
## For every dialogue it random-walks the choices as three builds (fighter,
## talker, sneak) from randomized world states (random flags, items, quests,
## day, hour, silver, companions), and reports:
##   script errors      engine errors raised while a dialogue ran
##   hidden dead ends   a node with choices in its source where none were
##                      visible, so the talk silently closes
##   loops              a walk that never ended in 80 steps
##   unreached nodes   nodes no walk visited (by design, or a missing way in)
##   quest stages      every stage of every quest, whether any walk reached it

class ErrorCounter extends Logger:
	var last: Array = []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _e: bool, error_type: int, _b: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		last.append("%s (%s:%d %s)" % [rationale if rationale != "" else code, file.get_file(), line, function])
	func _log_message(_m: String, _e: bool) -> void:
		pass


const BUILDS := {
	"fighter": {"attrs": {"STR": 8, "END": 8, "AGI": 6, "PER": 5, "WIT": 4, "PRE": 4, "FOR": 5}, "tags": ["blades", "shield", "brawling"]},
	"talker": {"attrs": {"STR": 4, "END": 5, "AGI": 5, "PER": 6, "WIT": 8, "PRE": 9, "FOR": 5}, "tags": ["speech", "barter", "lore"]},
	"sneak": {"attrs": {"STR": 4, "END": 5, "AGI": 9, "PER": 8, "WIT": 6, "PRE": 4, "FOR": 4}, "tags": ["sneak", "locks", "steal"]},
}

var errors := ErrorCounter.new()
var rng := RandomNumberGenerator.new()
var flag_names: Array = []
var item_ids: Array = []
var quest_ids: Array = []
var companion_ids: Array = []
var problems: Dictionary = {}     # kind -> {key: count}
var visited: Dictionary = {}      # dialogue id -> {node: true}
var stages: Dictionary = {}       # "quest=stage" -> true
var sample: Dictionary = {}       # problem key -> a short trace


func _initialize() -> void:
	OS.add_logger(errors)
	var runs := 150
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			runs = int(a.substr(7))
		if a.begins_with("--only="):
			only = a.substr(7)
	rng.seed = 52
	var ids: Array = []
	var d := DirAccess.open("res://data/dialogue")
	for f in d.get_files():
		if f.ends_with(".dlg"):
			ids.append(f.get_basename())
	ids.sort()
	_gather(ids)
	var n := 0
	for id in ids:
		if only != "" and not String(id).contains(only):
			continue
		var dlg := Dialogue.load_dialogue(id)
		if dlg.is_empty():
			continue
		visited[id] = {}
		var nodes: Array = dlg["nodes"].keys()
		for node in nodes:
			for bname in BUILDS:
				for r in range(runs):
					_walk(id, dlg, bname, node)
					n += 1
	_report(ids, n, only)
	quit()


func _gather(ids: Array) -> void:
	var fl := {}
	var rx := RegEx.new()
	rx.compile("(?:flag|set|clear|add|stamp)\\s+!?([a-z_][a-z0-9_]*)")
	for id in ids:
		var txt := FileAccess.get_file_as_string("res://data/dialogue/%s.dlg" % id)
		for m in rx.search_all(txt):
			var w := m.get_string(1)
			if w not in ["flag", "set", "clear", "add", "stamp", "item", "quest", "silver", "honor", "renown"]:
				fl[w] = true
	for f in ["res://data/story.json", "res://data/calendar.json"]:
		var txt := FileAccess.get_file_as_string(f)
		for m in rx.search_all(txt):
			fl[m.get_string(1)] = true
	flag_names = fl.keys()
	item_ids = DB.items().keys()
	quest_ids = DB.quests().keys()
	for t in ["theron", "bitugenos", "cintillus", "gundo", "keeper_dog", "auxiliary"]:
		if not DB.npc_template(t).is_empty():
			companion_ids.append(t)


func _state(bname: String) -> GameState:
	var gs := GameState.new()
	var b: Dictionary = BUILDS[bname]
	gs.player = CharacterSheet.create("Bot", b["attrs"], b["tags"])
	gs.dice.reseed(rng.randi())
	var day := rng.randi_range(100, 235)
	gs.advance(day * 1440 + rng.randi_range(6, 22) * 60)
	gs.player.silver = rng.randi_range(0, 400)
	var p := rng.randf_range(0.05, 0.5)
	for f in flag_names:
		if rng.randf() < p:
			gs.set_flag(f, rng.randi_range(1, 3))
	for i in item_ids:
		if rng.randf() < 0.12:
			gs.player.inventory.add(i, 1)
	for q in quest_ids:
		var r := rng.randf()
		if r < 0.3:
			var st: Array = DB.quest(q).get("stages", {}).keys()
			if not st.is_empty():
				var s: String = st[rng.randi() % st.size()]
				gs.set_quest(q, s, "active")
	for c in companion_ids:
		if rng.randf() < 0.15 and gs.companions.size() < 2:
			gs.companions.append({"uid": c, "template": c})
	return gs


func _walk(id: String, dlg: Dictionary, bname: String, from: String) -> void:
	var gs := _state(bname)
	var start := errors.last.size()
	var init := {}
	for q in gs.quests:
		init[q] = String(gs.quests[q]["stage"])
	var page := Dialogue.enter(gs, dlg, from)
	var trace: Array = [from]
	_mark(gs, dlg, id, from)
	var steps := 0
	while true:
		visited[id][page["node"]] = true
		_stages(gs, init)
		if errors.last.size() > start:
			_note("script error", "%s: %s" % [id, errors.last[start]], trace)
			return
		_mark(gs, dlg, id, page["node"])
		if _dead_end(gs, dlg, page):
			_note("hidden dead end", "%s:%s" % [id, page["node"]], trace)
		var txt := String(page["text"])
		if txt.find("{") >= 0 or txt.find("}") >= 0:
			_note("unfilled token", "%s:%s" % [id, page["node"]], trace)
		if page["end"] or page["choices"].is_empty():
			return
		steps += 1
		if steps > 80:
			_note("loop", id, trace)
			return
		var ch: Dictionary = page["choices"][rng.randi() % page["choices"].size()]
		trace.append(String(ch["text"]).left(30))
		var op: Dictionary = dlg["nodes"][page["node"]][ch["index"]]
		page = Dialogue.choose(gs, dlg, page["node"], ch["index"])
		_mark(gs, dlg, id, String(op["fail"]) if page.get("rolled", "") == "failure" else String(op["to"]))
		trace.append(page["node"])


## A node whose source has choices but where none showed: the talk closes
## with no way out the player chose.
func _dead_end(gs: GameState, dlg: Dictionary, page: Dictionary) -> bool:
	if not page["choices"].is_empty() or page["node"] == "END":
		return false
	if not page["actions"].is_empty():
		return false
	var has_choice := false
	for op in dlg["nodes"].get(page["node"], []):
		if op["t"] == "jump" and Dialogue.all_true(gs, op["cond"]):
			return false   # redirected on (possibly to END)
		if op["t"] == "choice":
			has_choice = true
	return has_choice


## Marks the node and any node a redirect passes through on the way to it.
## Approximate (conditions are read after the node's effects ran).
func _mark(gs: GameState, dlg: Dictionary, id: String, nid: String) -> void:
	var seen := 0
	while seen < 20 and dlg["nodes"].has(nid):
		seen += 1
		visited[id][nid] = true
		var nxt := ""
		for op in dlg["nodes"][nid]:
			if op["t"] == "jump" and Dialogue.all_true(gs, op["cond"]):
				nxt = op["to"]
				break
		if nxt == "":
			return
		nid = nxt


func _stages(gs: GameState, init: Dictionary) -> void:
	for q in gs.quests:
		if init.get(q, "") == String(gs.quests[q]["stage"]):
			continue
		stages["%s=%s" % [q, gs.quests[q]["stage"]]] = true


func _note(kind: String, key: String, trace: Array) -> void:
	if not problems.has(kind):
		problems[kind] = {}
	problems[kind][key] = int(problems[kind].get(key, 0)) + 1
	if not sample.has(kind + key):
		sample[kind + key] = " > ".join(trace.slice(0, 14))


func _report(ids: Array, n: int, only: String) -> void:
	print("PLAYTEST: %d walks over %d dialogues" % [n, visited.size()])
	for kind in ["script error", "hidden dead end", "loop", "unfilled token"]:
		var d: Dictionary = problems.get(kind, {})
		print("\n== %s: %d distinct" % [kind, d.size()])
		var keys := d.keys()
		keys.sort()
		for k in keys:
			print("  %s  x%d\n      %s" % [k, d[k], sample.get(kind + k, "")])
	if only != "":
		return
	print("\n== unreached nodes")
	for id in visited:
		var dlg := Dialogue.load_dialogue(id)
		var miss: Array = []
		for node in dlg["nodes"]:
			if not visited[id].has(node):
				miss.append(node)
		if not miss.is_empty():
			miss.sort()
			print("  %s: %s" % [id, ", ".join(miss)])
	print("\n== quest stages never reached by any walk")
	var qs := DB.quests()
	var qk := qs.keys()
	qk.sort()
	for q in qk:
		var miss: Array = []
		for s in qs[q].get("stages", {}):
			if not stages.has("%s=%s" % [q, s]):
				miss.append(s)
		if not miss.is_empty():
			print("  %s: %s" % [q, ", ".join(miss)])
