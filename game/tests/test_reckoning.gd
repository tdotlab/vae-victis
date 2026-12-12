extends TestCase
## A2.7, "The reckoning": the night Noviodunum falls and its burned map,
## Bibracte after day 196 (the Children of Gaul, the Bard's Disgrace, the
## rider who wants the pay chest back), the council of all Gaul, and the end
## of Act II. Played through the real dialogue files.


func _gs(day := 196) -> GameState:
	var gs := GameState.new()
	gs.player = CharacterSheet.create("Tester", {}, ["speech", "blades", "sneak"])
	gs.dice.reseed(7)
	_to_day(gs, day)
	return gs


func _to_day(gs: GameState, day: int) -> void:
	while gs.day() < day:
		gs.advance(360)
	if gs.hour() < 10:
		gs.advance((10 - gs.hour()) * 60)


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


func _actions(st: Dictionary) -> Array:
	return st["page"]["actions"]


## Reseeds so the next percentile roll comes up low (every roll succeeds) or
## high (every roll fails).
func _lucky(gs: GameState) -> void:
	for seed in range(1000):
		if Dice.new(seed).d100() <= 5:
			gs.dice.reseed(seed)
			return


func _unlucky(gs: GameState) -> void:
	for seed in range(1000):
		if Dice.new(seed).d100() > 95:
			gs.dice.reseed(seed)
			return


func _q(gs: GameState, cond: String) -> bool:
	return Dialogue.check(gs, cond)


func _present(gs: GameState, map_id: String) -> Array:
	var out: Array = []
	for a in DB.map_def(map_id)["actors"]:
		var ok := true
		var iff = a.get("if_flag", [])
		for f in (iff if iff is Array else [iff]):
			ok = ok and gs.flag(String(f)) != 0
		var unl = a.get("unless_flag", [])
		for f in (unl if unl is Array else [unl]):
			ok = ok and gs.flag(String(f)) == 0
		if ok:
			out.append("%s@%s" % [a["uid"], a["mark"]])
	return out


func _uids(gs: GameState, map_id: String) -> Array:
	return _present(gs, map_id).map(func(s): return String(s).get_slice("@", 0))


func _to_night(gs: GameState) -> void:
	gs.advance(60)
	while not _q(gs, "night"):
		gs.advance(60)
	gs.advance(120)


# --- The act end ----------------------------------------------------------------

func test_the_act_ends_once_at_alesia() -> void:
	var gs := _gs()
	check(LocalMap.act_end_due(gs).is_empty(), "nothing ends before Alesia")
	gs.set_flag("act2_over")
	var e := LocalMap.act_end_due(gs)
	eq(String(e.get("dialogue", "")), "act2_end")
	gs.set_flag("actend_act2")
	check(LocalMap.act_end_due(gs).is_empty(), "each act ends once")


func test_the_act_two_end_settles_and_shows_slides() -> void:
	var gs := _gs(230)
	gs.set_quest("children", "start")
	gs.set_quest("council", "start")
	gs.set_flag("aedui_defected")
	var st := _open(gs, "act2_end")
	eq(gs.quest_status("children"), "failed")
	eq(gs.quest_status("council"), "failed")
	check(gs.flag("act2_done") == 1)
	check(_actions(st).has("ending endings/act2.json"), "the slides open")
	var pages := Endings.pages(gs, "endings/act2.json")
	check(pages.size() >= 4, "several slides: %d" % pages.size())
	var text := str(pages.map(func(p): return p["text"]))
	check(text.find("still in the hostage house") >= 0, "the children's fate is told")
	check(text.find("{") < 0, "tokens are filled")


# --- The fall ---------------------------------------------------------------------

func test_noviodunum_falls_on_its_day() -> void:
	var d: Dictionary = DB.map_def("noviodunum")["deadline"]
	eq(int(d["day"]), 196)
	eq(String(d["dialogue"]), "nov_fall")
	var loc: Dictionary = {}
	for l in DB.world()["locations"]:
		if l["id"] == "noviodunum":
			loc = l
	eq(WorldData.map_entry(loc, {})["map"], "noviodunum")
	eq(WorldData.map_entry(loc, {"aedui_defected": 1})["map"], "noviodunum_burned")


