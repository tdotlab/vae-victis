extends TestCase
## A2.5, "The Pens": the house's compound below Cabillonum, its routes, where
## freed people go, and the escort that walks them there. Played through the
## real dialogue files.


func _gs(attrs: Dictionary = {}) -> GameState:
	var gs := GameState.new()
	gs.player = CharacterSheet.create("Tester", attrs, ["speech", "blades", "sneak"])
	gs.dice.reseed(7)
	gs.advance(150 * 1440 + 10 * 60)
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


## Reseeds so the next percentile roll comes up high: every roll fails.
func _unlucky(gs: GameState) -> void:
	for seed in range(1000):
		if Dice.new(seed).d100() > 95:
			gs.dice.reseed(seed)
			return


func _pick(gs: GameState, st: Dictionary, sub: String) -> Dictionary:
	for ch in st["page"]["choices"]:
		if str(ch["text"]).find(sub) >= 0:
			st["page"] = Dialogue.choose(gs, st["dlg"], st["page"]["node"], ch["index"])
			return st["page"]
	fail("no choice '%s' in %s" % [sub, _labels(st)])
	return {}


func _q(gs: GameState, cond: String) -> bool:
	return Dialogue.check(gs, cond)


func _to_night(gs: GameState) -> void:
	gs.advance(60)
	while not _q(gs, "night"):
		gs.advance(60)
	gs.advance(120)


func _to_day(gs: GameState) -> void:
	while _q(gs, "night"):
		gs.advance(60)
	gs.advance(120)


## Who stands on the Pens map under the current flags (local_map's rules).
func _present(gs: GameState) -> Array:
	var out: Array = []
	for a in DB.map_def("pens")["actors"]:
		var ok := true
		var iff = a.get("if_flag", [])
		for f in (iff if iff is Array else [iff]):
			ok = ok and gs.flag(String(f)) != 0
		for f in a.get("unless_flag", []):
			ok = ok and gs.flag(String(f)) == 0
		if ok:
			out.append(a["uid"])
	return out


func _due(gs: GameState, key: String) -> Array:
	var out: Array = []
	for e in DB.map_def("pens").get(key, []):
		if Dialogue.all_true(gs, e.get("if", [])):
			out.append(e["id"])
	return out


func _actions(st: Dictionary) -> Array:
	return st["page"]["actions"]


# --- Finding it ---------------------------------------------------------------------

func test_the_pens_are_hidden_below_cabillonum() -> void:
	var w := WorldData.load_world()
	var c := w.cell_for_map("pens")
	check(c != Vector2i(-1, -1), "on the map")
	var cab := w.cell_for_map("cabillonum")
	check(c.y > cab.y, "downriver (south) of Cabillonum")
	for l in w.def["locations"]:
		if l["id"] == "pens":
			check(l.get("hidden", false), "hidden until somebody says")


func test_everyone_who_knows_points_the_way() -> void:
	# The boatman at Cabillonum.
	var gs := _gs()
	var st := _open(gs, "cab_boatman")
	_pick(gs, st, "Where does the house load its cargo?")
	check(gs.known_locations.has("pens"), "the boatman")
	# Theudo, who guards it.
	gs = _gs()
	st = _open(gs, "camp_theudo")
	_pick(gs, st, "Who are you people?")
	check(gs.known_locations.has("pens"), "Theudo")
	# Hermeros in the ruins of Avaricum.
	gs = _gs()
	st = _open(gs, "ava_hermeros")
	_pick(gs, st, "Where do they go from here?")
	check(gs.known_locations.has("pens"), "Hermeros")
	st = _open(gs, "ava_hermeros")
	check(not _has(st, "Where do they go from here?"), "asked once")
	# The master book, read.
	gs = _gs()
	gs.player.skill_bonus["latin"] = 100
	st = _open(gs, "item_master_book")
	_pick(gs, st, "Read it.")
	check(gs.known_locations.has("pens"), "the master book")


