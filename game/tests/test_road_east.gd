extends TestCase
## A2.4, "The road east": the Bone Field (The God's Iron, The Keeper's Dog)
## and the Germanic camp (Wages, Haldo's Debt, The Way Home), played through
## the real dialogue files.


func _gs(attrs: Dictionary = {}) -> GameState:
	var gs := GameState.new()
	gs.player = CharacterSheet.create("Tester", attrs, ["speech", "blades", "sneak"])
	gs.dice.reseed(5)
	gs.advance(121 * 1440 + 10 * 60)
	return gs


func _open(gs: GameState, id: String) -> Dictionary:
	var d := Dialogue.load_dialogue(id)
	return {"dlg": d, "page": Dialogue.enter(gs, d, d["entry"])}


func _labels(st: Dictionary) -> String:
	return str(st["page"]["choices"].map(func(c): return str(c["text"])))


func _has(st: Dictionary, sub: String) -> bool:
	return _labels(st).contains(sub)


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


## Sits down at Theudo's fire and asks who pays.
func _camp(gs: GameState) -> Dictionary:
	var st := _open(gs, "camp_theudo")
	_pick(gs, st, "Who pays you?")
	return st


# --- World ----------------------------------------------------------------------

func test_both_places_are_hidden_until_heard_of() -> void:
	var w := WorldData.load_world()
	check(w.cell_for_map("bone_field") != Vector2i(-1, -1), "the Bone Field is on the map")
	check(w.cell_for_map("germanic_camp") != Vector2i(-1, -1), "the camp is on the map")
	for l in w.def["locations"]:
		if l["id"] in ["bone_field", "germanic_camp"]:
			check(l.get("hidden", false), "%s starts hidden" % l["id"])


func test_the_smith_and_the_boatman_point_the_way() -> void:
	var gs := _gs()
	var st := _open(gs, "bib_smith")
	_pick(gs, st, "Who's all this iron for?")
	_pick(gs, st, "Where do you get the iron")
	check(gs.known_locations.has("bone_field"), "the smith names the old field")
	var b := _open(gs, "cab_boatman")
	var guard := 0
	while not _has(b, "Who guards it on the way?") and guard < 4 and not b["page"]["end"]:
		guard += 1
		b["page"] = Dialogue.choose(gs, b["dlg"], b["page"]["node"], b["page"]["choices"][0]["index"])
	if _has(b, "Who guards it on the way?"):
		_pick(gs, b, "Who guards it on the way?")
		check(gs.known_locations.has("germanic_camp"), "the boatman knows who guards the Pens")


func test_paymaster_waits_for_the_forest_road() -> void:
	var gs := _gs()
	var encs: Array = WorldData.load_world().def["encounters"]
	gs.set_flag("wages_late")
	var far := WorldData.forced_encounter(encs, gs, Vector2i(8, 34))
	check(far.get("id", "") != "house_paymaster", "not at home in the Cadurci")
	var near := WorldData.forced_encounter(encs, gs, Vector2i(28, 13))
	eq(near.get("id", ""), "house_paymaster", "on the road to the camp")
	gs.set_flag("paymaster_done")
	check(WorldData.forced_encounter(encs, gs, Vector2i(28, 13)).get("id", "") != "house_paymaster", "only once")


# --- The God's Iron ---------------------------------------------------------------

func test_lore_scares_the_robbers_off() -> void:
	var gs := _gs()
	gs.player.skill_bonus["lore"] = 100
	var st := _open(gs, "bone_chief")
	eq(gs.quest_stage("god_iron"), "start")
	check(not _has(st, "Do you know whose iron"), "you have to ask first")
	_pick(gs, st, "What are you digging for?")
	_pick(gs, st, "Do you know whose iron")
	check(gs.flag("bone_scared") != 0 and gs.flag("bone_robbers_gone") != 0)
	eq(gs.quest_stage("god_iron"), "done_scared")
	eq(gs.quest_status("god_iron"), "done")
	check(st["page"]["actions"].has("leave_all bone_robbers"), str(st["page"]["actions"]))


func test_buying_the_iron_is_a_crime() -> void:
	var gs := _gs()
	gs.player.silver = 200
	var st := _open(gs, "bone_chief")
	_pick(gs, st, "What are you digging for?")
	_pick(gs, st, "Sell it to me.")
	_pick(gs, st, "Done. Here's your silver.")
	check(gs.player.silver < 200, "paid")
	check(gs.flag("iron_bought") != 0 and gs.flag("brig_iron") != 0)
	eq(gs.quest_stage("god_iron"), "done_bought")


func test_threat_starts_the_fight() -> void:
	var gs := _gs()
	var st := _open(gs, "bone_chief")
	_pick(gs, st, "What are you digging for?")
	_pick(gs, st, "Get off this field.")
	_pick(gs, st, "Five of you")
	check(st["page"]["actions"].has("fight_all bone_robbers"), str(st["page"]["actions"]))


