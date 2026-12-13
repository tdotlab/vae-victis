extends "res://tests/test_case.gd"
## Act III, the harvest (A3.5): the distribution under the rampart, the
## exemption, the soldiers, Cintillus, Dannotalos, the law and the money
## against the house, the house's pen, and the player in the counting pen.


func _gs(attrs: Dictionary = {}) -> GameState:
	var gs := GameState.new()
	gs.player = CharacterSheet.create("Tester", attrs, ["speech", "sneak", "latin"])
	gs.dice.reseed(7)
	while gs.day() < 285:
		gs.advance(360)
	while gs.hour() != 10:
		gs.advance(60)
	gs.set_flag("alesia_begun")
	gs.set_flag("lines_begun")
	gs.set_flag("alesia_fallen")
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


func _night(gs: GameState) -> void:
	gs.advance(60)
	while gs.hour() != 22:
		gs.advance(60)


func _caught(gs: GameState) -> void:
	for g in ["band", "levy", "dubnacos"]:
		gs.set_flag("folk_" + g, 8)


func test_the_world_goes_to_the_harvest() -> void:
	var w := WorldData.load_world()
	for l in w.locations:
		if l["id"] == "alesia":
			eq(l["map_by_flag"][0]["flag"], "alesia_fallen")
			eq(l["map_by_flag"][0]["map"], "alesia_harvest")
	var m := MapData.from_def(DB.map_def("alesia_harvest"))
	for mk in ["start", "world", "pen", "hv_chest", "hpen_in", "hp1", "raid_allies"]:
		check(m.mark_cells(mk).size() > 0, "the harvest has " + mk)
	var d := Dialogue.load_dialogue("al_last_council")
	check(str(d).find("capture alesia_harvest pen alesia_harvest hv_chest") >= 0, "a captive player goes to the counting pen")


func test_actor_conditions_say_who_stands_where() -> void:
	var gs := _gs()
	var by: Dictionary = {}
	for e in DB.map_def("alesia_harvest")["actors"]:
		by[e["uid"]] = e
	check(not Dialogue.all_true(gs, by["hv_s_band"].get("if", [])), "no optio without the band on his rope")
	_caught(gs)
	check(Dialogue.all_true(gs, by["hv_s_band"]["if"]), "the optio holds the band")
	check(Dialogue.all_true(gs, by["hv_s_levy"]["if"]))
	check(Dialogue.all_true(gs, by["hv_s_dub"]["if"]))


func test_a_weak_house_breaks_and_a_strong_one_bids() -> void:
	var gs2 := GameState.new()
	gs2.player = CharacterSheet.create("T", {}, [])
	gs2.set_flag("credit_called")
	gs2.set_flag("pens_freed")
	_to_day(gs2, 287)
	check(gs2.flag("house_broken") > 0, "credit called and pens freed break the house")
	eq(gs2.flag("house_bidding"), 0, "a broken house doesn't bid")
	var gs3 := GameState.new()
	gs3.player = CharacterSheet.create("T", {}, [])
	gs3.set_flag("pens_freed")
	_to_day(gs3, 285)
	check(gs3.flag("house_bidding") > 0, "one blow isn't enough; the house bids")


func test_the_sale_sends_them_south_or_to_the_house() -> void:
	var gs := _gs()
	_caught(gs)
	gs.set_flag("folk_self", 7)
	gs.set_flag("house_broken")
	_to_day(gs, 287)
	eq(gs.flag("folk_band"), 9, "no house bidding: south")
	var h := _gs()
	_caught(h)
	h.set_flag("house_bidding")
	_to_day(h, 287)
	eq(h.flag("folk_band"), 14, "the house buys")
	_to_day(h, 291)
	eq(h.flag("folk_levy"), 9, "and sends south what nobody buys back")


