extends "res://tests/test_case.gd"
## Act III, the Roman lines (A3.3): the lines map and its crossings, the
## tribune's clerk, The Works, The Standards, The Wall of the Hungry from the
## Roman side, and Gundo's Way Home.


func _gs(attrs: Dictionary = {}) -> GameState:
	var gs := GameState.new()
	gs.player = CharacterSheet.create("Tester", attrs, ["speech", "sneak", "latin"])
	gs.dice.reseed(7)
	while gs.day() < 232:
		gs.advance(360)
	while gs.hour() != 10:
		gs.advance(60)
	gs.set_flag("alesia_begun")
	gs.set_flag("lines_begun")
	return gs


func _open(gs: GameState, id: String) -> Dictionary:
	var d := Dialogue.load_dialogue(id)
	return {"dlg": d, "page": Dialogue.enter(gs, d, d["entry"])}


func _labels(st: Dictionary) -> String:
	return str(st["page"]["choices"].map(func(c): return str(c["text"])))


func _has(st: Dictionary, sub: String) -> bool:
	for ch in st["page"]["choices"]:
		if str(ch["text"]).find(sub) >= 0:
			return true
	return false


func _pick(gs: GameState, st: Dictionary, sub: String) -> Dictionary:
	for ch in st["page"]["choices"]:
		if str(ch["text"]).find(sub) >= 0:
			st["page"] = Dialogue.choose(gs, st["dlg"], st["page"]["node"], ch["index"])
			return st["page"]
	fail("no choice '%s' in %s" % [sub, _labels(st)])
	return {}


func _good(gs: GameState) -> void:
	for s in ["speech", "sneak", "survival", "barter", "latin", "lore"]:
		gs.player.skill_bonus[s] = 200
	for seed in range(1000):
		var d := Dice.new(seed)
		if d.d100() <= 60 and d.d100() <= 60 and d.d100() <= 60:
			gs.dice.reseed(seed)
			return


func _unlucky(gs: GameState) -> void:
	gs.player.skill_bonus.clear()
	for seed in range(1000):
		if Dice.new(seed).d100() > 95:
			gs.dice.reseed(seed)
			return


func _to_night(gs: GameState) -> void:
	gs.advance(60)
	while not Dialogue.check(gs, "night"):
		gs.advance(60)
	gs.advance(120)


func _with(gs: GameState, uid: String) -> void:
	gs.companions.append({"uid": uid, "template": uid})


func _calendar(gs: GameState) -> void:
	for e in WorldData.due_events(DB.calendar(), gs.day(), gs.flags):
		gs.set_flag("cal_" + String(e["id"]))
		if not Dialogue.all_true(gs, e.get("if", [])):
			continue
		var fl: Dictionary = e.get("flags", {})
		for f in fl:
			gs.set_flag(f, int(fl[f]))
		Dialogue.apply(gs, e.get("fx", []))


func _due(gs: GameState, map_id: String, key: String) -> Array:
	var out: Array = []
	for e in DB.map_def(map_id).get(key, []):
		if Dialogue.all_true(gs, e.get("if", [])):
			out.append(e.get("id", e["dialogue"]))
	return out


func _travels(st: Dictionary) -> String:
	for a in st["page"].get("actions", []):
		if String(a).begins_with("travel"):
			return String(a)
	return ""


# --- The map ----------------------------------------------------------------------

func test_the_road_lands_outside_the_lines_and_the_maps_join() -> void:
	var w := WorldData.load_world()
	for l in w.locations:
		if l["id"] == "alesia":
			eq(l["map"], "alesia_lines")
			eq(l["entry"], "outside")
	var lines := DB.map_def("alesia_lines")
	var walls := DB.map_def("alesia_walls")
	var to_walls := false
	for x in lines["exits"]:
		if x["to"] == "map:alesia_walls":
			to_walls = true
	check(to_walls, "the lines run north into the walls map")
	var to_lines := false
	for x in walls["exits"]:
		if x["to"] == "map:alesia_lines":
			to_lines = x["entry"] == "from_walls"
	check(to_lines, "the walls map's south edge runs into the lines")


func test_the_lines_close_with_the_calendar() -> void:
	var m := MapData.from_def(DB.map_def("alesia_lines"))
	var gap: Vector2i = m.mark_cells("gapR")[0]
	var gs := _gs()
	var cells: Dictionary = {}
	for e in DB.map_def("alesia_lines")["cells_by_flag"]:
		cells[e["mark"]] = e["terrain"]
	eq(cells.get("gapR", ""), "rampart")
	eq(cells.get("traps_k", ""), "stimuli")
	eq(cells.get("traps_l", ""), "lilia")
	check(str(m.terrain_at(gap)).find("rampart") < 0, "the gap is open while they dig")