func test_the_water_gate_and_the_carts_to_bibracte() -> void:
	var gs := _gs()
	gs.set_flag("depot_pass")
	var st := _open(gs, "nov_fall")
	eq(gs.quest_status("fall"), "active")
	var before := gs.get_standing("aedui")
	_pick(gs, st, "lift the bar")
	check(gs.flag("fall_gate") == 1)
	check(gs.get_standing("aedui") > before, "the Aedui remember the gate")
	_pick(gs, st, "paymaster")
	_pick(gs, st, "Hold out your hands")
	check(gs.flag("pay_given") == 1 and gs.flag("pay_share") == 0, "an open share isn't hunted")
	check(gs.flag("aedui_defected") == 1, "morning comes")
	_pick(gs, st, "Walk east")
	eq(gs.quest_stage("fall"), "done_column")
	check(gs.flag("with_hostages") == 1 and gs.flag("bib_upper") == 1)
	_pick(gs, st, "Go on")
	check(_actions(st).has("travel bibracte_upper start"), "the carts go up the hill: %s" % [_actions(st)])


func test_saving_cintillus_and_finding_him_after() -> void:
	var gs := _gs()
	var st := _open(gs, "nov_fall")
	_pick(gs, st, "Stay out of it")
	_pick(gs, st, "stable")
	_lucky(gs)
	_pick(gs, st, "cousin")
	check(gs.flag("cint_saved") == 1)
	_pick(gs, st, "Let them go")
	eq(gs.quest_stage("fall"), "done_left")
	_pick(gs, st, "Go on")
	check(_actions(st).has("travel noviodunum_burned start"))
	check(_uids(gs, "noviodunum_burned").has("cintillus"), "he waits in the ash")
	var c := _open(gs, "nov_cintillus_after")
	_pick(gs, c, "come with me")
	check(gs.flag("cint_joined") == 1)
	_pick(gs, c, "Let's go")
	check(_actions(c).has("join"))


func test_a_failed_word_and_cintillus_dies() -> void:
	var gs := _gs()
	var st := _open(gs, "nov_fall")
	_pick(gs, st, "Stay out of it")
	_pick(gs, st, "stable")
	_unlucky(gs)
	_pick(gs, st, "cousin")
	check(gs.flag("cint_dead") == 1 and gs.flag("cint_saved") == 0)
	check(not _uids(gs, "noviodunum_burned").has("cintillus"))


func test_orbius_gives_up_his_copies() -> void:
	var gs := _gs()
	var st := _open(gs, "nov_fall")
	_pick(gs, st, "Stay out of it")
	_pick(gs, st, "Orbius")
	_pick(gs, st, "stay with him")
	check(gs.player.inventory.count("orbius_sales") == 1)
	check(gs.flag("orbius_copy") == 1 and gs.flag("orbius_last") == 1)


func test_the_iron_box_in_the_ash() -> void:
	var gs := _gs()
	gs.set_flag("aedui_defected")
	gs.player.silver = 30
	var l := _open(gs, "nov_looter")
	_pick(gs, l, "quartermaster")
	check(gs.flag("box_known") == 1)
	_pick(gs, l, "Pay them")
	check(gs.flag("box_bought") == 1)
	var b := _open(gs, "nov_orbius_ash")
	_pick(gs, b, "the way the scavengers said")
	check(gs.player.inventory.count("orbius_sales") == 1, "three ways in: locks, strength, fire")
	check(gs.flag("box_open") == 1)