func test_first_arrival_starts_the_quest_and_names_the_watch() -> void:
	var gs := _gs()
	eq(_due(gs, "arrive_dialogues"), ["pens_first"])
	var st := _open(gs, "pens_arrive")
	eq(gs.quest_stage("pens"), "seen")
	check(str(st["page"]["text"]).contains("two Germans sit"), "the house's night watch while it pays")
	eq(_due(gs, "arrive_dialogues"), [], "only once")
	gs = _gs()
	gs.set_flag("pens_watch_gone")
	gs.set_quest("wages", "done_aside", "done")
	st = _open(gs, "pens_arrive")
	check(str(st["page"]["text"]).contains("doesn't any more"), "an empty fire once the wages are settled")


func test_the_gate_watch_follows_the_wages() -> void:
	var gs := _gs()
	check(_present(gs).has("pens_german1"), "unpaid wages: the Germans sit by the gate")
	for f in ["germans_home", "germans_aside", "germans_hired"]:
		gs = _gs()
		gs.set_flag(f)
		gs.set_flag("pens_watch_gone")
		check(not _present(gs).has("pens_german1"), "gone after " + f)
	# Hired to the house, they stay on the gate.
	gs = _gs()
	gs.set_flag("germans_house")
	check(_present(gs).has("pens_german1"), "the house's Germans stay")


func test_settling_the_wages_clears_the_gate() -> void:
	# Each way of settling at the camp sets pens_watch_gone, except hiring the
	# band to the house.
	var gs := _gs()
	gs.player.silver = 400
	gs.set_flag("wages_late")
	var st := _open(gs, "camp_theudo")
	_pick(gs, st, "I'll pay your men a month myself")
	_pick(gs, st, "Here it is.")
	check(gs.flag("pens_watch_gone") != 0, "outbid")
	gs = _gs({"PRE": 7})
	gs.set_flag("wages_late")
	gs.set_quest("wages", "late")
	st = _open(gs, "enc_paymaster")
	_pick(gs, st, "The chest.")
	check(gs.flag("pens_watch_gone") != 0, "robbed")
	eq(gs.flag("germans_turned"), gs.day(), "the robbery is stamped with the day")


# --- The escort -----------------------------------------------------------------------

func test_escort_starts_from_the_count_and_walks() -> void:
	var gs := _gs()
	gs.player.skill_bonus["survival"] = -100
	gs.set_flag("pens_out", 60)
	var msgs := Escort.start(gs, "pens", "carnute_forest")
	check(Escort.active(gs) and _q(gs, "escort pens") and _q(gs, "escort"))
	check(gs.flag("pens_escort") != 0)
	eq(msgs.size(), 1)
	var lost_msgs := Escort.walk(gs, 72.0)
	check(gs.escort["n"] < 60, "a bad walker loses people on the road")
	check(lost_msgs.size() >= 2 and lost_msgs.size() <= 3, "a roll a day for three days, most of them lost")
	eq(int(gs.escort["n"]) + int(gs.escort["lost"]), 60, "every one accounted for")


func test_a_good_walker_and_a_broken_trail_lose_fewer() -> void:
	var lost := func(survival: int, easy: bool) -> int:
		var total := 0
		for seed in range(40):
			var gs := _gs()
			gs.dice.reseed(seed)
			gs.player.skill_bonus["survival"] = survival - gs.player.skill("survival")
			gs.set_flag("pens_out", 60)
			if easy:
				gs.set_flag("pens_easy")
			Escort.start(gs, "pens", "brigodunon")
			Escort.walk(gs, 24.0 * 8)
			total += int(gs.escort.get("lost", 0)) if Escort.active(gs) else 60
		return total
	var poor: int = lost.call(10, false)
	var good: int = lost.call(80, false)
	var poor_boats: int = lost.call(10, true)
	check(good < poor, "Survival keeps them together (%d < %d)" % [good, poor])
	check(poor_boats < poor, "the boats break the trail (%d < %d)" % [poor_boats, poor])


func test_arriving_delivers_them() -> void:
	var gs := _gs()
	gs.set_flag("pens_out", 60)
	Escort.start(gs, "pens", "carnute_forest")
	eq(Escort.arrive(gs, "brigodunon"), [], "not there")
	check(Escort.active(gs))
	var msgs := Escort.arrive(gs, "carnute_forest")
	check(not Escort.active(gs))
	eq(gs.flag("pens_at_carnute_forest"), 1)
	eq(gs.flag("pens_saved"), 60)
	check(gs.flag("pens_escort") == 0 and gs.flag("pens_done") != 0)
	eq(msgs.size(), 1)


