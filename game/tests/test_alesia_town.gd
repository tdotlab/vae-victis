extends TestCase
## A3.2, "The town": Alesia inside the walls and under them. The King's Yard,
## Thirty Days, the Council of the Hungry, Between the Walls, the Sorties, the
## Last Council, and the crossings, played through the real dialogue files.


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
	for s in ["speech", "sneak", "survival", "healing", "barter", "latin"]:
		gs.player.skill_bonus[s] = 200
	for seed in range(1000):
		var d := Dice.new(seed)
		if d.d100() <= 60 and d.d100() <= 60 and d.d100() <= 60:
			gs.dice.reseed(seed)
			return


## Fires the calendar the way Game.check_calendar does, without the autoload.
func _calendar(gs: GameState) -> void:
	for e in WorldData.due_events(DB.calendar(), gs.day(), gs.flags):
		gs.set_flag("cal_" + String(e["id"]))
		if e.has("unless_flag") and gs.flag(String(e["unless_flag"])) != 0:
			continue
		if not Dialogue.all_true(gs, e.get("if", [])):
			continue
		var fl: Dictionary = e.get("flags", {})
		for f in fl:
			gs.set_flag(f, int(fl[f]))
		Dialogue.apply(gs, e.get("fx", []))


## Reseeds so the next percentile roll comes up high: every roll fails.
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


func _present(gs: GameState, map_id: String) -> Array:
	var out: Array = []
	for a in DB.map_def(map_id)["actors"]:
		var ok := true
		var iff = a.get("if_flag", [])
		for f in (iff if iff is Array else [iff]):
			ok = ok and gs.flag(String(f)) != 0
		for f in a.get("unless_flag", []):
			ok = ok and gs.flag(String(f)) == 0
		if ok:
			out.append(a["uid"])
	return out


func _due(gs: GameState, map_id: String, key: String) -> Array:
	var out: Array = []
	for e in DB.map_def(map_id).get(key, []):
		if Dialogue.all_true(gs, e.get("if", [])):
			out.append(e.get("id", e["dialogue"]))
	return out


# --- Getting there ----------------------------------------------------------------

func test_the_end_of_act_two_opens_alesia() -> void:
	var gs := _gs()
	var st := _open(gs, "act2_end")
	check(gs.known_locations.has("alesia"), "the news makes Alesia a place on the map")
	var w := WorldData.load_world()
	for l in w.locations:
		if l["id"] == "alesia":
			eq(l["map"], "alesia_lines", "the road lands outside the Roman lines")
			eq(l["entry"], "outside")
			check(not l.has("closed_text"), "no longer closed")


func test_the_king_claims_his_pledge() -> void:
	var gs := _gs()
	gs.set_flag("levy_self")
	var st := _open(gs, "al_town_arrive")
	eq(gs.flag("self_held"), 1)
	eq(gs.flag("folk_self"), 2, "the player is inside Alesia")
	eq(gs.quest_stage("alesia"), "start", "Who's Left begins")
	gs = _gs()
	st = _open(gs, "al_town_arrive")
	eq(gs.flag("self_held"), 0, "nobody's pledge, nobody's prisoner")


func test_the_town_changes_face_with_the_siege() -> void:
	var gs := _gs()
	gs.set_flag("runaway_freed")
	var p := _present(gs, "alesia_town")
	check(p.has("al_rider1") and p.has("al_vepos") and p.has("al_runaway"), "crowded: horsemen, Mandubii")
	gs.set_flag("cavalry_out")
	check(not _present(gs, "alesia_town").has("al_rider1"), "the horse is gone")
	gs.set_flag("mandubii_out")
	p = _present(gs, "alesia_town")
	check(not p.has("al_vepos") and not p.has("al_town1") and not p.has("al_runaway"), "the Mandubii are out")
	p = _present(gs, "alesia_walls")
	check(p.has("al_elder") and p.has("al_mand1") and p.has("al_runaway_out"), "and between the walls")
	gs.set_flag("alesia_fallen")
	p = _present(gs, "alesia_town")
	check(not p.has("al_verc") and not p.has("al_ollognatos"), "the town is empty after the surrender")
	var hunger: Array = DB.map_def("alesia_town")["hunger_if"]
	gs = _gs()
	check(not Dialogue.all_true(gs, hunger))
	gs.set_flag("mandubii_out")
	check(Dialogue.all_true(gs, hunger), "hunger in the town once the grain is gone")