func test_the_rider_wants_the_pay_chest_back() -> void:
	var gs := _gs()
	var st := _open(gs, "nov_fall")
	_pick(gs, st, "Stay out of it")
	_pick(gs, st, "paymaster")
	_lucky(gs)
	_pick(gs, st, "Fill your cloak")
	check(gs.flag("pay_share") == 1)
	check(_uids(gs, "bibracte_lower").has("epo_rider"), "the rider waits at Bibracte")
	var r := _open(gs, "bib_pay_hunt")
	check(_has(r, "Give him two hundred"))
	_unlucky(gs)
	_pick(gs, r, "stable all night")
	_pick(gs, r, "Sixty")
	check(gs.flag("pay_settled") == 1)
	check(not _uids(gs, "bibracte_lower").has("epo_rider"))


func test_dagolitos_hints_before_the_fall() -> void:
	var gs := _gs(194)
	gs.set_flag("dago_met")
	var st := _open(gs, "nov_dagolitos")
	check(not _has(st, "waiting for something"), "not before Gergovia is lifted")
	gs.set_flag("gergovia_lifted")
	st = _open(gs, "nov_dagolitos")
	_pick(gs, st, "waiting for something")
	check(gs.flag("dago_warned") == 1)


# --- Bibracte after the fall ------------------------------------------------------

func test_arriving_at_bibracte_after_the_fall() -> void:
	var gs := _gs(200)
	gs.set_flag("aedui_defected")
	gs.set_flag("iccios_out")
	gs.set_flag("ateula_out")
	_open(gs, "bib_after")
	check(gs.flag("bib_after_seen") == 1)
	check(gs.flag("brig_held") == 1, "Eponina is still held")
	eq(gs.quest_status("children"), "active")
	eq(gs.quest_status("council"), "active")
	var up := _uids(gs, "bibracte_upper")
	check(up.has("eponina") and not up.has("iccios"), "only who's held is in the house: %s" % [up])
	check(up.has("bib_hguard"))


func test_nobody_of_brigodunon_held_means_no_children_quest() -> void:
	var gs := _gs(200)
	for f in ["aedui_defected", "epo_out", "iccios_out", "ateula_out"]:
		gs.set_flag(f)
	_open(gs, "bib_after")
	check(gs.flag("brig_held") == 0)
	eq(gs.quest_status("children"), "")
	eq(gs.quest_status("council"), "active")


func test_ateula_in_the_hall_or_in_the_house() -> void:
	var gs := _gs(200)
	gs.set_flag("aedui_defected")
	var p := _present(gs, "bibracte_upper")
	check(p.has("ateula@ateula_house"), "with the others: %s" % [p])
	gs.set_flag("ateula_stays")
	p = _present(gs, "bibracte_upper")
	check(p.has("ateula@ateula_hall") and not p.has("ateula@ateula_house"))
	var st := _open(gs, "bib_ateula")
	_pick(gs, st, "hostage house is kept")
	check(gs.flag("ateula_panel") == 1)


func _held(day := 200) -> GameState:
	var gs := _gs(day)
	gs.set_flag("aedui_defected")
	_open(gs, "bib_after")
	return gs


func test_the_back_wall_by_night() -> void:
	var gs := _held()
	gs.set_flag("ateula_panel")
	var st := _open(gs, "bib_backwall")
	check(st["page"]["choices"].is_empty(), "not by daylight")
	_to_night(gs)
	st = _open(gs, "bib_backwall")
	_lucky(gs)
	_pick(gs, st, "new panel")
	eq(gs.quest_stage("children"), "done_night")
	check(gs.flag("children_freed") == 1)
	check(not _uids(gs, "bibracte_upper").has("eponina"))


func test_caught_at_the_back_wall_closes_it() -> void:
	var gs := _held()
	_to_night(gs)
	var st := _open(gs, "bib_backwall")
	_unlucky(gs)
	_pick(gs, st, "Cut a way")
	check(gs.flag("night_caught") == 1)
	check(gs.get_standing("aedui") < 0)
	st = _open(gs, "bib_backwall")
	check(st["page"]["choices"].is_empty(), "two men on the wall now")
	eq(gs.quest_status("children"), "active")