func test_too_long_on_the_road_and_they_scatter() -> void:
	var gs := _gs()
	gs.player.skill_bonus["survival"] = 200
	gs.set_flag("pens_out", 60)
	gs.set_quest("pens", "escort")
	Escort.start(gs, "pens", "brigodunon")
	gs.advance((Escort.MAX_DAYS + 1) * 1440)
	Escort.walk(gs, 1.0)
	check(not Escort.active(gs), "scattered")
	check(gs.flag("pens_scattered") != 0)
	eq(gs.flag("pens_saved"), 20, "a third get clear")
	eq(gs.quest_stage("pens"), "done_scattered")
	eq(gs.quest_status("pens"), "done")


func test_losing_everyone_fails_the_quest() -> void:
	var gs := _gs()
	gs.player.skill_bonus["survival"] = -200
	gs.set_flag("pens_out", 3)
	gs.set_quest("pens", "escort")
	Escort.start(gs, "pens", "brigodunon")
	Escort.walk(gs, 24.0 * 10)
	check(not Escort.active(gs))
	eq(gs.quest_stage("pens"), "done_lost")
	eq(gs.quest_status("pens"), "failed")


func test_the_escort_survives_a_save() -> void:
	var gs := _gs()
	gs.set_flag("pens_out", 45)
	Escort.start(gs, "pens", "bibracte")
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())))
	check(Escort.active(back))
	eq(int(back.escort["n"]), 45)
	eq(String(back.escort["to"]), "bibracte")
	var w := WorldData.load_world()
	check(Escort.panel_line(back, w).contains("Bibracte"), Escort.panel_line(back, w))


func test_stamps_tokens_and_conditions() -> void:
	var gs := _gs()
	Dialogue.apply(gs, ["stamp seen_it"])
	eq(gs.flag("seen_it"), gs.day())
	check(_q(gs, "since seen_it >= 0") and not _q(gs, "since seen_it >= 1"))
	gs.advance(3 * 1440)
	check(_q(gs, "since seen_it >= 3"))
	check(not _q(gs, "since never_set >= 0"), "an unstamped flag is never 'since'")
	check(not _q(gs, "known pens"))
	gs.known_locations.append("pens")
	check(_q(gs, "known pens"))
	gs.set_flag("pens_saved", 37)
	eq(Dialogue.fill(gs, "Day {day}, {flag pens_saved} saved."), "Day %d, 37 saved." % gs.day())


# --- The overseer ---------------------------------------------------------------------------

func test_buying_one_person() -> void:
	var gs := _gs()
	gs.player.silver = 500
	var st := _open(gs, "pens_overseer")
	_pick(gs, st, "I'm buying.")
	_pick(gs, st, "The Cadurcan.")
	check(gs.player.silver < 500)
	check(gs.flag("cadurcan_bought") != 0)
	check(not _present(gs).has("pens_cadurcan"), "he walks home")
	check(_present(gs).has("pens_boy"), "the rest stay")
	eq(gs.flag("pens_open"), 0, "buying one doesn't open the fence")


func test_buying_everyone_ruins_you_and_opens_the_fence() -> void:
	var gs := _gs()
	gs.player.silver = 400
	var st := _open(gs, "pens_overseer")
	_pick(gs, st, "I'm buying.")
	_pick(gs, st, "All of them.")
	check(not _has(st, "Pay it."), "four hundred isn't enough")
	gs.player.silver = 3000
	st = _open(gs, "pens_overseer")
	_pick(gs, st, "I'm buying.")
	_pick(gs, st, "All of them.")
	_pick(gs, st, "Pay it.")
	check(gs.player.silver < 2000, "it costs more than a thousand")
	eq(gs.flag("pens_out"), 60)
	check(gs.flag("pens_open") != 0)
	check(_actions(st).has("leave_all pens_captives"))
	eq(_due(gs, "quiet_dialogues"), ["pens_where"], "and then: where?")