func test_the_works_close_on_the_walls_map() -> void:
	var d := DB.map_def("alesia_walls")
	var closing := {}
	for c in d["cells_by_flag"]:
		eq(c["flag"], "lines_closed")
		closing[c["mark"]] = c["terrain"]
	eq(closing.get("gapR"), "rampart")
	eq(closing.get("gap15"), "trench")
	eq(closing.get("traps_l"), "lilia")
	eq(closing.get("traps_k"), "stimuli")
	var m := MapData.from_def(d)
	for mark in closing:
		check(m.mark_cells(mark).size() > 0, "mark " + mark)


# --- The King's Yard ----------------------------------------------------------------

func test_the_king_lets_the_children_ride_out_with_the_horse() -> void:
	var gs := _gs({"PRE": 7})
	gs.set_flag("levy_pledged")
	gs.set_flag("folk_levy", 1)
	var st := _open(gs, "al_ollognatos")
	eq(gs.quest_stage("yard"), "start")
	gs.player.inventory.add("king_token")
	st = _open(gs, "al_vercingetorix")
	_pick(gs, st, "Let them go home.")
	_pick(gs, st, "Send them out with the horse.")
	eq(gs.quest_stage("yard"), "done_released")
	eq(gs.flag("folk_levy"), 7, "free, and on the road")
	check(gs.flag("levy_gone") != 0)


func test_the_king_refuses_without_standing_and_after_the_horse_leaves() -> void:
	var gs := _gs({"PRE": 7})
	gs.set_flag("levy_pledged")
	gs.set_quest("yard", "start")
	var st := _open(gs, "al_vercingetorix")
	_pick(gs, st, "Let them go home.")
	check(not _has(st, "Send them out with the horse."), "no token, no standing, no renown")
	_pick(gs, st, "They're my people, lord.")
	eq(gs.quest_stage("yard"), "start")
	gs = _gs({"PRE": 7})
	gs.set_flag("levy_pledged")
	gs.set_quest("yard", "start")
	gs.set_flag("cavalry_out")
	gs.player.inventory.add("king_token")
	st = _open(gs, "al_vercingetorix")
	check(not _has(st, "Let them go home."), "too late once the horse has gone")


func test_ollognatos_can_be_argued_into_feeding_the_yard() -> void:
	var gs := _gs()
	_good(gs)
	gs.set_flag("levy_pledged")
	gs.set_flag("rationed")
	var st := _open(gs, "al_ollognatos")
	_pick(gs, st, "Children eat more than that")
	_pick(gs, st, "A child who starves")
	eq(gs.flag("yard_fed"), 1)
	eq(gs.quest_stage("yard"), "fed")


func test_staying_in_the_yard() -> void:
	var gs := _gs()
	gs.set_flag("levy_pledged")
	var st := _open(gs, "al_ollognatos")
	_pick(gs, st, "I'll stay in the yard")
	eq(gs.quest_stage("yard"), "done_stayed")
	eq(gs.flag("folk_self"), 1, "the player is in the yard with them")


