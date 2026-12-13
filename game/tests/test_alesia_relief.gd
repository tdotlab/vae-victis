extends "res://tests/test_case.gd"
## Act III, the relief (A3.4): The Summons, the muster below Bibracte, the
## relief camp and The Weak Point, the night assault, the northern camp and
## The Rout, and Empty Bibracte.


func _gs(attrs: Dictionary = {}) -> GameState:
	var gs := GameState.new()
	gs.player = CharacterSheet.create("Tester", attrs, ["speech", "sneak", "latin"])
	gs.dice.reseed(7)
	while gs.day() < 266:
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



func _to_day(gs: GameState, day: int) -> void:
	while gs.day() < day:
		gs.advance(360)
		_calendar(gs)


func _band(gs: GameState) -> void:
	gs.set_flag("band_relief")
	gs.set_flag("folk_band", 4)
	gs.set_flag("folk_dubnacos", 4)


# --- The world --------------------------------------------------------------------

func test_the_world_follows_the_relief() -> void:
	var w := WorldData.load_world()
	var by: Dictionary = {}
	for l in w.locations:
		by[l["id"]] = l.get("map_by_flag", [])
	eq(by["alesia"][1]["flag"], "relief_come")
	eq(by["alesia"][1]["map"], "alesia_relief")
	eq(by["bibracte"].map(func(e): return e["flag"]), ["relief_marched", "relief_gathering"])
	eq(by["bibracte"][1]["map"], "relief_muster")
	for id in ["alesia_relief", "alesia_rea", "relief_muster"]:
		var m := MapData.from_def(DB.map_def(id))
		check(m.mark_cells("start").size() > 0, id + " has a start")
		check(m.mark_cells("world").size() > 0 or id == "alesia_rea", id + " has a road")
	var lines := MapData.from_def(DB.map_def("alesia_lines"))
	for mk in ["ditch_edge", "a_rel", "r_side"]:
		check(lines.mark_cells(mk).size() > 0, "the lines have " + mk)
	var rea := MapData.from_def(DB.map_def("alesia_rea"))
	for mk in ["band1", "band2", "band3", "horse1", "horse2", "horse3", "ford_out", "woods_out", "south"]:
		check(rea.mark_cells(mk).size() > 0, "the northern camp has " + mk)


# --- The Summons ----------------------------------------------------------------

func test_the_king_sends_you_out_with_the_horse() -> void:
	var gs := GameState.new()
	gs.player = CharacterSheet.create("Tester", {}, ["speech"])
	while gs.day() < 240:
		gs.advance(360)
	gs.set_flag("alesia_begun")
	gs.set_flag("al_verc_ok")
	var st := _open(gs, "al_vercingetorix")
	_pick(gs, st, "ride with the summons")
	eq(gs.quest_stage("summons"), "start")
	eq(gs.day(), 245, "out with the horse")
	_pick(gs, st, "Go.")
	eq(_travels(st), "travel world")


func test_every_answer_to_the_summons() -> void:
	var gs := _gs()
	gs.set_flag("cavalry_out")
	check(_due(gs, "brigodunon", "arrive_dialogues").has("summons"), "the envoy is at the hall")
	var st := _open(gs, "br_summons")
	_pick(gs, st, "Send them.")
	eq(gs.quest_stage("summons"), "done_sent")
	eq(gs.flag("folk_band"), 4)
	eq(gs.flag("band_relief"), 1)
	check(not _due(gs, "brigodunon", "arrive_dialogues").has("summons"), "answered")
	gs = _gs()
	gs.set_flag("brig_name_kept")
	st = _open(gs, "br_summons")
	_pick(gs, st, "kept Brigodunon's name")
	eq(gs.quest_stage("summons"), "done_kept")
	eq(gs.flag("band_relief"), 0)
	gs = _gs()
	_good(gs)
	st = _open(gs, "br_summons")
	_pick(gs, st, "Look at this place")
	eq(gs.quest_stage("summons"), "done_kept")
	gs = _gs()
	_unlucky(gs)
	st = _open(gs, "br_summons")
	_pick(gs, st, "Look at this place")
	eq(gs.quest_status("summons"), "active", "a failed plea leaves the summons standing")
	check(not _has(st, "Look at this place"), "only one try")
	gs = _gs()
	gs.player.silver = 80
	st = _open(gs, "br_summons")
	_pick(gs, st, "in silver")
	eq(gs.quest_stage("summons"), "done_paid")
	eq(gs.player.silver, 0)
	gs = _gs()
	gs.set_flag("iron_bought")
	st = _open(gs, "br_summons")
	_pick(gs, st, "The gods' iron")
	eq(gs.flag("brig_iron_relief"), 1)
	gs = _gs()
	st = _open(gs, "br_summons")
	_pick(gs, st, "I'll go.")
	eq(gs.quest_stage("summons"), "done_alone")