func test_the_price_doubles_once_the_aedui_go_over() -> void:
	var gs := _gs()
	var before := Prices.named(gs, "pens_all")
	gs.set_flag("aedui_defected")
	eq(Prices.named(gs, "pens_all"), before * 2)


func test_statius_writes_an_order_and_it_opens_the_fence() -> void:
	var gs := _gs()
	gs.player.inventory.add("vettius_seal", 1)
	var st := _open(gs, "pens_deserter")
	_pick(gs, st, "Could you write an order of the house")
	_pick(gs, st, "Do it.")
	check(gs.player.inventory.count("pens_order") == 1, "a forged order")
	st = _open(gs, "pens_overseer")
	_pick(gs, st, "Orders from the house.")
	check(gs.flag("pens_forged") != 0 and gs.flag("pens_open") != 0)
	eq(gs.player.inventory.count("pens_order"), 0, "he keeps it")
	eq(gs.flag("pens_out"), 60)


func test_writing_it_yourself_is_a_latin_roll() -> void:
	var gs := _gs()
	gs.player.inventory.add("vettius_seal", 1)
	gs.player.skill_bonus["latin"] = -100
	_unlucky(gs)
	var st := _open(gs, "pens_overseer")
	_pick(gs, st, "I have orders from the house.")
	_pick(gs, st, "Watch him read it.")
	check(gs.flag("pens_order_tried") != 0)
	check(gs.flag("pens_open") == 0, "a clumsy forgery fails")
	st = _open(gs, "pens_overseer")
	check(not _has(st, "orders from the house"), "and he won't look at another")


func test_turning_the_stock_to_dannotalos_then_joining_him() -> void:
	var gs := _gs()
	gs.set_flag("dan_offer")
	gs.player.inventory.add("aeduan_letter", 1)
	var st := _open(gs, "pens_overseer")
	_pick(gs, st, "Your lord wants this stock")
	_pick(gs, st, "Show him Dannotalos's letter")
	check(gs.flag("pens_dannotalos") != 0)
	eq(gs.quest_stage("pens"), "turned")
	eq(gs.quest_stage("house_vettius"), "stock_dannotalos")
	gs.set_flag("dan_met")
	var d := _open(gs, "bib_dannotalos")
	_pick(gs, d, "Your overseer at the Pens holds the stock")
	_pick(gs, d, "Make me your partner.")
	check(gs.flag("dan_partner") != 0)
	eq(gs.quest_stage("pens"), "done_dannotalos")
	eq(gs.quest_stage("partner"), "done_partner")
	eq(gs.quest_stage("brig_line"), "done_partner")


func test_a_failed_word_for_dannotalos_needs_his_mark_next_time() -> void:
	var gs := _gs({"PRE": 1})
	gs.player.skill_bonus["speech"] = -100
	gs.set_flag("dan_offer")
	_unlucky(gs)
	var st := _open(gs, "pens_overseer")
	_pick(gs, st, "Your lord wants this stock")
	_pick(gs, st, "Ask him yourself")
	check(gs.flag("pens_dannotalos") == 0)
	st = _open(gs, "pens_overseer")
	check(not _has(st, "Your lord wants this stock"), "no second try without his mark")


func test_taking_the_overseers_job_is_joining() -> void:
	var gs := _gs()
	var st := _open(gs, "pens_overseer")
	check(not _has(st, "The house wants its own man"), "only for the house's factor")
	gs.set_flag("house_factor")
	st = _open(gs, "pens_overseer")
	_pick(gs, st, "The house wants its own man")
	_pick(gs, st, "Take the tally.")
	check(gs.flag("pens_kept") != 0)
	eq(gs.quest_stage("pens"), "done_overseer")
	eq(gs.quest_stage("house_vettius"), "stock_kept")
	# ...and the master can still open his own fence.
	st = _open(gs, "pens_overseer")
	_pick(gs, st, "Open the pen. All of them.")
	check(gs.flag("pens_open") != 0 and gs.flag("pens_turncoat") != 0)