func test_getting_the_children_out_by_night() -> void:
	# Before the lines close: through a gap in the works.
	var gs := _gs()
	_good(gs)
	gs.set_flag("levy_pledged")
	gs.set_flag("folk_levy", 1)
	gs.set_quest("yard", "start")
	gs.set_flag("cavalry_out")
	_to_night(gs)
	var st := _open(gs, "al_levy_child")
	_pick(gs, st, "Do exactly what I do")
	eq(gs.quest_stage("yard"), "done_out")
	eq(gs.flag("folk_levy"), 7)
	# After: only by the runaway's path, and failure is capture.
	gs = _gs()
	gs.set_flag("levy_pledged")
	gs.set_flag("folk_levy", 1)
	gs.set_quest("yard", "start")
	gs.set_flag("cavalry_out")
	gs.set_flag("lines_closed")
	_to_night(gs)
	st = _open(gs, "al_levy_child")
	check(not _has(st, "Do exactly what I do"), "the works are closed")
	check(not _has(st, "There's a woman of the Mandubii"), "no path without the runaway")
	gs.set_flag("runaway_freed")
	gs.player.silver = 25
	gs.player.inventory.add("bread", 2)
	_unlucky(gs)
	st = _open(gs, "al_levy_child")
	_pick(gs, st, "There's a woman of the Mandubii")
	check(st["page"]["actions"].has("captured"), "caught")
	check(st["page"]["actions"].has("travel alesia_town start"), "by the king's men")
	var chest: Dictionary = gs.map_states["alesia_town"]["containers"]["g_chest"]
	eq(int(chest["silver"]), 25, "the silver is in the king's crate")
	eq(gs.player.silver, 0)
	eq(gs.quest_stage("yard"), "start", "the children are still in the yard")


func test_ollognatos_gives_back_a_deserters_things() -> void:
	var gs := _gs()
	gs.set_flag("gear_alesia_town")
	var st := _open(gs, "al_ollognatos")
	check(_has(st, "Do what you're going to do."), "he has your things")
	_pick(gs, st, "Do what you're going to do.")
	eq(gs.flag("gear_back_town"), 1, "after a day")
	eq(gs.day(), 233)
	var free := false
	for c in DB.map_def("alesia_town")["containers"]:
		if c["mark"] == "g_chest":
			free = c.get("free_if", "") == "gear_back_town"
	check(free, "and the crate is yours again")


# --- Thirty Days ----------------------------------------------------------------------

func test_the_count_starts_with_the_ration() -> void:
	var gs := _gs()
	var st := _open(gs, "al_magistrate")
	eq(gs.quest_stage("grain"), "", "no ration yet, no count")
	check(not _has(st, "Is there a ration"))
	gs.set_flag("rationed")
	st = _open(gs, "al_magistrate")
	eq(gs.quest_stage("grain"), "start")
	_pick(gs, st, "Is there a ration")
	eq(gs.player.inventory.count("millet_cake"), 1)
	check(not _has(st, "Is there a ration"), "one a day")
	gs.advance(1440)
	st = _open(gs, "al_magistrate")
	check(_has(st, "Is there a ration"), "tomorrow's is tomorrow")


func test_the_runaway_knows_where_the_grain_is_and_vepos_takes_it() -> void:
	var gs := _gs()
	gs.set_flag("rationed")
	gs.set_flag("runaway_freed")
	_open(gs, "al_magistrate")
	var st := _open(gs, "al_runaway")
	_pick(gs, st, "Somebody's hiding grain")
	eq(gs.flag("grain_known"), 1)
	eq(gs.quest_stage("grain"), "found")
	st = _open(gs, "al_magistrate")
	_pick(gs, st, "Andebrogios has a store room")
	eq(gs.quest_stage("grain"), "done_exposed")
	eq(gs.flag("grain_found"), 1, "the town lasts longer")


func test_the_store_room_can_be_searched_robbed_or_sold() -> void:
	var gs := _gs({"PER": 10})
	gs.set_flag("rationed")
	gs.set_flag("grain_seen")
	gs.set_quest("grain", "start")
	var st := _open(gs, "al_cellar")
	_pick(gs, st, "Look at the floor.")
	eq(gs.flag("grain_known"), 1)
	_good(gs)
	_pick(gs, st, "Take what you can carry")
	eq(gs.quest_stage("grain"), "done_stolen")
	eq(gs.player.inventory.count("millet_cake"), 8)
	# Selling it, and being caught at it.
	gs = _gs()
	gs.set_flag("grain_known")
	gs.set_quest("grain", "found")
	_unlucky(gs)
	st = _open(gs, "al_cellar")
	_pick(gs, st, "Carry it out to the soldiers")
	eq(gs.quest_stage("grain"), "done_sold")
	check(gs.honor <= -15, "caught selling bread in a hungry town")


