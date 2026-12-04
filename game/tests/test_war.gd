extends TestCase
## A2.6, the war arrives: Gergovia besieged (the Sutler, the Wall, the King's
## Errand), the Aeduan column, and Cabillonum's riot and the Tribune's Road,
## walked through the real dialogue files. Plus the engine pieces they added:
## the hour condition, the attr effect, and exits that need a flag.

class FixedDice extends Dice:
	var result := true
	func chance(_percent: float) -> bool:
		return result


var gs: GameState
var dlg: Dictionary
var page: Dictionary
var actions: Array = []


func _new_game() -> void:
	gs = GameState.new()
	gs.player = CharacterSheet.create("Ambiorix", {}, ["speech", "blades", "sneak"])
	gs.dice = FixedDice.new()
	gs.minutes = 170 * 1440 + 10 * 60  # day 171, mid-morning
	gs.set_flag("gergovia_besieged")
	gs.set_flag("siege_on")
	actions = []


func _talk(id: String) -> void:
	dlg = Dialogue.load_dialogue(id)
	check(not dlg.is_empty(), "dialogue %s loads" % id)
	page = Dialogue.enter(gs, dlg, dlg["entry"])
	actions += page["actions"]


func _has(sub: String) -> bool:
	for ch in page["choices"]:
		if str(ch["text"]).find(sub) >= 0:
			return true
	return false


func _pick(sub: String, win := true) -> void:
	(gs.dice as FixedDice).result = win
	for ch in page["choices"]:
		if str(ch["text"]).find(sub) >= 0:
			page = Dialogue.choose(gs, dlg, page["node"], ch["index"])
			actions += page["actions"]
			return
	var texts: Array = page["choices"].map(func(c): return c["text"])
	fail("no choice containing '%s' at %s; have %s" % [sub, page["node"], texts])
	page = {"node": "END", "choices": [], "end": true, "actions": [], "text": ""}


func _acted(prefix: String) -> bool:
	for a in actions:
		if str(a).begins_with(prefix):
			return true
	return false


func _night() -> void:
	gs.minutes = gs.minutes - gs.minutes % 1440 + 22 * 60


func _skill(id: String, v := 100) -> void:
	gs.player.skill_bonus[id] = v


## Who stands on a map under the current flags (local_map's rules).
func _present(map_id: String) -> Array:
	var out: Array = []
	for a in DB.map_def(map_id)["actors"]:
		if _allowed(a):
			out.append(a["uid"])
	return out


## Where a map's exits go under the current flags (local_map's rules).
func _exits(map_id: String) -> Array:
	var out: Array = []
	for e in DB.map_def(map_id).get("exits", []):
		if _allowed(e):
			out.append(e["to"])
	return out


func _allowed(a: Dictionary) -> bool:
	var iff = a.get("if_flag", [])
	for f in (iff if iff is Array else [iff]):
		if gs.flag(String(f)) == 0:
			return false
	var unl = a.get("unless_flag", [])
	for f in (unl if unl is Array else [unl]):
		if gs.flag(String(f)) != 0:
			return false
	return true


func _due(map_id: String, key: String) -> Array:
	var out: Array = []
	for e in DB.map_def(map_id).get(key, []):
		if Dialogue.all_true(gs, e.get("if", [])):
			out.append(e["id"])
	return out


# --- Engine pieces ----------------------------------------------------------------

func test_hour_condition_and_attr_effect() -> void:
	_new_game()
	var d := Dialogue.parse("=== start\n[hour >= 16] Late.\n[hour < 16] Early.\n~ attr PRE -1\n* Go. -> END\n")
	check(Dialogue.validate(d).is_empty(), "hour and attr validate")
	var pre := int(gs.player.attrs.get("PRE", 5))
	var p := Dialogue.enter(gs, d, "start")
	check(str(p["text"]).find("Early") >= 0 and str(p["text"]).find("Late") < 0, "10:00 is early")
	eq(int(gs.player.attrs["PRE"]), pre - 1)
	gs.minutes = gs.minutes - gs.minutes % 1440 + 17 * 60
	p = Dialogue.enter(gs, d, "start")
	check(str(p["text"]).find("Late") >= 0, "17:00 is late")
	gs.player.attrs["PRE"] = 1
	Dialogue.enter(gs, d, "start")
	eq(int(gs.player.attrs["PRE"]), 1)  # never below 1


func test_the_slope_exit_needs_the_siege() -> void:
	_new_game()
	check("map:gergovia_slope" in _exits("gergovia_lower"), "the slope is open in the siege")
	gs.set_flag("siege_on", 0)
	check(not "map:gergovia_slope" in _exits("gergovia_lower"), "and not before it")


