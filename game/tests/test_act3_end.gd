extends "res://tests/test_case.gd"
## Act III, the end (A3.6): the road home, the home-coming and its verdicts,
## the snow, and the final slides.


func _gs(attrs: Dictionary = {}) -> GameState:
	var gs := GameState.new()
	gs.player = CharacterSheet.create("Tester", attrs, ["speech", "sneak", "latin"])
	gs.dice.reseed(7)
	while gs.day() < 292:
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


func _titles(gs: GameState) -> Array:
	return Endings.pages(gs, "endings/act3.json").map(func(p): return str(p["title"]))


func _texts(gs: GameState) -> String:
	return " ".join(Endings.pages(gs, "endings/act3.json").map(func(p): return str(p["text"])))


func test_the_homecoming_is_due_at_brigodunon() -> void:
	var gs := _gs()
	check(_due(gs, "brigodunon", "arrive_dialogues").has("homecoming"), "after Alesia, the gate")
	check(_due(gs, "brigodunon", "quiet_dialogues").has("homecoming_q"), "and for one who never left")
	gs.set_flag("home_done")
	check(not _due(gs, "brigodunon", "arrive_dialogues").has("homecoming"), "once")


func test_the_road_home_in_one_go() -> void:
	var gs := _gs()
	gs.set_flag("folk_band", 7)
	var day := gs.day()
	var st := _open(gs, "hv_road_home")
	_pick(gs, st, "whole road")
	eq(gs.day(), day + 10)
	eq(_travels(st), "travel brigodunon world")
	check(not DB.map_def("alesia_harvest")["triggers"].is_empty(), "the road home is on the harvest")


func test_taken_in_and_staying() -> void:
	var gs := _gs()
	gs.set_quest("alesia", "start")
	gs.set_flag("folk_band", 7)
	gs.set_flag("folk_eponina", 7)
	var st := _open(gs, "brig_homecoming")
	eq(gs.flag("folk_band"), 6, "they're home")
	eq(gs.flag("folk_eponina"), 6)
	_pick(gs, st, "I'll stay")
	check(gs.flag("home_stayed") > 0)
	check(gs.flag("game_over") > 0, "the end")
	eq(gs.quest_status("alesia"), "done")
	check(_titles(gs).has("Uxellodunum"))
	check(_texts(gs).find("ploughed the south slope") >= 0)


func test_a_known_face_is_sent_away() -> void:
	var gs := _gs()
	gs.set_quest("alesia", "start")
	gs.set_flag("exempt_named")
	gs.set_flag("hv_escaped")
	var st := _open(gs, "brig_homecoming")
	check(gs.flag("home_sent") > 0)
	check(st["page"].get("actions", []).has("ending endings/act3.json"))


func test_the_house_partner_is_barred() -> void:
	var gs := _gs()
	gs.set_quest("alesia", "start")
	gs.set_flag("hv_joined")
	gs.set_flag("exempt_named")
	gs.set_flag("hv_escaped")
	_open(gs, "brig_homecoming")
	check(gs.flag("home_barred") > 0, "barred beats sent away")
	var b := _gs()
	b.set_quest("alesia", "start")
	b.set_flag("hv_joined")
	b.set_flag("house_betrayed")
	_open(b, "brig_homecoming")
	eq(b.flag("home_barred"), 0, "a partner who betrayed the house isn't")


func test_staying_home_is_its_own_ending() -> void:
	var gs := _gs()
	_open(gs, "brig_homecoming")
	check(gs.flag("stayed_home") > 0)
	check(gs.flag("game_over") > 0)
	check(_texts(gs).find("never went to Alesia") >= 0)


func test_the_snow_ends_it_anywhere() -> void:
	var gs := _gs()
	_to_day(gs, 301)
	eq(gs.flag("act3_over"), 0, "day 300 is only the news")
	_to_day(gs, 321)
	check(gs.flag("act3_over") > 0, "the snow")
	var ends: Array = DB.story()["act_ends"]
	check(ends.any(func(e): return e["id"] == "act3" and e["dialogue"] == "act3_end"))
	_open(gs, "act3_end")
	check(gs.flag("winter_end") > 0)
	check(gs.flag("game_over") > 0)


func test_the_slides_follow_the_people() -> void:
	var gs := _gs()
	gs.set_flag("folk_line", 11)
	gs.set_flag("folk_band", 9)
	gs.set_flag("band_one_out")
	gs.set_flag("folk_levy", 15)
	gs.set_flag("house_void")
	var t := _texts(gs)
	check(t.find("youngest") >= 0, "one came home, nine sold")
	check(t.find("Dannotalos's hall") >= 0, "the levy is his")
	check(t.find("voided") >= 0, "the law")
	check(t.find("the paper was good") >= 0, "a standing line is collected")
	var titles := _titles(gs)
	eq(titles[-1], "Vae victis", "the last card")
	var g := _gs()
	check(_texts(g).find("wasn't on anybody's book") >= 0, "a struck line")