func test_andebrogios_pays_for_silence() -> void:
	var gs := _gs()
	gs.set_flag("grain_known")
	gs.set_quest("grain", "found")
	var st := _open(gs, "al_hoarder")
	_pick(gs, st, "Sixty silver")
	eq(gs.player.silver, 60)
	eq(gs.quest_stage("grain"), "done_bribed")
	gs = _gs({"PRE": 8})
	gs.set_flag("grain_known")
	gs.set_quest("grain", "found")
	st = _open(gs, "al_hoarder")
	_pick(gs, st, "Take it to Eluontios yourself")
	eq(gs.flag("grain_found"), 1, "or shames him into giving it up")


# --- The Council of the Hungry ----------------------------------------------------------

func test_the_council_with_and_without_a_patron() -> void:
	var gs := _gs()
	gs.set_flag("mandubii_out")
	var st := _open(gs, "al_council")
	eq(gs.quest_stage("hungry_council"), "done_heard", "outside the door")
	check(str(st["page"]["text"]).contains("He says what they did."), "never what he proposes")
	gs = _gs()
	_good(gs)
	gs.set_flag("mandubii_out")
	gs.set_flag("verc_trusts")
	st = _open(gs, "al_council")
	check(_has(st, "Keep the hands."))
	_pick(gs, st, "Their smiths make our spearheads")
	eq(gs.flag("mandubii_kept"), 300)
	eq(gs.quest_stage("hungry_council"), "done_kept")
	gs = _gs({"PRE": 7})
	gs.set_flag("mandubii_out")
	gs.set_flag("verc_trusts")
	gs.set_quest("yard", "start")
	st = _open(gs, "al_council")
	_pick(gs, st, "Feed them.")
	eq(gs.flag("yard_fed"), 1)
	eq(gs.quest_stage("yard"), "fed")


func test_backing_critognatus_is_cruelty() -> void:
	var gs := _gs()
	gs.set_flag("mandubii_out")
	gs.set_flag("verc_trusts")
	var st := _open(gs, "al_council")
	_pick(gs, st, "Critognatus is right")
	eq(gs.quest_stage("hungry_council"), "done_critognatus")
	check(gs.honor <= -20)


func test_the_council_only_happens_on_its_day() -> void:
	var gs := _gs()
	gs.set_flag("mandubii_out")
	gs.advance((277 - gs.day()) * 1440)
	check(_due(gs, "alesia_town", "quiet_dialogues").has("hungry_council"))
	gs.advance(3 * 1440)
	check(not _due(gs, "alesia_town", "quiet_dialogues").has("hungry_council"), "too late to sit in it")


# --- Between the Walls ----------------------------------------------------------------

func test_feeding_the_people_between_the_walls() -> void:
	var gs := _gs()
	gs.set_flag("mandubii_out")
	gs.player.inventory.add("millet_cake", 3)
	var st := _open(gs, "al_elder")
	eq(gs.quest_stage("between"), "start")
	_pick(gs, st, "Give him three millet cakes")
	eq(gs.quest_stage("between"), "done_fed")
	eq(gs.flag("between_fed_n"), 10)
	gs.set_flag("grain_stolen")
	st = _open(gs, "al_elder")
	_pick(gs, st, "I've got grain hidden")
	eq(gs.flag("between_fed_n"), 70)