func test_after_the_fight_the_field_decides_the_iron() -> void:
	var gs := _gs()
	gs.set_flag("beaten_bone_robbers")
	gs.set_quest("god_iron", "start")
	var st := _open(gs, "bone_after")
	eq(gs.quest_stage("god_iron"), "done_driven")
	check(not _has(st, "Brigodunon's forge"), "no forge to send it to yet")
	_pick(gs, st, "Carry the iron back")
	check(gs.flag("iron_returned") != 0)


func test_the_quiet_scenes_match_the_flags() -> void:
	var def := DB.map_def("bone_field")
	var gs := _gs()
	var due := func(g: GameState) -> Array:
		var out: Array = []
		for e in def["quiet_dialogues"]:
			if Dialogue.all_true(g, e.get("if", [])):
				out.append(e["id"])
		return out
	eq(due.call(gs), [], "nothing at first")
	gs.set_flag("beaten_bone_robbers")
	eq(due.call(gs), ["bone_after"], "after the fight")
	gs.set_flag("bone_robbers_gone")
	eq(due.call(gs), [], "and not again")
	gs = _gs()
	gs.set_flag("bone_scared")
	gs.set_flag("bone_robbers_gone")
	eq(due.call(gs), ["bone_after_scared"], "after they run")


func test_the_sworn_digger_and_the_tally_make_evidence() -> void:
	var gs := _gs()
	gs.player.skill_bonus["speech"] = 100
	var st := _open(gs, "bone_dying")
	_pick(gs, st, "Take it.")
	check(gs.player.inventory.count("robbers_tally") == 1, "the tally")
	var v := _open(gs, "bone_sick")
	for ch in v["page"]["choices"]:
		if str(ch["text"]).contains("The priests judge"):
			v["page"] = Dialogue.choose(gs, v["dlg"], v["page"]["node"], ch["index"])
			break
	var guard := 0
	while not v["page"]["end"] and guard < 5 and gs.flag("robber_sworn") == 0:
		guard += 1
		v["page"] = Dialogue.choose(gs, v["dlg"], v["page"]["node"], v["page"]["choices"][0]["index"])
	check(gs.flag("robber_sworn") != 0, "Vepos swears")
	check(gs.flag("iron_tally") != 0, "evidence")
	eq(gs.quest_stage("god_iron"), "evidence")
	# Esugenos judges it.
	var dr := _open(gs, "bib_druid")
	_pick(gs, dr, "brought you the iron out of the Bone Field")
	check(gs.flag("dannotalos_interdicted") != 0, "Dannotalos interdicted")
	eq(gs.quest_stage("god_iron"), "done_judged")
	check(gs.flag("player_interdicted") == 0, "the player's hands are clean")


func test_bought_iron_comes_back_on_you() -> void:
	var gs := _gs()
	gs.set_flag("iron_tally")
	gs.set_flag("iron_bought")
	gs.set_quest("god_iron", "done_bought", "done")
	var dr := _open(gs, "bib_druid")
	_pick(gs, dr, "brought you the iron out of the Bone Field")
	check(gs.flag("player_interdicted") != 0, "the druid hears where it went")


# --- The Keeper's Dog -------------------------------------------------------------

func test_bread_wins_the_dog() -> void:
	var gs := _gs()
	gs.player.inventory.add("bread", 1)
	var st := _open(gs, "bone_dog")
	eq(gs.quest_stage("keeper_dog"), "start")
	_pick(gs, st, "hold out a piece of bread")
	_pick(gs, st, "Come on, then.")
	eq(gs.quest_stage("keeper_dog"), "done_fed")
	_pick(gs, st, "Good dog.")
	check(st["page"]["actions"].has("join"), str(st["page"]["actions"]))


func test_burying_the_keeper_wins_the_dog() -> void:
	var gs := _gs()
	var st := _open(gs, "bone_dog")
	_pick(gs, st, "Your master needs burying")
	_pick(gs, st, "Lay him in the ground")
	eq(gs.quest_stage("keeper_dog"), "done_buried")
	check(gs.flag("keeper_buried") != 0)


func test_the_dog_is_a_pet() -> void:
	var t := DB.npc_template("keeper_dog")
	check(t.get("companion", {}).get("pet", false), "doesn't count against the cap")


# --- Wages ----------------------------------------------------------------------

func test_theudo_makes_you_a_guest() -> void:
	var gs := _gs()
	_open(gs, "camp_theudo")
	check(gs.flag("camp_guest") != 0, "a guest at their fires")
	eq(gs.quest_stage("wages"), "start")
	var def := DB.map_def("germanic_camp")
	eq(String(def["hospitality"][0]["host"]), "camp_germans")