func test_selling_the_plan_and_the_runaway() -> void:
	var gs := _gs()
	gs.set_flag("pens_plan_heard")
	gs.set_flag("runaway_met")
	var st := _open(gs, "pens_overseer")
	var honor := gs.honor
	_pick(gs, st, "Some of your stock mean to run.")
	check(gs.flag("pens_sold_plan") != 0 and gs.honor < honor)
	check(not _present(gs).has("pens_counter") and not _present(gs).has("pens_cadurcan"), "down on the first barge")
	_pick(gs, st, "The Germans at the camp have one of yours.")
	check(gs.flag("runaway_sold") != 0)
	check(_present(gs).has("pens_mandubian"), "back in the fence")
	var camp: Array = []
	for a in DB.map_def("germanic_camp")["actors"]:
		if a["uid"] == "camp_runaway":
			camp = a["unless_flag"]
	check(camp.has("runaway_sold"), "and gone from the camp")


func test_drawing_on_the_overseer_shows_the_odds_first() -> void:
	var gs := _gs()
	var st := _open(gs, "pens_overseer")
	_pick(gs, st, "Open the pen. Now.")
	check(_has(st, "I've thought about it."), "a way back")
	_pick(gs, st, "Then come on.")
	check(_actions(st).has("fight_all pens_guard"), str(_actions(st)))


# --- Mageta and the night ---------------------------------------------------------------------

func test_mageta_counts_the_days() -> void:
	var gs := _gs()
	var st := _open(gs, "pens_counter")
	check(str(st["page"]["text"]).contains("Night %d" % gs.day()), str(st["page"]["text"]))


func test_mageta_trusts_ritumaross_word() -> void:
	var gs := _gs()
	_open(gs, "pens_cadurcan")
	var st := _open(gs, "pens_counter")
	_pick(gs, st, "How do they keep you?")
	_pick(gs, st, "Ritumaros knows me.")
	check(gs.flag("pens_counted") != 0 and gs.flag("pens_key_heard") != 0 and gs.flag("pens_plan_heard") != 0)


func test_the_chain_is_for_the_night() -> void:
	var gs := _gs()
	_to_day(gs)
	var st := _open(gs, "pens_chain")
	eq(st["page"]["choices"].size(), 0, "nothing to do by day")


func test_night_breakout_with_the_key_and_the_boats() -> void:
	var gs := _gs()
	gs.player.skill_bonus["sneak"] = 200
	gs.player.inventory.add("pens_key", 1)
	gs.set_flag("pens_watch_gone")
	gs.set_quest("wages", "done_aside", "done")
	_to_night(gs)
	var st := _open(gs, "pens_chain")
	_pick(gs, st, "Open the padlocks with the overseer's key.")
	check(not _has(st, "under the Germans' noses"), "no Germans at the gate")
	_pick(gs, st, "Lead them out by the landing gate")
	check(gs.flag("pens_open") != 0)
	eq(gs.flag("pens_out"), 60)
	_pick(gs, st, "Put them across the river")
	check(gs.flag("pens_easy") != 0, "the trail is broken")


func test_with_the_germans_on_the_gate_it_is_much_harder() -> void:
	var chance_out := func(g: GameState) -> int:
		g.player.inventory.add("pens_key", 1)
		_to_night(g)
		var st := _open(g, "pens_chain")
		_pick(g, st, "Open the padlocks")
		for ch in st["page"]["choices"]:
			return int(ch.get("chance", -1))
		return -1
	var hard := _gs()
	var hard_chance: int = chance_out.call(hard)
	var easy := _gs()
	easy.set_flag("pens_watch_gone")
	easy.set_quest("wages", "done_home", "done")
	easy.set_flag("pens_counted")
	var easy_chance: int = chance_out.call(easy)
	check(hard_chance >= 0 and easy_chance >= 0, "both are rolls")
	eq(easy_chance - hard_chance, 50, "no Germans and Mageta's count: +50 (%d vs %d)" % [easy_chance, hard_chance])