func test_the_druid_holds_the_pledge_void() -> void:
	var gs := _held()
	gs.set_flag("pledge_void")
	var st := _open(gs, "bib_druid")
	_pick(gs, st, "binds nobody")
	eq(gs.quest_stage("children"), "done_law")


func test_dannotalos_sells_them_back() -> void:
	var gs := _held()
	gs.set_flag("dan_met")
	gs.player.silver = 1000
	var st := _open(gs, "bib_dannotalos")
	_pick(gs, st, "What will you take")
	_pick(gs, st, "Pay him")
	eq(gs.quest_stage("children"), "done_ransom")
	check(gs.player.silver < 1000)


func test_dannotalos_refuses_an_enemy_and_gives_a_partner() -> void:
	var gs := _held()
	gs.set_flag("dan_met")
	gs.set_flag("dan_enemy")
	var st := _open(gs, "bib_dannotalos")
	_pick(gs, st, "What will you take")
	eq(gs.quest_status("children"), "active")
	gs = _held()
	gs.set_flag("dan_met")
	gs.set_flag("dan_partner")
	st = _open(gs, "bib_dannotalos")
	_pick(gs, st, "What will you take")
	eq(gs.quest_stage("children"), "done_ransom")


func test_the_vergobret_trades_or_takes_brigodunons_men() -> void:
	var gs := _held()
	gs.player.inventory.add("book_pages")
	var st := _open(gs, "bib_vergobret")
	_pick(gs, st, "Brigodunon's children")
	_pick(gs, st, "pages")
	eq(gs.quest_stage("children"), "done_traded")
	gs = _held()
	gs.set_flag("brig_faith")
	st = _open(gs, "bib_vergobret")
	_pick(gs, st, "Brigodunon's children")
	_pick(gs, st, "send its men")
	eq(gs.quest_stage("children"), "done_rising")
	check(gs.flag("brig_rising") == 1 and gs.flag("brig_faith") == 0 and gs.flag("brig_rose_late") == 1)


func test_selling_the_pens_for_the_children_is_a_deed() -> void:
	var gs := _held()
	gs.set_flag("pens_dannotalos")
	var st := _open(gs, "bib_vergobret")
	_pick(gs, st, "Brigodunon's children")
	_pick(gs, st, "as labor")
	eq(gs.quest_stage("children"), "done_traded")
	check(gs.flag("pens_to_aedui") == 1)


# --- The council ------------------------------------------------------------------

func test_the_council_sits_three_days() -> void:
	var gs := _held(210)
	var st := _open(gs, "bib_council")
	check(st["page"]["choices"].is_empty(), "men are still arriving")
	_to_day(gs, 217)
	gs.set_quest("errand", "start")
	st = _open(gs, "bib_council")
	eq(gs.quest_status("council"), "failed")
	eq(gs.quest_status("errand"), "failed")


func test_without_a_patron_you_listen_at_the_fence() -> void:
	var gs := _held(215)
	var st := _open(gs, "bib_council")
	check(not _has(st, "boar") and not _has(st, "druid's token"))
	_pick(gs, st, "listen")
	eq(gs.quest_stage("council"), "done_outside")
	check(gs.flag("council_attended") == 0, "the day-217 defaults still apply")


func test_the_council_frees_the_hostages_on_enough_evidence() -> void:
	var gs := _held(215)
	gs.player.inventory.add("druid_token")
	gs.player.inventory.add("hostage_roll")
	gs.set_flag("pledge_void")
	var st := _open(gs, "bib_council")
	_pick(gs, st, "druid's token")
	check(gs.flag("council_attended") == 1)
	_pick(gs, st, "Leave it to someone else")
	check(gs.flag("hostages_freed_gaul") == 1, "roll + law = 3")
	eq(gs.quest_stage("children"), "done_council")
	_pick(gs, st, "Hold up the roll")
	check(gs.flag("dan_given_up") == 1)
	eq(gs.quest_stage("council"), "done_attended")
	check(gs.flag("council_over") == 1)