func test_outbid_the_house() -> void:
	var gs := _gs()
	gs.player.silver = 400
	var st := _camp(gs)
	eq(gs.quest_stage("wages"), "late")
	_pick(gs, st, "I'll pay your men a month")
	_pick(gs, st, "Here it is.")
	check(gs.flag("germans_hired") != 0)
	eq(gs.quest_stage("wages"), "done_outbid")
	check(gs.player.silver < 400)


func test_calling_the_credit_makes_wages_cheaper() -> void:
	var gs := _gs()
	var full := Prices.named(gs, "camp_wages")
	gs.set_flag("credit_called")
	check(Prices.named(gs, "camp_wages") < full, "the house's pay is later than ever")


func test_telling_them_needs_skill_before_the_news() -> void:
	var gs := _gs()
	var st := _open(gs, "camp_theudo")
	_pick(gs, st, "You should know what's coming")
	check(not _has(st, "I've been near the Roman lines"), "no Latin, no news")
	check(gs.flag("germans_home") == 0)


func test_telling_them_sends_them_home() -> void:
	var gs := _gs()
	gs.player.skill_bonus["latin"] = 100
	var st := _open(gs, "camp_theudo")
	_pick(gs, st, "You should know what's coming")
	_pick(gs, st, "I've been near the Roman lines")
	check(gs.flag("germans_home") != 0)
	eq(gs.quest_stage("wages"), "done_home")
	check(gs.flag("runaway_freed") != 0, "they leave the captive behind")


func test_after_the_news_anyone_can_tell_them() -> void:
	var gs := _gs()
	gs.set_flag("german_horse")
	var st := _open(gs, "camp_theudo")
	_pick(gs, st, "You should know what's coming")
	_pick(gs, st, "To hunt men")
	eq(gs.quest_stage("wages"), "done_home")


func test_the_house_route_needs_the_house() -> void:
	var gs := _gs()
	var st := _open(gs, "camp_theudo")
	check(not _has(st, "the house's man here now"), "not a factor")
	gs.set_flag("house_factor")
	st = _open(gs, "camp_theudo")
	_pick(gs, st, "the house's man here now")
	eq(gs.quest_stage("wages"), "done_house")
	check(gs.honor < 0, "it costs honor")


func test_agilo_duel_then_result() -> void:
	var gs := _gs()
	var st := _camp(gs)
	_pick(gs, st, "What would it take")
	check(gs.flag("agilo_offer") != 0)
	var a := _open(gs, "camp_agilo")
	_pick(gs, a, "Yes.")
	check(a["page"]["actions"].has("duel camp_agilo agilo_beaten"), str(a["page"]["actions"]))
	# The duel is won; the result opens by itself at the next quiet moment.
	gs.set_flag("agilo_beaten")
	var def := DB.map_def("germanic_camp")
	var e: Dictionary = def["quiet_dialogues"][0]
	check(Dialogue.all_true(gs, e["if"]), "the result is due")
	_open(gs, "camp_agilo")
	eq(gs.quest_stage("wages"), "done_aside")
	check(not Dialogue.all_true(gs, e["if"]), "and only once")


func test_losing_to_agilo_has_no_rematch() -> void:
	var gs := _gs()
	var st := _camp(gs)
	_pick(gs, st, "What would it take")
	var a := _open(gs, "camp_agilo")
	_pick(gs, a, "Yes.")
	_open(gs, "camp_agilo")
	check(gs.flag("agilo_done") != 0)
	eq(gs.quest_status("wages"), "active", "still open: find another way")
	var again := _open(gs, "camp_agilo")
	check(not _has(again, "Yes."), "no second duel")


func test_robbing_the_paymaster() -> void:
	var gs := _gs({"PRE": 7})
	gs.set_flag("wages_late")
	gs.set_quest("wages", "late")
	var before := gs.player.silver
	var st := _open(gs, "enc_paymaster")
	_pick(gs, st, "The chest.")
	eq(gs.player.silver, before + 150, "the chest")
	check(gs.flag("germans_turned") != 0)
	eq(gs.quest_stage("wages"), "done_robbed")


func test_bribing_the_paymasters_guards() -> void:
	var gs := _gs()
	gs.player.silver = 60
	gs.set_quest("wages", "late")
	var st := _open(gs, "enc_paymaster")
	_pick(gs, st, "Sixty silver")
	eq(gs.player.silver, 150)
	eq(gs.quest_stage("wages"), "done_robbed")


func test_letting_the_paymaster_pass() -> void:
	var gs := _gs()
	gs.set_quest("wages", "late")
	var st := _open(gs, "enc_paymaster")
	_pick(gs, st, "I'm only passing")
	check(gs.flag("paymaster_done") != 0)
	eq(gs.quest_status("wages"), "active")
	check(st["page"]["actions"].has("leave_all house_pay"))