func test_caught_at_the_gate_has_ways_out() -> void:
	var gs := _gs()
	gs.player.silver = 100
	gs.player.inventory.add("pens_key", 1)
	gs.player.skill_bonus["sneak"] = -200
	_to_night(gs)
	var st := _open(gs, "pens_chain")
	_pick(gs, st, "Open the padlocks")
	_unlucky(gs)
	_pick(gs, st, "Lead them out")
	check(gs.flag("pens_caught") != 0, "caught")
	for way in ["run for the trees", "Bodocnos's orders", "forty silver", "Fight."]:
		check(_has(st, way), "can " + way)
	_pick(gs, st, "forty silver")
	check(gs.flag("pens_open") != 0, "paid off, they go")
	eq(gs.player.silver, 60)


func test_a_failed_lock_costs_the_night() -> void:
	var gs := _gs()
	gs.player.skill_bonus["locks"] = -200
	_unlucky(gs)
	_to_night(gs)
	var st := _open(gs, "pens_chain")
	_pick(gs, st, "Work the padlocks")
	check(not _q(gs, "night"), "it's morning")
	check(gs.flag("pens_open") == 0)


func test_burning_it() -> void:
	var gs := _gs()
	_to_night(gs)
	var st := _open(gs, "pens_fire")
	_pick(gs, st, "Fire it.")
	check(gs.flag("pens_burned") != 0 and gs.flag("pens_done") != 0)
	eq(gs.quest_stage("pens"), "done_burned")
	eq(gs.quest_stage("house_vettius"), "stock_burned")
	eq(gs.flag("pens_saved"), 40, "not all of them")
	eq(_due(gs, "quiet_dialogues"), [], "nobody to lead")


# --- Allies and the storm -----------------------------------------------------------------------

func test_sending_for_whoever_owes_you() -> void:
	var gs := _gs()
	var st := _open(gs, "pens_approach")
	check(not _has(st, "Send"), "nobody to send for")
	gs.set_flag("germans_hired")
	gs.set_flag("riders_hired")
	gs.set_flag("brig_rising")
	st = _open(gs, "pens_approach")
	check(_has(st, "Theudo's band") and _has(st, "Haldo's riders") and _has(st, "young men"))
	var day := gs.day()
	_pick(gs, st, "Theudo's band")
	check(gs.flag("pens_germans_here") != 0 and gs.flag("germans_used") != 0)
	eq(gs.day(), day + 1, "a day")
	check(_actions(st).is_empty(), "the move waits for the choice")
	_pick(gs, st, "Go down to them.")
	check(_actions(st).has("travel pens rally"))
	check(_present(gs).has("pens_theudo"))
	st = _open(gs, "pens_approach")
	check(not _has(st, "Theudo's band"), "once")
	# After the Volcae raid the young men are gone south.
	gs.set_flag("volcae_raid")
	st = _open(gs, "pens_approach")
	check(not _has(st, "young men"))


func test_storming_with_theudo_takes_every_called_group() -> void:
	var gs := _gs()
	gs.set_flag("pens_germans_here")
	gs.set_flag("pens_riders_here")
	var st := _open(gs, "pens_theudo")
	_pick(gs, st, "Now.")
	var acts := _actions(st)
	check(acts.has("ally_all camp_germans") and acts.has("ally_all riders"), str(acts))
	check(not acts.has("ally_all brigodunon"), "not those who weren't called")
	_pick(gs, st, "Go with them.")
	check(_actions(st).has("fight_all pens_guard"))


func test_after_the_storm_the_fence_opens() -> void:
	var gs := _gs()
	gs.set_flag("beaten_pens_guard")
	eq(_due(gs, "quiet_dialogues"), ["pens_after"])
	_open(gs, "pens_after")
	eq(gs.flag("pens_out"), 60)
	eq(_due(gs, "quiet_dialogues"), ["pens_where"])


func test_the_mob_loses_some_in_the_crush() -> void:
	var gs := _gs()
	gs.set_flag("cabillonum_riot")
	check(_present(gs).has("pens_mob1"), "the town comes down the road after the riot")
	gs.player.skill_bonus["speech"] = 200
	var st := _open(gs, "pens_mob")
	_pick(gs, st, "The house's silver is in the overseer's hut.")
	check(_actions(st).has("ally_all aedui_mob"))
	gs.set_flag("beaten_pens_guard")
	_open(gs, "pens_after")
	eq(gs.flag("pens_out"), 45)