# --- Crossings --------------------------------------------------------------------

func test_in_by_the_sentry_before_the_cavalry_leaves() -> void:
	var gs := _gs()
	gs.player.silver = 5
	var st := _open(gs, "al_lines_in")
	check(_has(st, "Five silver"), "the sentry can be paid")
	_pick(gs, st, "Five silver")
	eq(_travels(st), "travel alesia_lines start")


func test_in_past_the_picket_and_turned_back() -> void:
	var gs := _gs()
	gs.set_flag("cavalry_out")
	gs.player.silver = 20
	var st := _open(gs, "al_lines_in")
	check(_has(st, "For your fire"), "the picket's face after the cavalry leaves")
	_to_night(gs)
	_unlucky(gs)
	st = _open(gs, "al_lines_in")
	_pick(gs, st, "on your belly")
	eq(_travels(st), "", "failing at the picket only turns you back")
	eq(gs.flag("captured"), 0)


func test_crossing_in_after_the_ring_closes_and_capture() -> void:
	var gs := _gs()
	gs.set_flag("lines_closed")
	gs.player.inventory.add("bread", 2)
	_to_night(gs)
	_unlucky(gs)
	var st := _open(gs, "al_lines_in")
	_pick(gs, st, "feel the ground")
	check(gs.flag("captured") != 0, "caught crossing the closed works")
	eq(gs.flag("gear_alesia_lines"), 1, "gear in the clerk's chest")
	eq(gs.player.inventory.count("bread"), 0)
	gs = _gs()
	gs.set_flag("lines_closed")
	gs.player.inventory.add("lines_pass", 1)
	st = _open(gs, "al_lines_out")
	_pick(gs, st, "Show the tower your pass")
	eq(_travels(st), "travel alesia_lines outside", "a pass walks out by day")


func test_a_deserted_cintillus_waits_outside() -> void:
	var gs := _gs()
	_with(gs, "cintillus")
	gs.set_flag("cint_deserted")
	var st := _open(gs, "al_lines_in")
	check(st["page"].get("actions", []).has("part cintillus"), "he parts at the works")


# --- The clerk and The Works ---------------------------------------------------

func test_the_clerk_hires_an_interpreter_and_starts_the_works() -> void:
	var gs := _gs()
	_good(gs)
	var st := _open(gs, "al_ofellius")
	_pick(gs, st, "Answer him in Latin")
	eq(gs.flag("lines_interpreter"), 1)
	eq(gs.player.inventory.count("lines_pass"), 1)
	eq(gs.quest_stage("works"), "start")


func test_theron_and_the_spade_are_ways_in() -> void:
	var gs := _gs()
	_with(gs, "theron")
	var st := _open(gs, "al_ofellius")
	_pick(gs, st, "his clerk")
	eq(gs.flag("lines_theron"), 1)
	eq(gs.quest_stage("works"), "start")
	gs = _gs()
	var day := gs.day()
	st = _open(gs, "al_ofellius")
	_pick(gs, st, "I'll dig.")
	eq(gs.flag("lines_laborer"), 1)
	eq(gs.day(), day + 1, "a day's digging")
	gs = _gs()
	gs.set_flag("lines_closed")
	st = _open(gs, "al_ofellius")
	check(not _has(st, "I'll dig."), "no new diggers once the ring is closed")


func test_the_clerk_gives_back_a_prisoners_gear() -> void:
	for route in ["Answer him in Latin.", "A trader, robbed", "I'll dig."]:
		var gs := _gs()
		_good(gs)
		gs.set_flag("gear_alesia_lines")
		var st := _open(gs, "al_ofellius")
		_pick(gs, st, route)
		eq(gs.flag("gear_back_lines"), 1, route)
		eq(gs.flag("gear_alesia_lines"), 0, route)
	var c: Dictionary = {}
	for x in DB.map_def("alesia_lines")["containers"]:
		if x["mark"] == "l_chest":
			c = x
	eq(c.get("free_if", ""), "gear_back_lines", "the chest opens once he gives it back")