# --- Haldo's Debt -----------------------------------------------------------------

func test_haldo_is_only_there_if_you_lied() -> void:
	var def := DB.map_def("germanic_camp")
	var seen := {}
	for a in def["actors"]:
		seen[a["uid"]] = a.get("if_flag", "")
	eq(seen["haldo"], "ford_lied")
	eq(seen["camp_survivor"], "riders_recalled")


func test_owning_the_lie_to_haldo() -> void:
	var gs := _gs()
	gs.honor = 25
	var st := _open(gs, "camp_haldo")
	eq(gs.quest_stage("haldo_debt"), "start_lied")
	_pick(gs, st, "I lied to you. I did it for")
	eq(gs.quest_stage("haldo_debt"), "done_owned")


func test_paying_haldo() -> void:
	var gs := _gs()
	gs.player.silver = 100
	var st := _open(gs, "camp_haldo")
	_pick(gs, st, "Name it in silver")
	_pick(gs, st, "Pay him.")
	eq(gs.quest_stage("haldo_debt"), "done_paid")
	check(gs.player.silver < 100)


func test_dueling_haldo_squares_it_either_way() -> void:
	for won in [true, false]:
		var gs := _gs()
		var st := _open(gs, "camp_haldo")
		_pick(gs, st, "Settle it the old way")
		check(st["page"]["actions"].has("duel haldo haldo_beaten"), str(st["page"]["actions"]))
		if won:
			gs.set_flag("haldo_beaten")
		_open(gs, "camp_haldo")
		eq(gs.quest_stage("haldo_debt"), "done_fought", "won" if won else "lost")


func test_wido_talk_and_pay() -> void:
	var gs := _gs()
	gs.player.skill_bonus["speech"] = 100
	var st := _open(gs, "camp_survivor")
	eq(gs.quest_stage("haldo_debt"), "start_recalled")
	_pick(gs, st, "I didn't write that tablet")
	eq(gs.quest_stage("haldo_debt"), "done_owned")
	var gs2 := _gs()
	gs2.player.silver = 200
	var st2 := _open(gs2, "camp_survivor")
	_pick(gs2, st2, "There's nothing I can give back")
	_pick(gs2, st2, "Pay him.")
	eq(gs2.quest_stage("haldo_debt"), "done_paid")


func test_killing_haldos_band_is_done_dead() -> void:
	var gs := _gs()
	_open(gs, "camp_haldo")
	gs.set_flag("wiped_riders")
	var def := DB.map_def("germanic_camp")
	var due := ""
	for e in def["quiet_dialogues"]:
		if Dialogue.all_true(gs, e["if"]):
			due = e["dialogue"]
	eq(due, "camp_haldo_dead")
	_open(gs, due)
	eq(gs.quest_stage("haldo_debt"), "done_dead")


# --- The runaway --------------------------------------------------------------------

func test_buying_the_runaway() -> void:
	var gs := _gs()
	gs.player.silver = 100
	var st := _open(gs, "camp_runaway")
	_pick(gs, st, "I'll buy you from Theudo")
	_pick(gs, st, "Pay him.")
	check(gs.flag("runaway_freed") != 0)
	check(st["page"]["actions"].has("leave"))


func test_cutting_her_loose_only_at_night() -> void:
	var gs := _gs()
	var st := _open(gs, "camp_runaway")
	check(not _has(st, "cut the rope"), "not in daylight")
	_to_night(gs)
	st = _open(gs, "camp_runaway")
	gs.player.skill_bonus["sneak"] = 100
	_pick(gs, st, "cut the rope")
	_pick(gs, st, "Crawl down the horse lines")
	check((gs.flag("runaway_freed") != 0) != (gs.flag("runaway_caught") != 0), "freed or caught, not both")


# --- The Way Home -------------------------------------------------------------------

func test_gundo_joins_once_the_wages_are_settled() -> void:
	var gs := _gs()
	var st := _open(gs, "camp_gundo")
	check(not _has(st, "Come with me, then"), "not while the band is owed")
	gs.set_quest("wages", "done_outbid", "done")
	st = _open(gs, "camp_gundo")
	_pick(gs, st, "Come with me, then")
	eq(gs.quest_stage("way_home"), "start")
	_pick(gs, st, "Let's go.")
	check(st["page"]["actions"].has("join"))


func test_gundo_is_not_sent_home_with_the_band() -> void:
	var t := DB.npc_template("gundo")
	check(t["faction"] != "camp_germans", "leave_all camp_germans doesn't take him")
	check(t.get("companion", {}).get("deeds", {}).has("freed_captives"), "he likes it")