func test_the_unpaid_germans_claim_the_people() -> void:
	var gs := _gs({"PRE": 1})
	gs.player.skill_bonus["speech"] = -200
	Dialogue.apply(gs, ["stamp germans_turned"])
	check(_present(gs).has("pens_raider1"), "they're waiting in the trees")
	var st := _open(gs, "pens_raiders")
	_pick(gs, st, "With you. Now.")
	check(gs.flag("pens_raid_joined") != 0)
	gs.set_flag("beaten_pens_guard")
	st = _open(gs, "pens_after")
	check(_has(st, "the arithmetic") or str(st["page"]["text"]).contains("arithmetic"))
	_pick(gs, st, "Take them, then.")
	check(gs.flag("pens_plundered") != 0)
	eq(gs.quest_stage("pens"), "done_plundered")
	eq(gs.quest_status("pens"), "failed")
	eq(gs.quest_stage("house_vettius"), "stock_plundered")


func test_paying_the_germans_keeps_the_people() -> void:
	var gs := _gs()
	gs.player.silver = 500
	Dialogue.apply(gs, ["stamp germans_turned", "set pens_raid_joined", "set beaten_pens_guard"])
	var st := _open(gs, "pens_after")
	_pick(gs, st, "Here's a month's wages")
	check(gs.flag("pens_open") != 0 and gs.flag("pens_plundered") == 0)


func test_the_germans_get_there_first_after_eight_days() -> void:
	var gs := _gs()
	Dialogue.apply(gs, ["stamp germans_turned"])
	eq(_due(gs, "arrive_dialogues"), ["pens_first"], "early: they're waiting")
	gs.advance(8 * 1440)
	eq(_due(gs, "arrive_dialogues")[0], "pens_plundered", "late: they've been")
	var st := _open(gs, "pens_plundered")
	eq(gs.quest_stage("pens"), "done_plundered")
	check(not _present(gs).has("pens_overseer") and not _present(gs).has("pens_cap1"))
	_pick(gs, st, "Go on.")
	check(_actions(st).has("travel pens start"), "the map reloads empty")
	# Out first, and they find nothing.
	gs = _gs()
	Dialogue.apply(gs, ["stamp germans_turned", "set pens_done"])
	gs.advance(9 * 1440)
	check(not _due(gs, "arrive_dialogues").has("pens_plundered"))


# --- Where they go -----------------------------------------------------------------------------

func test_where_depends_on_what_you_know_and_who_said_yes() -> void:
	var gs := _gs()
	gs.set_flag("pens_out", 60)
	gs.set_flag("pens_open")
	var st := _open(gs, "pens_where")
	check(not _has(st, "druids' grove"), "you have to know the way")
	check(_has(st, "Bibracte."), "Bibracte is offered")
	_pick(gs, st, "Bibracte.")
	check(not Escort.active(gs), "but not before the Aedui go over")
	check(not _has(st, "Our elders have said"), "Brigodunon hasn't said yes")
	gs.known_locations.append("carnute_forest")
	gs.set_flag("aedui_defected")
	gs.set_flag("pens_brig_yes")
	st = _open(gs, "pens_where")
	check(_has(st, "druids' grove") and _has(st, "at war with Rome now") and _has(st, "Our elders have said"))


func test_leading_them_to_the_grove_and_arriving() -> void:
	var gs := _gs()
	gs.known_locations.append("carnute_forest")
	gs.set_flag("pens_out", 60)
	gs.set_flag("pens_open")
	var st := _open(gs, "pens_where")
	_pick(gs, st, "druids' grove")
	check(Escort.active(gs))
	eq(String(gs.escort["to"]), "carnute_forest")
	eq(gs.quest_stage("pens"), "escort")
	eq(gs.quest_stage("house_vettius"), "stock_freed")
	check(gs.flag("pens_led") != 0 and gs.flag("pens_open") == 0)
	eq(_due(gs, "quiet_dialogues"), [], "asked once")
	check(not _present(gs).has("pens_cap1"), "the fence is empty")
	Escort.arrive(gs, "carnute_forest")
	var due := false
	for e in DB.map_def("carnute_forest")["arrive_dialogues"]:
		due = due or (e["id"] == "pens_grove" and Dialogue.all_true(gs, e["if"]))
	check(due, "the grove's scene is due")
	var g := _open(gs, "for_pens")
	eq(gs.quest_stage("pens"), "done_grove")
	eq(gs.quest_status("pens"), "done")
	check(str(g["page"]["text"]).contains("60 of them"), str(g["page"]["text"]))