func test_the_war_band_goes_to_the_muster_and_the_summons_runs_out() -> void:
	var gs := GameState.new()
	gs.player = CharacterSheet.create("Tester", {}, [])
	while gs.day() < 262:
		gs.advance(360)
	gs.set_flag("folk_band", 3)
	gs.set_flag("folk_dubnacos", 3)
	gs.set_quest("summons", "start")
	_to_day(gs, 266)
	eq(gs.flag("folk_band"), 4, "the war band comes up from the south")
	eq(gs.flag("band_relief"), 1)
	eq(gs.flag("folk_dubnacos"), 4)
	check(gs.flag("relief_gathering") != 0, "the muster is gathering")
	_to_day(gs, 275)
	eq(gs.quest_status("summons"), "failed")
	check(gs.flag("relief_marched") != 0, "the relief has marched")
	_to_day(gs, 285)
	eq(gs.flag("folk_band"), 8, "nobody got them out")
	eq(gs.flag("folk_dubnacos"), 8)


# --- The muster ----------------------------------------------------------------

func test_the_muster_posts_brigodunon_and_marches() -> void:
	var gs := _gs()
	_band(gs)
	gs.set_flag("brig_named_faithless")
	var st := _open(gs, "mu_vercass")
	check(String(st["page"]["text"]).find("faithless") >= 0, "the council's verdict follows you")
	_pick(gs, st, "march with you")
	eq(gs.flag("relief_joined"), 1)
	_pick(gs, st, "March north")
	eq(gs.day(), 278)
	eq(_travels(st), "travel alesia_relief start")
	gs = _gs()
	_band(gs)
	gs.set_flag("brig_name_honored")
	st = _open(gs, "mu_vercass")
	check(String(st["page"]["text"]).find("spoke well") >= 0, "or its praise")
	gs = _gs()
	gs.set_quest("column", "done_exposed")
	st = _open(gs, "mu_eporedorix")
	check(String(st["page"]["text"]).find("Litaviccus") >= 0, "Eporedorix remembers the road")
	gs = _gs()
	gs.set_flag("dan_partner")
	st = _open(gs, "mu_dannotalos")
	check(String(st["page"]["text"]).find("Partner") >= 0, "Dannotalos has plans")


# --- The Weak Point ------------------------------------------------------------

func _wp(gs: GameState) -> Dictionary:
	gs.set_flag("relief_come")
	gs.set_flag("relief_joined")
	var st := _open(gs, "rel_vercass")
	_pick(gs, st, "looking for something")
	eq(gs.quest_stage("weak_point"), "start")
	return st


func test_the_weak_point_from_inside_the_lines() -> void:
	var gs := _gs()
	gs.set_flag("lines_role")
	_band(gs)
	var st := _wp(gs)
	_pick(gs, st, "I dug them")
	eq(gs.quest_stage("weak_point"), "done_spy")
	_pick(gs, st, "by the stream")
	eq(gs.flag("band_placed"), 1)
	gs = _gs()
	_with(gs, "cintillus")
	st = _wp(gs)
	_pick(gs, st, "Cintillus. Tell him")
	eq(gs.quest_stage("weak_point"), "done_spy")


func test_the_weak_point_bought_from_statius() -> void:
	var gs := GameState.new()
	gs.player = CharacterSheet.create("Tester", {}, [])
	while gs.day() < 250:
		gs.advance(360)
	gs.set_flag("statius_met")
	gs.set_flag("deserter_bought")
	_to_day(gs, 256)
	eq(gs.flag("statius_free"), 1, "a bought deserter goes north")
	gs.set_quest("weak_point", "start")
	gs.player.silver = 40
	var st := _open(gs, "rel_statius")
	_pick(gs, st, "how the northern camp lies")
	_pick(gs, st, "Pay him")
	eq(gs.flag("statius_sold"), 1)
	gs.set_flag("relief_joined")
	st = _open(gs, "rel_vercass")
	_pick(gs, st, "A Roman told me")
	eq(gs.quest_stage("weak_point"), "done_bought")
	eq(gs.player.silver, 30, "the ring's worth of silver, with no band to place")