func test_the_exemption_with_a_case() -> void:
	var gs := _gs()
	_caught(gs)
	gs.set_flag("relief_joined")
	gs.set_flag("levy_pledged")
	gs.set_flag("luct_word")
	gs.player.silver = 30
	var st := _open(gs, "hv_tribune")
	_pick(gs, st, "Cadurci. They're Arverni")
	_pick(gs, st, "That's Arverni")
	_pick(gs, st, "thirty")
	eq(gs.player.silver, 0)
	for g in ["band", "levy", "dubnacos"]:
		eq(gs.flag("folk_" + g), 7, g + " exempted")
	check(gs.flag("exempted") > 0)


func test_the_exemption_without_a_case_is_a_hard_roll() -> void:
	var gs := _gs()
	_caught(gs)
	gs.set_flag("folk_line", 11)
	var st := _open(gs, "hv_tribune")
	_pick(gs, st, "Cadurci. They're Arverni")
	check(not _has(st, "That's Arverni"), "no case, no automatic pass")
	check(_has(st, "Look at us"), "a long shot")
	_unlucky(gs)
	_pick(gs, st, "Look at us")
	check(gs.flag("ex_refused") > 0)
	eq(gs.flag("folk_band"), 8)


func test_buying_from_the_soldiers() -> void:
	var gs := _gs()
	_caught(gs)
	gs.player.silver = 100
	var st := _open(gs, "hv_soldier_band")
	_pick(gs, st, "100 silver")
	eq(gs.flag("folk_band"), 7)
	eq(gs.player.silver, 0)
	var b := _gs()
	_caught(b)
	b.set_flag("house_bidding")
	b.player.silver = 100
	st = _open(b, "hv_soldier_band")
	check(not _has(st, "100 silver"), "the house doubles the price")
	_with(b, "theron")
	st = _open(b, "hv_soldier_band")
	_pick(b, st, "Theron")
	_pick(b, st, "like we said")
	eq(b.flag("folk_band"), 7, "Theron halves it back")


func test_a_seen_thief_goes_in_the_pen() -> void:
	var gs := _gs()
	_caught(gs)
	_night(gs)
	_unlucky(gs)
	var st := _open(gs, "hv_soldier_levy")
	_pick(gs, st, "cut the rope")
	eq(gs.flag("folk_self"), 8)
	check(st["page"].get("actions", []).has("travel alesia_harvest pen"), "into the counting pen")
	_good(gs)
	var t := _gs()
	_caught(t)
	_night(t)
	_good(t)
	st = _open(t, "hv_soldier_levy")
	_pick(t, st, "cut the rope")
	eq(t.flag("folk_levy"), 7)


func test_cintillus_takes_one() -> void:
	var gs := _gs()
	_caught(gs)
	var st := _open(gs, "hv_cintillus")
	_pick(gs, st, "Dubnacos")
	eq(gs.flag("folk_dubnacos"), 7)
	st = _open(gs, "hv_cintillus")
	eq(st["page"]["choices"].size(), 0, "one, and only one")
	eq(gs.flag("folk_band"), 8)


func test_dannotalos_claims_them_as_aedui() -> void:
	var gs := _gs()
	_caught(gs)
	gs.set_flag("dan_partner")
	var st := _open(gs, "hv_dannotalos")
	_pick(gs, st, "Claim them as Aedui")
	for g in ["band", "levy", "dubnacos"]:
		eq(gs.flag("folk_" + g), 15, g + " owned by Dannotalos")


func test_the_law_voids_the_house() -> void:
	var gs := _gs()
	gs.player.inventory.add("master_book")
	gs.set_flag("folk_line", 11)
	gs.set_flag("house_bidding")
	gs.player.silver = 50
	var st := _open(gs, "hv_quaestor")
	_pick(gs, st, "master book")
	_pick(gs, st, "Fifty silver")
	check(gs.flag("house_void") > 0)
	eq(gs.flag("house_bidding"), 0)
	eq(gs.flag("folk_line"), 12, "the line is struck")
	eq(gs.quest_stage("brig_line"), "done_void")


func test_the_money_shuts_the_purse() -> void:
	var gs := _gs()
	gs.set_flag("credit_called")
	gs.set_flag("house_bidding")
	gs.player.inventory.add("book_pages")
	var st := _open(gs, "hv_demarchos")
	_pick(gs, st, "pages of his book")
	check(gs.flag("purse_shut") > 0)
	eq(gs.flag("house_bidding"), 0)
	_caught(gs)
	_to_day(gs, 287)
	eq(gs.flag("folk_band"), 9, "a shut purse buys nobody")