func test_every_way_to_the_plan_of_the_traps() -> void:
	var routes := [
		["al_nonius", "count the pegs", {"PER": 7, "WIT": 9}, false],
		["al_nonius", "Hold the tally", {}, false],
		["al_nonius", "take the tally", {}, true],
		["al_kallias", "Thirty silver", {}, false],
		["al_kallias", "Draw it twice", {}, false],
	]
	for r in routes:
		var gs := _gs(r[2])
		_good(gs)
		gs.player.attrs["WIT"] = int(r[2].get("WIT", 5))
		gs.player.silver = 30
		gs.set_flag("lines_role")
		gs.set_flag("lines_interpreter")
		gs.set_quest("works", "start")
		if r[3]:
			_to_night(gs)
		var st := _open(gs, r[0])
		if r[0] == "al_kallias":
			_pick(gs, st, "I'd pay for a copy")
		if r[1] == "count the pegs":
			gs.dice.reseed(0)
			gs.player.attrs["WIT"] = 20
		_pick(gs, st, r[1])
		eq(gs.flag("trap_map"), 1, r[1])
		eq(gs.player.inventory.count("trap_map"), 1, r[1])
		eq(gs.quest_stage("works"), "copied", r[1])
	var gs := _gs()
	_with(gs, "theron")
	gs.set_quest("works", "start")
	var st := _open(gs, "al_kallias")
	_pick(gs, st, "I'd pay for a copy")
	_pick(gs, st, "Theron talk to him")
	eq(gs.flag("trap_map"), 1, "Theron in Greek")


func test_stealing_the_tally_gets_the_slave_whipped_or_you_caught() -> void:
	var gs := _gs()
	gs.set_flag("lines_role")
	_to_night(gs)
	_unlucky(gs)
	var st := _open(gs, "al_nonius")
	_pick(gs, st, "take the tally")
	check(gs.flag("captured") != 0, "caught at the table")
	gs = _gs()
	gs.set_flag("trap_map")
	gs.set_flag("works_stolen")
	st = _open(gs, "al_kallias")
	check(String(st["page"]["text"]).find("stripes") >= 0, "the slave paid for it")


func test_the_plan_goes_to_the_king_or_fails_with_the_night() -> void:
	var gs := _gs()
	gs.set_quest("works", "copied")
	gs.player.inventory.add("trap_map", 1)
	var st := _open(gs, "al_vercingetorix")
	_pick(gs, st, "plan of the Roman traps")
	eq(gs.quest_status("works"), "done")
	eq(gs.quest_stage("works"), "done_king")
	eq(gs.player.inventory.count("trap_map"), 0)
	gs = _gs()
	gs.set_quest("works", "copied")
	while gs.day() < 281:
		gs.advance(720)
	_calendar(gs)
	eq(gs.quest_status("works"), "failed")


# --- The Standards ----------------------------------------------------------------

func test_cintillus_sees_his_standards() -> void:
	var gs := _gs()
	_with(gs, "cintillus")
	check(_due(gs, "alesia_lines", "arrive_dialogues").has("standards"), "with Cintillus, the standards scene")
	var st := _open(gs, "al_standards")
	eq(gs.quest_stage("standards"), "start")
	_pick(gs, st, "Or stay dead")
	_pick(gs, st, "stay out of the lines")
	eq(gs.quest_stage("standards"), "done_deserted")
	eq(gs.flag("cint_deserted"), 1)


func test_back_to_the_standards() -> void:
	var gs := _gs()
	_good(gs)
	_with(gs, "cintillus")
	gs.set_quest("standards", "start")
	var st := _open(gs, "al_valgius")
	_pick(gs, st, "good Latin")
	eq(gs.quest_stage("standards"), "done_back")
	eq(gs.flag("cint_standards"), 1)
	check(st["page"].get("actions", []).has("part cintillus"), "he leaves the company for the cohort")


func test_arrested_and_every_way_out() -> void:
	for r in [["Count your dead again", "done_freed"], ["Name it", "done_bought"], ["go through you", "done_fought"]]:
		var gs := _gs()
		_with(gs, "cintillus")
		gs.set_quest("standards", "start")
		gs.player.silver = 100
		var st := _open(gs, "al_valgius")
		_pick(gs, st, "Tell him yourself")
		if r[0] == "Count your dead again":
			_good(gs)
		_pick(gs, st, r[0])
		eq(gs.quest_stage("standards"), r[1], r[0])
		eq(gs.flag("cint_free"), 1, r[0])
	var gs := _gs()
	_with(gs, "cintillus")
	gs.set_quest("standards", "start")
	var st := _open(gs, "al_valgius")
	_pick(gs, st, "Tell him yourself")
	_pick(gs, st, "go through you")
	check(st["page"].get("actions", []).has("fight_all alesia_aux"), "only the cohort fights")
	var cohort: Array = []
	for uid in ["aux_centurion", "auxiliary", "lines_clerk", "eng_slave"]:
		cohort.append(String(DB.npc_template(uid).get("faction", "")))
	eq(cohort, ["alesia_aux", "alesia_aux", "alesia_romans", "lines_slaves"], "the cohort is its own faction")
	eq(gs.flag("lines_wanted"), 1)


func test_a_soldier_again_talks_like_one() -> void:
	var gs := _gs()
	gs.set_flag("cint_joined")
	gs.set_flag("cint_standards")
	var st := _open(gs, "nov_cintillus_after")
	check(String(st["page"]["text"]).find("Third century") >= 0, "Cintillus the soldier")