# --- The Sutler -----------------------------------------------------------------

func test_the_accused_follows_the_pit() -> void:
	_new_game()
	gs.set_quest("pit", "done_spared", "done")
	_talk("ger_sutler_start")
	eq(gs.flag("sut_epp"), 1)
	check(str(page["text"]).find("Eppillos") >= 0, "Eppillos is named")
	check("acc_eppillos" in _present("gergovia_plateau"), "Eppillos is in the pit")
	_new_game()
	_talk("ger_sutler_start")
	eq(gs.flag("sut_ateg"), 1)
	eq(gs.flag("ateg_pit"), 1)
	check(not "ategnatos" in _present("gergovia_plateau"), "Ategnatos has left his hall for the pit")
	check("acc_ategnatos" in _present("gergovia_plateau"), "and is in it")
	_new_game()
	gs.set_flag("ategnatos_taken")
	_talk("ger_sutler_start")
	eq(gs.flag("sut_carter"), 1)
	check("acc_carter" in _present("gergovia_plateau"), "the carter is in the pit")


func test_track_then_exposed_to_ollognatos() -> void:
	_new_game()
	_talk("ger_sutler_start")
	gs.set_flag("sut_track_hint")
	_talk("slope_track")
	_pick("the levy man said mules")
	eq(gs.flag("sutler_known"), 1)
	eq(gs.quest_stage("sutler"), "known")
	_talk("ger_ollognatos")
	_pick("The grain seller is Cassignatos, the house")
	_pick("Tell him about the mule track", true)
	eq(gs.quest_stage("sutler"), "done_exposed")
	eq(gs.quest_status("sutler"), "done")


func test_turned_by_the_contracts() -> void:
	_new_game()
	_talk("ger_sutler_start")
	gs.set_flag("sutler_known")
	gs.player.inventory.add("grain_contracts", 1)
	_talk("ger_sutler")
	_pick("You sell grain")
	_pick("Show him the contracts")
	eq(gs.flag("sutler_turned"), 1)
	eq(gs.quest_stage("sutler"), "turned")
	_talk("ger_ollognatos")
	_pick("he's yours now")
	eq(gs.quest_stage("sutler"), "done_turned")


func test_the_contracts_read_in_latin() -> void:
	_new_game()
	_talk("ger_sutler_start")
	_skill("latin")
	gs.player.inventory.add("grain_contracts", 1)
	_talk("item_grain_contracts")
	for ch in page["choices"]:
		if str(ch["text"]).to_lower().find("read") >= 0:
			page = Dialogue.choose(gs, dlg, page["node"], ch["index"])
			break
	eq(gs.flag("sutler_known"), 1)


func test_smuggled_out_by_night_once() -> void:
	_new_game()
	_talk("ger_sutler_start")
	_talk("ger_accused")
	check(not _has("getting you out"), "not by day")
	_night()
	_talk("ger_accused")
	_pick("getting you out", false)
	eq(gs.flag("sut_alert"), 1)
	_talk("ger_accused")
	check(not _has("getting you out"), "the guard is alert now")
	_new_game()
	_talk("ger_sutler_start")
	_night()
	_talk("ger_accused")
	_pick("getting you out", true)
	eq(gs.quest_stage("sutler"), "done_smuggled")
	eq(gs.flag("ategnatos_fled"), 1)
	eq(gs.flag("sut_held"), 0)
	check(gs.get_standing("arverni") < 0, "the Arverni noticed")


func test_surety_paid_with_an_ear() -> void:
	_new_game()
	gs.set_quest("pit", "done_spared", "done")
	gs.set_flag("verc_surety")
	_talk("ger_sutler_start")
	eq(gs.quest_stage("sutler"), "surety")
	var pre := int(gs.player.attrs.get("PRE", 5))
	_talk("ger_verc_siege")
	_pick("I stood surety for Eppillos")
	eq(gs.quest_stage("sutler"), "done_surety")
	eq(gs.flag("lost_ear"), 1)
	eq(int(gs.player.attrs["PRE"]), pre - 1)
	check(not "cassignatos" in _present("gergovia_lower"), "the sutler is gone")


func test_the_convenient_answer() -> void:
	_new_game()
	_talk("ger_sutler_start")
	var honor := gs.honor
	_talk("ger_ollognatos")
	_pick("The man in your pit did it")
	eq(gs.quest_stage("sutler"), "done_convenient")
	check(gs.honor < honor, "it costs honor")


# --- The King's Errand ----------------------------------------------------------