func test_a_faithless_brigodunon_is_left_out() -> void:
	var gs := _held(215)
	gs.set_flag("brig_faith")
	gs.player.inventory.add("king_token")
	gs.player.inventory.add("hostage_roll")
	gs.player.inventory.add("orbius_sales")
	gs.set_flag("pledge_void")
	gs.set_quest("errand", "start")
	var st := _open(gs, "bib_council")
	_pick(gs, st, "boar")
	_pick(gs, st, "Keep your head down")
	check(gs.flag("brig_named_faithless") == 1)
	_pick(gs, st, "Leave it to someone else")
	check(gs.flag("hostages_freed_gaul") == 1)
	check(gs.flag("brig_excluded") == 1)
	eq(gs.quest_status("children"), "active")
	_pick(gs, st, "Say nothing.")
	check(gs.flag("dannotalos_rises") == 1)
	eq(gs.quest_stage("errand"), "done_council")


func test_too_little_evidence_and_the_hostages_stay() -> void:
	var gs := _held(215)
	gs.player.inventory.add("druid_token")
	var st := _open(gs, "bib_council")
	_pick(gs, st, "druid's token")
	_unlucky(gs)
	_pick(gs, st, "Stand up and say it")
	check(gs.flag("hostages_threats") == 1)
	check(gs.flag("hostages_freed_gaul") == 0)


func test_missing_the_council_has_defaults() -> void:
	var gs := _gs(217)
	var by := {}
	for e in DB.calendar():
		by[e["id"]] = e
	check(Dialogue.all_true(gs, by["council_default"]["if"]))
	check(Dialogue.all_true(gs, by["council_dan"]["if"]))
	gs.set_flag("council_attended")
	check(not Dialogue.all_true(gs, by["council_default"]["if"]))


# --- The bard ---------------------------------------------------------------------

func test_the_bard_leaves_the_forest_for_bibracte() -> void:
	var gs := _gs(150)
	check("bitugenos" in _uids(gs, "carnute_forest"))
	check(not "bitugenos" in _uids(gs, "bibracte_lower"))
	gs.set_flag("aedui_defected")
	check(not "bitugenos" in _uids(gs, "carnute_forest"))
	check("bitugenos" in _uids(gs, "bibracte_lower"))


func test_telling_the_bard_the_roll_feeds_the_council() -> void:
	var gs := _gs(150)
	gs.set_flag("roll_read")
	var st := _open(gs, "for_bitugenos")
	_pick(gs, st, "There's a song in it")
	check(gs.flag("bit_told") == 1)


func test_three_ways_to_set_the_bard_right_and_he_follows() -> void:
	var gs := _held()
	gs.player.silver = 200
	var st := _open(gs, "bib_bard")
	eq(gs.quest_status("bard"), "active")
	check(_has(st, "talk to the gate warden") and _has(st, "Pay his debts"))
	_pick(gs, st, "Pay his debts")
	eq(gs.quest_stage("bard"), "done_debts")
	_pick(gs, st, "Come with me")
	_pick(gs, st, "Let's go")
	check(_actions(st).has("join"))
	check(gs.flag("bit_joined") == 1)


func test_one_satire_an_act() -> void:
	var gs := _held()
	gs.set_flag("bard_seen")
	gs.set_flag("bit_joined")
	gs.set_quest("bard", "done_story", "done")
	gs.companions.append({"uid": "bitugenos", "template": "bitugenos"})
	var st := _open(gs, "bib_bard")
	_pick(gs, st, "satire")
	_pick(gs, st, "Dannotalos")
	check(gs.flag("dan_satirized") == 1)
	check(not _has(st, "satire"), "once an act")


func test_new_companions_have_part_dialogues() -> void:
	for id in ["cintillus", "bitugenos"]:
		var c: Dictionary = DB.npc_template(id).get("companion", {})
		check(not c.is_empty(), "%s can follow" % id)
		check(Dialogue.load_dialogue(String(c["part_dialogue"])).has("nodes"))
