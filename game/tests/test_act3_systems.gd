extends TestCase
## A3.1, Act III's engine: hunger in the starving town, capture (the gear
## goes into someone else's chest), Caesar's traps and ditches, Brigodunon's
## people in the journal, and the Act III clock.


func _gs(day := 230) -> GameState:
	var gs := GameState.new()
	gs.player = CharacterSheet.create("Tester", {}, ["speech", "blades", "sneak"])
	gs.dice.reseed(7)
	while gs.day() < day:
		gs.advance(360)
	return gs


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


# --- Hunger -----------------------------------------------------------------------

func test_hunger_eats_food_then_costs_max_hp() -> void:
	var gs := _gs()
	var p := gs.player
	var full := p.max_hp()
	p.inventory.add("bread", 1)
	Siege.hunger_tick(gs, true)      # first call only marks the day
	gs.advance(24 * 60)
	var msgs := Siege.hunger_tick(gs, true)
	eq(p.inventory.count("bread"), 0, "a day eats the bread")
	eq(p.hunger, 0, "and isn't hungry")
	eq(msgs.size(), 1)
	gs.advance(48 * 60)
	Siege.hunger_tick(gs, true)
	eq(p.hunger, 2, "two days with nothing")
	eq(p.max_hp(), full - 2 * int(DB.rules()["hunger_hp"]), "each costs max HP")
	check(p.hp <= p.max_hp(), "hp never above max")
	gs.advance(24 * 60)
	Siege.hunger_tick(gs, false)
	eq(p.hunger, 1, "out of the town it comes back a day at a time")


func test_hunger_only_eats_food() -> void:
	var gs := _gs()
	gs.player.inventory.add("herbs", 2)
	Siege.hunger_tick(gs, true)
	gs.advance(24 * 60)
	Siege.hunger_tick(gs, true)
	eq(gs.player.inventory.count("herbs"), 2, "herbs aren't a meal")
	eq(gs.player.hunger, 1)


func test_hunger_saves() -> void:
	var gs := _gs()
	gs.player.hunger = 3
	var back := CharacterSheet.from_dict(gs.player.to_dict())
	eq(back.hunger, 3)


# --- Capture ------------------------------------------------------------------------

func test_capture_moves_gear_to_a_chest() -> void:
	var gs := _gs()
	var p := gs.player
	p.silver = 40
	p.inventory.add("bread", 2)
	p.inventory.add("gladius", 1)
	p.equip("gladius")
	var out := Dialogue.apply(gs, ["capture pens start pens chest"])
	eq(p.silver, 0, "silver taken")
	eq(p.inventory.ids().size(), 0, "pack emptied")
	for slot in CharacterSheet.SLOTS:
		eq(String(p.equipment.get(slot, "")), "", "nothing worn in " + slot)
	var st: Dictionary = gs.map_states["pens"]["containers"]["chest"]
	eq(int(st["silver"]), 40)
	var inv := Inventory.from_array(st["items"])
	eq(inv.count("bread"), 2)
	eq(inv.count("gladius"), 1, "the sword went in the chest")
	eq(st["unlocked"], false)
	check(gs.flag("captured") > 0)
	check(out["actions"].has("captured"))
	check(out["actions"].has("travel pens start"))


func test_capture_is_validated() -> void:
	var d := Dialogue.parse("=== start\n~ capture nowhere start pens chest\nHi.\n-> END\n", "t")
	var errs := Dialogue.validate(d)
	check(errs.size() > 0 and str(errs).find("bad capture") >= 0, str(errs))


# --- Traps and ditches -----------------------------------------------------------------

func test_traps_hidden_until_seen_or_mapped() -> void:
	var gs := _gs()
	var c := Vector2i(3, 4)
	check(Siege.is_trap("lilia") and Siege.is_trap("stimuli"))
	check(not Siege.is_trap("grass"))
	check(not Siege.trap_seen(gs, "alesia_lines", c))
	check(Siege.trap_damage(gs, "lilia", false) > 0, "a hidden pit wounds")
	eq(Siege.trap_damage(gs, "lilia", true), 0, "a seen one is stepped round")
	Siege.mark_seen(gs, "alesia_lines", c)
	check(Siege.trap_seen(gs, "alesia_lines", c))
	check(not Siege.trap_seen(gs, "alesia_lines", Vector2i(9, 9)))
	gs.set_flag("trap_map")
	check(Siege.trap_seen(gs, "alesia_lines", Vector2i(9, 9)), "the engineers' map shows them all")
	var ch := Siege.notice_chance(gs.player)
	check(ch >= 5 and ch <= 90)