func test_out_through_both_rings_with_the_runaway() -> void:
	var gs := _gs()
	_good(gs)
	gs.set_flag("mandubii_out")
	gs.set_flag("lines_closed")
	gs.set_flag("runaway_freed")
	gs.set_quest("between", "start")
	var st := _open(gs, "al_runaway")
	_pick(gs, st, "Would you show me the way?")
	eq(gs.flag("runaway_leads"), 1)
	_to_night(gs)
	st = _open(gs, "al_elder")
	_pick(gs, st, "Choose me the ones who can walk fast. Tonight.")
	eq(gs.quest_stage("between"), "done_out")
	eq(gs.flag("between_out"), 40)
	check(st["page"]["actions"].has("travel alesia_walls start"), "out among the Roman tents")
	# Caught, the group goes to the pens and the player to a tent.
	gs = _gs()
	gs.set_flag("mandubii_out")
	gs.set_flag("runaway_leads")
	_to_night(gs)
	_unlucky(gs)
	st = _open(gs, "al_elder")
	_pick(gs, st, "Choose me the ones who can walk fast. Tonight.")
	eq(gs.flag("between_caught"), 40)
	check(st["page"]["actions"].has("captured"))
	check(gs.map_states["alesia_walls"]["containers"].has("r_chest"), "gear in the centurion's tent")


func test_the_centurions_bargain_from_both_sides() -> void:
	var gs := _gs()
	gs.set_flag("mandubii_out")
	gs.set_quest("between", "start")
	gs.player.silver = 40
	var st := _open(gs, "al_call_tower")
	_pick(gs, st, "Call up to him in Latin.")
	_pick(gs, st, "\"Forty.\"")
	eq(gs.quest_stage("between"), "done_sold")
	eq(gs.flag("between_sold_n"), 12)
	eq(gs.player.silver, 0)
	gs = _gs()
	gs.set_flag("mandubii_out")
	gs.set_quest("between", "start")
	gs.player.silver = 30
	st = _open(gs, "al_centurion")
	_pick(gs, st, "The people on the slope")
	_pick(gs, st, "\"Thirty.\"")
	eq(gs.flag("between_sold_n"), 12, "cheaper from his own side")


func test_vesnius_gives_back_a_prisoners_things() -> void:
	for route in ["Answer him in Latin.", "I'll dig."]:
		var gs := _gs()
		gs.set_flag("gear_alesia_walls")
		var st := _open(gs, "al_centurion")
		_pick(gs, st, route)
		eq(gs.flag("gear_back_walls"), 1, route)


# --- Crossings ----------------------------------------------------------------------

func test_crossings_need_the_lines_closed_and_go_both_ways() -> void:
	var d := DB.map_def("alesia_walls")
	var by_id := {}
	for t in d["triggers"]:
		by_id[t["id"]] = t
	var gs := _gs()
	check(not Dialogue.all_true(gs, by_id["cross_out"]["if"]), "open before the works close")
	check(not Dialogue.all_true(gs, by_id["watch_in"]["if"]), "no pickets before the horse leaves")
	gs.set_flag("cavalry_out")
	check(Dialogue.all_true(gs, by_id["watch_in"]["if"]), "pickets on the gaps after")
	gs.set_flag("lines_closed")
	check(not Dialogue.all_true(gs, by_id["watch_in"]["if"]))
	check(Dialogue.all_true(gs, by_id["cross_out"]["if"]) and Dialogue.all_true(gs, by_id["cross_in"]["if"]))


func test_crossing_out_and_being_caught() -> void:
	var gs := _gs()
	_good(gs)
	gs.set_flag("lines_closed")
	_to_night(gs)
	var st := _open(gs, "al_cross_out")
	_pick(gs, st, "feel the ground in front of you")
	check(st["page"]["actions"].has("travel alesia_walls start"), "out, on the Roman side")
	gs = _gs()
	gs.set_flag("lines_closed")
	gs.player.silver = 50
	_to_night(gs)
	_unlucky(gs)
	st = _open(gs, "al_cross_out")
	_pick(gs, st, "feel the ground in front of you")
	check(st["page"]["actions"].has("travel alesia_town start"), "the king's men take a deserter back up")
	eq(int(gs.map_states["alesia_town"]["containers"]["g_chest"]["silver"]), 50)
	# The other way, the Romans take you.
	gs = _gs()
	gs.set_flag("lines_closed")
	_to_night(gs)
	_unlucky(gs)
	st = _open(gs, "al_cross_in")
	_pick(gs, st, "feel the ground in front of you")
	check(st["page"]["actions"].has("travel alesia_walls start"))
	eq(gs.flag("gear_alesia_walls"), 1)