func test_scattering_them_here() -> void:
	var gs := _gs()
	gs.set_flag("pens_out", 45)
	gs.set_flag("pens_open")
	var st := _open(gs, "pens_where")
	_pick(gs, st, "Scatter.")
	eq(gs.quest_stage("pens"), "done_scattered")
	eq(gs.flag("pens_saved"), 15)
	check(not Escort.active(gs))


func test_vellaunos_says_yes_if_brigodunon_rose() -> void:
	var gs := _gs()
	gs.set_flag("act1_done")
	gs.set_flag("brig_rising")
	var st := _open(gs, "brig_vellaunos")
	check(not _has(st, "sixty people"), "not before you've seen the Pens")
	gs.set_flag("pens_seen")
	st = _open(gs, "brig_vellaunos")
	_pick(gs, st, "sixty people")
	check(gs.flag("pens_brig_yes") != 0)


func test_a_village_that_kept_faith_needs_convincing() -> void:
	var gs := _gs()
	gs.set_flag("act1_done")
	gs.set_flag("brig_faith")
	gs.set_flag("pens_seen")
	var st := _open(gs, "brig_vellaunos")
	_pick(gs, st, "sixty people")
	check(gs.flag("pens_brig_yes") == 0, "not straight away")
	check(not _has(st, "Then let it be my reason"), "the Honor route needs Honor")
	gs.honor = 25
	gs.flags.erase("pens_brig_asked")
	st = _open(gs, "brig_vellaunos")
	_pick(gs, st, "sixty people")
	_pick(gs, st, "Then let it be my reason")
	check(gs.flag("pens_brig_yes") != 0)


func test_home_to_brigodunon() -> void:
	var gs := _gs()
	gs.set_flag("pens_brig_yes")
	gs.set_flag("pens_out", 60)
	gs.set_flag("pens_open")
	var st := _open(gs, "pens_where")
	_pick(gs, st, "Our elders have said")
	eq(String(gs.escort["to"]), "brigodunon")
	Escort.arrive(gs, "brigodunon")
	_open(gs, "brig_pens")
	eq(gs.quest_stage("pens"), "done_brig")
	check(gs.flag("brig_newcomers") != 0)


# --- A whole route ------------------------------------------------------------------------------

func test_a_whole_night_route_from_the_rumor_to_the_grove() -> void:
	var gs := _gs()
	gs.player.skill_bonus["sneak"] = 200
	gs.player.skill_bonus["survival"] = 200
	gs.known_locations.append("carnute_forest")
	var st := _open(gs, "cab_boatman")
	_pick(gs, st, "Where does the house load its cargo?")
	_open(gs, "pens_arrive")
	# Ritumaros vouches; Mageta tells the watch and where the key hangs.
	_open(gs, "pens_cadurcan")
	st = _open(gs, "pens_counter")
	_pick(gs, st, "How do they keep you?")
	_pick(gs, st, "Ritumaros knows me.")
	# The key from the peg (the container), at night.
	gs.player.inventory.add("pens_key", 1)
	_to_night(gs)
	st = _open(gs, "pens_chain")
	_pick(gs, st, "Open the padlocks")
	_pick(gs, st, "Wait for Mageta's second watch")
	_pick(gs, st, "Put them across the river")
	st = _open(gs, "pens_where")
	_pick(gs, st, "druids' grove")
	Escort.walk(gs, 24.0 * 6)
	check(Escort.active(gs), "six days on the road")
	Escort.arrive(gs, "carnute_forest")
	_open(gs, "for_pens")
	eq(gs.quest_stage("pens"), "done_grove")
	check(gs.flag("pens_saved") >= 50, "a good walker on a broken trail keeps most of them (%d)" % gs.flag("pens_saved"))