func test_the_weak_point_scouted_by_night_or_caught() -> void:
	var gs := _gs()
	_good(gs)
	var st := _wp(gs)
	check(_has(st, "I'll go round and look"), "by day he says wait")
	_to_night(gs)
	st = _open(gs, "rel_vercass")
	_pick(gs, st, "tonight")
	_pick(gs, st, "without walking into a picket")
	_pick(gs, st, "look at the ditch close")
	eq(gs.quest_stage("weak_point"), "done_scouted")
	eq(gs.flag("wp_close"), 1)
	gs = _gs()
	st = _wp(gs)
	_to_night(gs)
	st = _open(gs, "rel_vercass")
	_pick(gs, st, "tonight")
	gs.player.skill_bonus["survival"] = 200
	gs.dice.reseed(0)
	_pick(gs, st, "without walking into a picket")
	_unlucky(gs)
	_pick(gs, st, "look at the ditch close")
	check(gs.flag("captured") != 0, "a picket takes you into the lines")
	gs = _gs()
	gs.set_quest("weak_point", "start")
	_to_day(gs, 284)
	eq(gs.quest_status("weak_point"), "failed")


func test_the_plan_of_the_traps_goes_to_the_relief() -> void:
	var gs := _gs()
	gs.set_flag("relief_joined")
	gs.set_quest("works", "copied")
	gs.player.inventory.add("trap_map", 1)
	var st := _open(gs, "rel_vercass")
	_pick(gs, st, "plan of the Roman traps")
	eq(gs.quest_stage("works"), "done_relief")
	eq(gs.flag("works_relief"), 1)
	eq(gs.player.inventory.count("trap_map"), 0)


# --- The assaults --------------------------------------------------------------

func test_the_night_assault_from_outside() -> void:
	var gs := _gs()
	gs.set_flag("relief_joined")
	gs.set_flag("night_assault")
	check(not _due(gs, "alesia_relief", "quiet_dialogues").has("assault_call"), "only at night")
	_to_night(gs)
	check(_due(gs, "alesia_relief", "quiet_dialogues").has("assault_call"), "the horns at midnight")
	var st := _open(gs, "rel_assault_call")
	_pick(gs, st, "Go down with them")
	eq(_travels(st), "travel alesia_lines outside")
	check(_due(gs, "alesia_lines", "arrive_dialogues").has("assault"), "the battle starts on the plain")
	var b: Dictionary = DB.map_def("alesia_lines")["battles"]["night_out"]
	eq(b["goal"], "ditch_edge")
	eq(b["after"], "al_assault_after")
	gs.set_flag("night_assault_over")
	check(not _due(gs, "alesia_relief", "quiet_dialogues").has("assault_call"), "one night only")


func test_the_rout_without_brigodunon() -> void:
	var gs := _gs()
	gs.set_flag("relief_joined")
	gs.set_flag("rea_assault")
	check(_due(gs, "alesia_relief", "quiet_dialogues").has("rea_call"), "the column has gone")
	var st := _open(gs, "rel_rea_call")
	_pick(gs, st, "Go after the column")
	eq(_travels(st), "travel alesia_rea start")
	st = _open(gs, "al_rea")
	eq(gs.quest_status("rout"), "", "no rout quest without the band")
	eq(_travels(st), "travel alesia_relief start")


func test_every_way_out_of_the_rout() -> void:
	var routes := [
		["into the woods", "done_woods", 7, true],
		["give them up to him in Latin", "done_surrendered", 8, true],
		["Run.", "done_alone", 8, false],
	]
	for r in routes:
		var gs := _gs()
		_band(gs)
		if r[3]:
			_good(gs)
		var st := _open(gs, "al_rea")
		eq(gs.quest_stage("rout"), "start")
		_pick(gs, st, r[0])
		eq(gs.quest_stage("rout"), r[1], r[0])
		eq(gs.flag("folk_band"), r[2], r[0])
		eq(gs.flag("folk_dubnacos"), r[2], r[0])
	var gs := _gs()
	_band(gs)
	_unlucky(gs)
	var st := _open(gs, "al_rea")
	_pick(gs, st, "into the woods")
	eq(gs.quest_status("rout"), "failed")
	eq(gs.flag("folk_band"), 8)