# --- The Wall of the Hungry ----------------------------------------------------

func test_the_order_comes_to_a_man_with_a_place() -> void:
	var gs := _gs()
	gs.set_flag("mandubii_out")
	check(not _due(gs, "alesia_lines", "quiet_dialogues").has("wall_order"), "not without a place in the lines")
	gs.set_flag("lines_role")
	check(_due(gs, "alesia_lines", "quiet_dialogues").has("wall_order"), "the clerk sends for you")
	check(_due(gs, "alesia_walls", "quiet_dialogues").has("wall_order"), "and on the inner line too")


func test_every_answer_to_the_order() -> void:
	var gs := _gs()
	gs.set_flag("lines_role")
	gs.set_flag("lines_interpreter")
	var st := _open(gs, "al_wall_order")
	_pick(gs, st, "I'll go.")
	eq(gs.quest_stage("wall_hungry"), "done_obeyed")
	gs = _gs()
	gs.player.inventory.add("lines_pass", 1)
	gs.set_flag("lines_role")
	st = _open(gs, "al_wall_order")
	_pick(gs, st, "Get someone else")
	eq(gs.quest_stage("wall_hungry"), "done_refused")
	eq(gs.flag("lines_role"), 0, "no more place in the lines")
	eq(gs.player.inventory.count("lines_pass"), 0)
	gs = _gs()
	_good(gs)
	gs.set_quest("between", "start")
	_to_night(gs)
	st = _open(gs, "al_wall_order")
	_pick(gs, st, "the other way")
	eq(gs.quest_stage("wall_hungry"), "done_out")
	eq(gs.quest_stage("between"), "done_out", "the town's quest closes too")
	eq(gs.flag("between_out"), 20)
	gs = _gs()
	_to_night(gs)
	_unlucky(gs)
	st = _open(gs, "al_wall_order")
	_pick(gs, st, "the other way")
	eq(gs.quest_stage("wall_hungry"), "done_caught")
	check(gs.flag("captured") != 0)


func test_the_bargain_is_cheaper_from_inside_the_army() -> void:
	var gs := _gs()
	gs.set_flag("mandubii_out")
	var st := _open(gs, "al_wall_order")
	_pick(gs, st, "take a few of them for himself")
	eq(gs.flag("wall_bargain"), 1)
	gs.player.silver = 15
	st = _open(gs, "al_centurion")
	_pick(gs, st, "The people on the slope")
	_pick(gs, st, "Fifteen")
	eq(gs.quest_stage("wall_hungry"), "done_sold")
	eq(gs.flag("between_sold_n"), 12)
	eq(gs.player.silver, 0)


# --- Gundo's Way Home ------------------------------------------------------------

func test_gundo_finds_his_cousin() -> void:
	var gs := _gs()
	_with(gs, "gundo")
	gs.set_quest("way_home", "start")
	check(_due(gs, "alesia_lines", "arrive_dialogues").has("gundo_lines"))
	var st := _open(gs, "al_gundo_lines")
	eq(gs.quest_stage("way_home"), "cousin")
	st = _open(gs, "al_hrodmar")
	_pick(gs, st, "Go with him")
	eq(gs.quest_stage("way_home"), "done_rejoined")
	check(st["page"].get("actions", []).has("part gundo"))


func test_gundo_sells_a_friend_he_doesnt_like() -> void:
	var gs := _gs()
	_with(gs, "gundo")
	gs.set_quest("way_home", "start")
	gs.opinion["gundo"] = -15
	_unlucky(gs)
	var st := _open(gs, "al_gundo_lines")
	eq(gs.quest_stage("way_home"), "done_sold")
	_pick(gs, st, "Go quietly")
	check(gs.flag("captured") != 0, "sold for the bounty")


func test_gundo_goes_east_the_hard_way() -> void:
	for r in ["forty silver", "Buy him a horse", "Give him a word"]:
		var gs := _gs()
		_good(gs)
		_with(gs, "gundo")
		gs.set_quest("way_home", "cousin")
		gs.set_flag("alesia_fallen")
		gs.player.silver = 120
		var st := _open(gs, "camp_gundo")
		_pick(gs, st, "road east")
		_pick(gs, st, r)
		eq(gs.quest_stage("way_home"), "done_east", r)
		check(st["page"].get("actions", []).has("leave"), r)


func test_the_lines_quests_end_with_alesia() -> void:
	var gs := _gs()
	gs.set_quest("standards", "start")
	gs.set_quest("wall_hungry", "start")
	while gs.day() < 284:
		gs.advance(720)
	_calendar(gs)
	eq(gs.quest_status("standards"), "failed")
	eq(gs.quest_status("wall_hungry"), "failed")