func test_papers_and_cintillus_and_the_trap_map_help() -> void:
	var gs := _gs()
	gs.set_flag("lines_closed")
	var st := _open(gs, "al_cross_in")
	check(not _has(st, "orders to go up"), "no papers")
	gs.player.inventory.add("orbius_seal")
	st = _open(gs, "al_cross_in")
	check(_has(st, "orders to go up"), "the quartermaster's seal")
	_to_night(gs)
	gs.set_flag("trap_map")
	st = _open(gs, "al_cross_in")
	check(_has(st, "reading the ground"), "the trap map")
	check(not _has(st, "feel the ground"))


# --- The Sorties and the Last Council ------------------------------------------------

func test_the_sorties_send_the_player_into_a_battle() -> void:
	var gs := _gs()
	gs.set_flag("night_assault")
	gs.advance((280 - gs.day()) * 1440 + 11 * 60)
	check(_due(gs, "alesia_town", "quiet_dialogues").has("sortie_night"))
	var st := _open(gs, "al_sortie_call")
	_pick(gs, st, "Go down with them.")
	check(st["page"]["actions"].has("travel alesia_walls sortie"))
	check(_due(gs, "alesia_walls", "arrive_dialogues").has("sortie1"))
	st = _open(gs, "al_sortie_start")
	_pick(gs, st, "Go.")
	check(st["page"]["actions"].has("battle night280"))
	gs.set_flag("sortie1_done")
	st = _open(gs, "al_sortie_after")
	eq(gs.quest_stage("sorties"), "first")
	# The battles are well formed.
	var d := DB.map_def("alesia_walls")
	var m := MapData.from_def(d)
	for id in ["night280", "day283"]:
		var b: Dictionary = d["battles"][id]
		check(m.mark_cells(b["goal"]).size() > 0, id + " goal")
		for w in b["waves"]:
			check(not DB.npc_template(w["template"]).is_empty(), w["template"])
			check(m.mark_cells(w["mark"]).size() > 0, w["mark"])


func test_the_last_council_and_the_errand() -> void:
	var gs := _gs()
	gs.set_flag("verc_trusts")
	gs.set_flag("alesia_fallen")
	gs.set_flag("levy_pledged")
	gs.set_flag("folk_levy", 1)
	var st := _open(gs, "al_last_council")
	_pick(gs, st, "Your ring, lord?")
	eq(gs.player.inventory.count("king_ring"), 1)
	_pick(gs, st, "Go down.")
	eq(gs.quest_stage("last_council"), "done")
	eq(gs.flag("player_captive"), 1)
	eq(gs.flag("folk_levy"), 8, "the yard is counted with everyone else")
	check(st["page"]["actions"].has("captured"))
	gs = _gs()
	gs.set_flag("verc_trusts")
	gs.set_flag("levy_pledged")
	st = _open(gs, "al_last_council")
	_pick(gs, st, "One child out of the yard.")
	eq(gs.flag("levy_one_out"), 1, "one of Brigodunon's two")
	gs = _gs()
	st = _open(gs, "al_last_council")
	check(not _has(st, "Your ring"), "no trust, no errand")


func test_quests_fail_when_their_day_passes() -> void:
	var gs := _gs()
	gs.set_quest("grain", "start")
	gs.set_quest("yard", "start")
	gs.set_quest("between", "start")
	gs.advance((285 - gs.day()) * 1440)
	_calendar(gs)
	eq(gs.quest_stage("grain"), "failed")
	eq(gs.quest_stage("yard"), "failed")
	eq(gs.quest_stage("between"), "failed")