func test_the_ford_and_gundos_cousin() -> void:
	var gs := _gs()
	_band(gs)
	var st := _open(gs, "al_rea")
	_pick(gs, st, "hold the bank")
	check(st["page"].get("actions", []).has("battle ford"), "the long ford fight")
	gs = _gs()
	_band(gs)
	gs.set_flag("band_placed")
	st = _open(gs, "al_rea")
	_pick(gs, st, "hold the bank")
	check(st["page"].get("actions", []).has("battle ford_near"), "a shorter fight from the left")
	st = _open(gs, "al_rea_after")
	eq(gs.quest_stage("rout"), "done_ford")
	eq(gs.flag("folk_band"), 7)
	var bat: Dictionary = DB.map_def("alesia_rea")["battles"]
	check(int(bat["ford_near"]["turns"]) < int(bat["ford"]["turns"]), "the placing matters")
	gs = _gs()
	_with(gs, "gundo")
	gs.set_quest("way_home", "cousin")
	gs.set_flag("relief_come")
	st = _open(gs, "camp_gundo")
	_pick(gs, st, "Hrodmar's horse")
	_pick(gs, st, "Ride with the relief")
	eq(gs.quest_stage("way_home"), "relief")
	_band(gs)
	st = _open(gs, "al_rea")
	_pick(gs, st, "your cousin's riders")
	eq(gs.quest_stage("rout"), "done_gundo")
	eq(gs.quest_stage("way_home"), "done_rejoined")
	eq(gs.flag("folk_band"), 7)
	check(st["page"].get("actions", []).has("part gundo"), "Gundo goes to his cousin")


# --- Empty Bibracte ------------------------------------------------------------

func test_children_freed_in_act_two_are_home() -> void:
	var gs := GameState.new()
	gs.player = CharacterSheet.create("Tester", {}, [])
	while gs.day() < 228:
		gs.advance(360)
	gs.set_flag("children_freed")
	_to_day(gs, 231)
	eq(gs.flag("folk_eponina"), 6)
	eq(gs.flag("folk_iccios"), 6)
	eq(gs.flag("bib_held_any"), 0)
	gs = GameState.new()
	gs.player = CharacterSheet.create("Tester", {}, [])
	while gs.day() < 228:
		gs.advance(360)
	gs.set_flag("epo_out")
	_to_day(gs, 231)
	eq(gs.flag("folk_eponina"), 0)
	eq(gs.flag("folk_iccios"), 5)
	eq(gs.flag("bib_held_any"), 1)


func _held(gs: GameState) -> void:
	gs.set_flag("act2_over")
	gs.set_flag("bib_held_any")
	gs.set_flag("folk_eponina", 5)
	gs.set_flag("folk_iccios", 5)
	gs.set_flag("folk_ateula", 5)
	check(_due(gs, "bibracte_upper", "arrive_dialogues").has("empty"), "the empty town")
	_open(gs, "bib_empty")
	eq(gs.quest_stage("empty_house"), "start")


func test_every_way_into_the_empty_house() -> void:
	var gs := _gs()
	_held(gs)
	_good(gs)
	var st := _open(gs, "bib_oldguard")
	_pick(gs, st, "Let them go home")
	eq(gs.quest_stage("empty_house"), "done_talked")
	eq(gs.flag("folk_eponina"), 7)
	eq(gs.flag("folk_ateula"), 7)
	eq(gs.flag("children_freed"), 1)
	gs = _gs()
	_held(gs)
	gs.player.silver = 40
	st = _open(gs, "bib_oldguard")
	_pick(gs, st, "Give him this")
	eq(gs.quest_stage("empty_house"), "done_ransom")
	eq(gs.player.silver, 0)
	gs = _gs()
	_held(gs)
	gs.set_flag("ateula_stays")
	gs.set_flag("ateula_panel")
	_to_night(gs)
	st = _open(gs, "bib_backwall")
	_pick(gs, st, "Ease the new panel out")
	eq(gs.quest_stage("empty_house"), "done_night")
	eq(gs.flag("folk_iccios"), 7)
	eq(gs.flag("folk_ateula"), 5, "Ateula stays with her rolls")
	gs = _gs()
	_held(gs)
	_to_day(gs, 275)
	eq(gs.quest_status("empty_house"), "failed")