func test_trench_fills_with_a_hurdle() -> void:
	var gs := _gs()
	eq(Siege.fill_to("trench", gs), "", "nothing to fill it with")
	gs.player.inventory.add("hurdle", 1)
	eq(Siege.fill_to("trench", gs), "trench_filled")
	eq(Siege.fill_to("grass", gs), "")
	check(not DB.terrain()["trench"]["walk"])
	check(DB.terrain()["trench_filled"]["walk"])
	Siege.change_cell(gs, "alesia_lines", Vector2i(5, 6), "trench_filled")
	var ch := Siege.changed_cells(gs, "alesia_lines")
	eq(String(ch["5,6"]), "trench_filled")
	eq(Siege.from_key("5,6"), Vector2i(5, 6))


# --- Brigodunon's people --------------------------------------------------------------------

func test_folk_follow_act2() -> void:
	var gs := _gs(229)
	gs.set_flag("levy_pledged")
	gs.set_flag("brig_rising")
	gs.set_flag("epo_out")
	gs.set_flag("iccios_out")
	_to(gs, 230)
	_calendar(gs)
	eq(gs.flag("folk_levy"), 1, "the levy children are in the king's yard")
	eq(gs.flag("folk_band"), 3, "the band is in the south")
	eq(gs.flag("folk_dubnacos"), 0, "Dubnacos wasn't pardoned")
	eq(gs.flag("folk_eponina"), 0, "the sister came home in Act II")
	eq(gs.flag("folk_ateula"), 5, "Ateula is still at Bibracte")
	eq(gs.flag("folk_line"), 11, "the line stands")
	var lines := Siege.folk_lines(gs)
	eq(lines.size(), 4)
	eq(Siege.folk_count(gs, 1), 2)
	eq(Siege.folk_count(gs, 3), 10)


func test_folk_states_are_named() -> void:
	var d: Dictionary = DB.load_json("folk.json")
	for p in d["people"]:
		check(String(p["name"]) != "")
	for k in range(1, 15):
		check(d["states"].has(str(k)), "state %d named" % k)


func _to(gs: GameState, day: int) -> void:
	while gs.day() < day:
		gs.advance(360)


# --- The clock ------------------------------------------------------------------------------

func test_act3_clock() -> void:
	var days := {}
	for e in DB.calendar():
		days[String(e["id"])] = int(e["day"])
	var order := ["alesia", "lines_begun", "alesia_horse1", "cavalry_out", "lines_closed",
		"relief_muster", "mandubii_out", "relief_come", "alesia_horse2", "night_assault",
		"rea_assault", "alesia_fallen", "act3_winter"]
	for i in range(order.size()):
		check(days.has(order[i]), "calendar has " + order[i])
		if i > 0:
			check(days[order[i]] >= days[order[i - 1]], order[i] + " after " + order[i - 1])
	var gs := _gs(229)
	_to(gs, 284)
	_calendar(gs)
	for f in ["lines_closed", "cavalry_out", "rationed", "mandubii_out", "alesia_fallen"]:
		check(gs.flag(f) != 0, f)
	eq(gs.flag("act3_over"), 0, "winter hasn't come")


func test_new_items_and_terrain_are_real() -> void:
	for id in ["hurdle", "millet_cake", "trap_map"]:
		check(not DB.item(id).is_empty(), id)
	check(DB.item("millet_cake").get("food", false))
	check(DB.item("bread").get("food", false))
	for t in ["lilia", "stimuli", "trench", "trench_filled"]:
		check(DB.terrain().has(t), t)
		check(Art.ground_id(t) != t or DB.terrain()[t].has("color"), t + " draws")