func test_the_errand_needs_the_kings_trust() -> void:
	_new_game()
	gs.set_flag("column_turned")
	_talk("ger_verc_siege")
	_pick("What do you need?")
	eq(gs.quest_status("errand"), "")
	_new_game()
	gs.set_flag("column_turned")
	gs.set_quest("wall", "done_held", "done")
	_talk("ger_verc_siege")
	eq(gs.flag("verc_trusts"), 1)
	_pick("What do you need?")
	eq(gs.quest_status("errand"), "active")
	eq(gs.player.inventory.count("king_token"), 1)


# --- The Wall --------------------------------------------------------------------

func test_the_wall_routes() -> void:
	_new_game()
	_talk("slope_wall")
	eq(gs.day(), 190)
	eq(gs.hour(), 12)
	_pick("Keep out of it")
	eq(gs.quest_stage("wall"), "failed_hid")
	_new_game()
	_skill("healing")
	_talk("slope_wall")
	_pick("Go for the wounded")
	eq(gs.quest_stage("wall"), "done_wounded")
	_new_game()
	gs.player.attrs["PRE"] = 8
	_talk("slope_wall")
	_pick("Run for the lower town")
	eq(gs.quest_stage("wall"), "done_gate")
	_new_game()
	gs.set_flag("roman_interp")
	_talk("slope_wall")
	_pick("Roman lines")
	eq(gs.quest_stage("wall"), "done_watched")
	eq(gs.flag("heard_caesar"), 1)
	_new_game()
	_talk("slope_wall")
	_pick("Get into the line")
	eq(gs.flag("wall_assault"), 1)
	check(_acted("travel"), "the line is on the slope")


func test_the_wall_waits_for_the_day() -> void:
	_new_game()
	_talk("slope_senognatos")
	eq(gs.quest_status("wall"), "active")
	_pick("I'll wait here")
	_pick("I'll wait.")
	eq(gs.day(), 190)
	eq(gs.hour(), 11)


func test_late_is_missed() -> void:
	_new_game()
	gs.minutes = 189 * 1440 + 17 * 60
	gs.set_flag("wall_day")
	check("wall_late" in _due("gergovia_slope", "arrive_dialogues"), "too late on the day")
	check(not "wall" in _due("gergovia_slope", "arrive_dialogues"), "and not the assault")


# --- The Aeduan column ----------------------------------------------------------

func test_the_column_routes() -> void:
	_new_game()
	gs.set_flag("eporedorix_alive")
	_talk("enc_column")
	_pick("Eporedorix is alive", true)
	eq(gs.quest_stage("column"), "done_exposed")
	eq(gs.flag("column_saved"), 1)
	eq(gs.flag("litaviccus_enemy"), 1)
	_new_game()
	_talk("enc_column")
	_pick("You're lying, Litaviccus", false)
	eq(gs.quest_stage("column"), "failed_shouted")
	_new_game()
	_talk("enc_column")
	_pick("get a hand on the traders' satchels", true)
	eq(gs.quest_stage("column"), "done_papers")
	eq(gs.player.inventory.count("grain_contracts"), 1)
	_new_game()
	var d0 := gs.day()
	_talk("enc_column")
	_pick("Shout with them")
	eq(gs.quest_stage("column"), "done_rode")
	eq(gs.day(), d0 + 2)
	check(_acted("travel"), "the column goes to Gergovia")


func test_a_failed_slip_closes_that_route() -> void:
	_new_game()
	_talk("enc_column")
	_pick("Slip back along the column", false)
	_talk("enc_column")
	check(not _has("Slip back along the column"), "once only")


# --- Cabillonum and the Tribune's Road ------------------------------------------

func _riot() -> void:
	_new_game()
	gs.minutes = 177 * 1440 + 10 * 60  # day 178
	gs.set_flag("cabillonum_riot")


func test_the_road_and_the_family_by_boat() -> void:
	_riot()
	_talk("road_arrive")
	eq(gs.quest_status("tribune"), "active")
	check("road_after" not in _due("tribune_road", "quiet_dialogues"), "no aftermath before a fight")
	var silver := gs.player.silver
	_talk("road_gavius")
	_pick("I'll get them out")
	eq(gs.quest_stage("tribune"), "asked")
	eq(gs.player.silver, silver + 30)
	check("cab_ware_wife" in _present("cabillonum_riot"), "Cottia is in the warehouse")
	_talk("cab_boatman_riot")
	_pick("A woman and two children")
	_pick("Thirty silver")
	eq(gs.flag("boat_hired"), 1)
	_talk("cab_gavius_wife")
	check(not _has("There's a boat"), "she doesn't trust a stranger yet")
	_pick("name of the boy's dog")
	_pick("He's alive")
	_pick("There's a boat")
	eq(gs.quest_stage("tribune"), "done_river")
	check(not "cab_ware_wife" in _present("cabillonum_riot"), "they're gone")
	check(not "gavius" in _present("tribune_road"), "and so is he")