func test_join_the_house_and_betray_it() -> void:
	var gs := _gs()
	_caught(gs)
	gs.set_flag("house_factor")
	var st := _open(gs, "hv_house")
	_pick(gs, st, "house's factor")
	eq(gs.flag("folk_band"), 14)
	_to_day(gs, 291)
	eq(gs.flag("folk_band"), 14, "the house keeps its partner's people")
	_night(gs)
	st = _open(gs, "hv_house")
	_pick(gs, st, "key to the pen")
	eq(gs.flag("folk_band"), 7)
	check(gs.flag("house_betrayed") > 0)


func test_buy_back_on_the_line() -> void:
	var gs := _gs()
	gs.set_flag("folk_band", 14)
	var st := _open(gs, "hv_house")
	_pick(gs, st, "Put it on the line")
	eq(gs.flag("folk_band"), 7)
	eq(gs.flag("folk_line"), 11, "back on the book")


func test_raid_and_bribe() -> void:
	var gs := _gs()
	gs.set_flag("folk_levy", 14)
	gs.set_flag("the_sale")
	_night(gs)
	var st := _open(gs, "hv_house_gate")
	check(st["page"]["choices"].size() > 0)
	_pick(gs, st, "Over the fence")
	check(st["page"].get("actions", []).has("battle raid"), "the raid is a fight")
	gs.player.silver = 40
	st = _open(gs, "hv_house_gate")
	_pick(gs, st, "Forty silver")
	eq(gs.flag("folk_levy"), 7)
	var after := _gs()
	after.set_flag("folk_band", 14)
	st = _open(after, "hv_raid_after")
	eq(after.flag("folk_band"), 7)


func test_the_player_in_the_pen() -> void:
	var gs := _gs()
	gs.set_flag("folk_self", 8)
	gs.set_flag("cint_standards")
	var st := _open(gs, "hv_pen_guard")
	_pick(gs, st, "Cintillus")
	eq(gs.flag("folk_self"), 7)
	check(gs.flag("gear_back_harvest") > 0, "the chest opens for him")
	var c := _gs()
	c.set_flag("folk_self", 8)
	c.set_flag("relief_joined")
	c.set_flag("luct_word")
	c.set_flag("band_arverni")
	st = _open(c, "hv_pen_guard")
	_pick(c, st, "Get the tribune")
	_pick(c, st, "That's Arverni")
	_pick(c, st, "Write my name")
	eq(c.flag("folk_self"), 7)
	check(c.flag("exempt_named") > 0)


func test_the_coffle_ends_the_game() -> void:
	var gs := _gs()
	gs.set_flag("folk_self", 8)
	gs.set_flag("house_broken")
	_to_day(gs, 287)
	eq(gs.flag("folk_self"), 9)
	var due := _due(gs, "alesia_harvest", "quiet_dialogues")
	check(due.has("coffle"), "the coffle comes for him")
	var st := _open(gs, "hv_coffle")
	check(gs.flag("game_over") > 0)
	check(st["page"].get("actions", []).has("ending endings/act3.json"))
	var s := _gs()
	s.set_flag("folk_self", 8)
	s.set_flag("house_bidding")
	_to_day(s, 287)
	eq(s.flag("folk_self"), 14)
	check(_due(s, "alesia_harvest", "quiet_dialogues").has("sold_back"), "the house sells him back")
	_open(s, "hv_sold_back")
	eq(s.flag("folk_self"), 7)
	eq(s.flag("folk_line"), 11)


func test_a_broken_house_begs() -> void:
	var gs := _gs()
	gs.player.inventory.add("master_book")
	var st := _open(gs, "hv_beg")
	_pick(gs, st, "want your book")
	_pick(gs, st, "Done")
	eq(gs.player.silver, 120)
	check(not gs.player.inventory.count("master_book") > 0)