func test_the_family_by_the_river_once_or_as_slaves() -> void:
	_riot()
	_talk("road_arrive")
	_talk("road_gavius")
	_pick("I can't promise")
	_talk("cab_gavius_wife")
	_pick("name of the boy's dog")
	_pick("He's alive")
	_pick("along the shallows", false)
	eq(gs.flag("river_watched"), 1)
	_talk("cab_gavius_wife")
	check(not _has("along the shallows"), "the river is watched now")
	gs.player.attrs["PRE"] = 8
	_pick("You're mine")
	eq(gs.quest_stage("tribune"), "done_river")
	eq(gs.flag("gavius_family_out"), 1)


func test_hold_the_road() -> void:
	_riot()
	_talk("road_arrive")
	_talk("road_aristius")
	_pick("I'll stand with you")
	_pick("Now.")
	check(_acted("ally_all cab_romans"), "the traders fight beside you")
	check(_acted("fight_all road_riot"), "against the road's men, not the town's")
	gs.set_flag("beaten_cab_riot")
	check(not "road_after" in _due("tribune_road", "quiet_dialogues"), "beating the town's mob doesn't hold the road")
	gs.set_flag("beaten_road_riot")
	check("road_after" in _due("tribune_road", "quiet_dialogues"), "beating the road's does")
	_talk("road_after")
	eq(gs.quest_stage("tribune"), "done_held")
	eq(gs.flag("tribune_over"), 1)
	check(_present("tribune_road").is_empty(), "the road is empty")


func test_talk_them_off_the_road() -> void:
	_riot()
	_talk("road_arrive")
	gs.set_quest("column", "done_rode", "done")
	_talk("road_mob")
	_pick("I was with your column", false)
	_talk("road_mob")
	check(not _has("I was with your column"), "they've heard you once")
	_riot()
	_talk("road_arrive")
	_talk("road_mob")
	check(_has("Nobody murdered your nobles"), "the bare truth, without proof")
	_pick("Nobody murdered your nobles", true)
	eq(gs.quest_stage("tribune"), "done_parley")
	check(_acted("leave_all road_riot"), "they go home")


func test_join_the_plunder() -> void:
	_riot()
	_talk("road_arrive")
	_talk("cab_rioter")
	_pick("For you")
	eq(gs.quest_stage("tribune"), "done_plunder")
	eq(gs.flag("riot_joined"), 1)
	for uid in _present("tribune_road"):
		check(not str(uid).begins_with("road_m"), "the road's men take you for one of them: %s" % uid)
	_talk("road_aristius")
	check(str(page["text"]).find("I know that bowl") >= 0, "Aristius knows the bowl")


func test_lead_them_to_the_door() -> void:
	_riot()
	_talk("road_arrive")
	gs.player.attrs["PRE"] = 8
	_talk("cab_rioter")
	_pick("lives in the stone house")
	eq(gs.flag("mob_at_door"), 1)
	check("riot_door_after" in _due("cabillonum_riot", "quiet_dialogues"), "the house is stormed")
	check(not "cab_keeper" in _present("cabillonum_riot"), "the keeper has gone to the front")
	_talk("cab_riot_door_after")
	_pick("Go round by the yard")
	eq(gs.flag("strongroom_open"), 1)
	check(_acted("travel cabillonum_riot strongroom"), "into the strongroom")
	_talk("cab_vettius")
	check(str(page["text"]).find("It always is") >= 0, "Vettius after the spearmen came")


func test_the_riot_strongroom_by_talk() -> void:
	_riot()
	_skill("speech", 100)
	_talk("cab_riot_strongroom")
	_pick("they'll kill whoever")
	eq(gs.flag("strongroom_open"), 1)
	eq(gs.flag("keeper_freed"), 1)
	check(not "cab_keeper" in _present("cabillonum_after"), "he doesn't come back")


func test_vettius_after_the_riot_keeps_his_book() -> void:
	_riot()
	gs.set_flag("riot_over")
	_talk("cab_vettius")
	check(str(page["text"]).find("last Roman in Cabillonum") >= 0, "the last Roman")
	check(_has("Goodbye"), "and the usual business")
	gs.set_flag("vettius_dead")
	check(not "vettius" in _present("cabillonum_after"), "a dead man stays dead in every face of the town")
	check(not "vettius" in _present("cabillonum_riot"), "riot face too")
