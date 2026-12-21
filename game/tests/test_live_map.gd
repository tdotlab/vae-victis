extends TestCase
## Plays on a real LocalMap in the tree, with the real CombatRunner: the parts
## the rules tests can't reach, such as how a battle ends and who gets a turn.
## Saves go to a folder of their own and time runs fast.

const DIR := "user://test_live_saves"

var map: LocalMap
var _tree: SceneTree
var _old_dir := ""


func _open(map_id: String, entry: String = "start") -> void:
	_tree = Engine.get_main_loop()
	_old_dir = Game.save_dir
	Game.save_dir = DIR
	Engine.time_scale = 20.0
	Game.new_game(Scenarios.test_hero())
	Game.state.dice.reseed(7)
	Game.state.map_id = map_id
	Game.state.entry = entry
	map = LocalMap.new()
	_tree.root.add_child(map)
	await _frames(3)


func _close() -> void:
	map.queue_free()
	await _frames(2)
	for slot in Game.save_slots():
		Game.delete_save(slot)
	Game.save_dir = _old_dir
	Game.state = null
	Engine.time_scale = 1.0


func _frames(n: int) -> void:
	for i in range(n):
		await _tree.process_frame


## Waits until it's the player's turn, or the fight is over.
func _my_turn() -> void:
	for i in range(3000):
		if not map.combat.active or (map.combat.current == map.player and not map.combat.acting):
			return
		await _tree.process_frame
	fail("the player's turn never came")


## Puts a foe next to the player with one health left and an easy target.
func _weak_foe(template: String = "brig_warrior") -> Actor:
	var a := map.spawn_actor(template, "weak", map.player.cell)
	a.hostile = true
	a.sheet.hp = 1
	a.sheet.equipment = {"weapon": "", "shield": "", "armor": "", "helmet": ""}
	map.player.sheet.skill_bonus["blades"] = 200
	return a


func _strike_until_down(a: Actor) -> void:
	for i in range(60):
		await _my_turn()
		if not a.is_active() or not map.combat.active:
			return
		map.player.sheet.hp = map.player.sheet.max_hp()
		map.player.ap = map.player.sheet.max_ap()
		await map.combat.player_attack(a, "torso")
	fail("the foe never went down")


func test_a_battle_won_by_the_players_own_blow_counts_as_won() -> void:
	await _open("sandbox")
	map.map.def = map.map.def.duplicate()
	map.map.def["battles"] = {"b": {"turns": 8, "win_flag": "b_won", "fled_flag": "b_fled", "waves": []}}
	for a in map.actors:
		if not a.is_player:
			a.fled = true
	var foe := _weak_foe()
	map.combat.start_battle("b")
	await _strike_until_down(foe)
	await _frames(3)
	check(not map.combat.active, "the fight is over")
	eq(Game.state.flag("b_won"), 1, "win flag")
	check(map.combat.battle.is_empty(), "no battle left running")
	await _close()


func test_nobody_is_in_the_turn_order_twice() -> void:
	await _open("sandbox")
	map.map.def = map.map.def.duplicate()
	map.map.def["battles"] = {"b": {"turns": 8, "waves": [
		{"turn": 0, "template": "brig_warrior", "n": 2, "mark": "start", "ally": true},
		{"turn": 1, "template": "brig_warrior", "n": 2, "mark": "start"}]}}
	map.combat.start_battle("b")
	await _my_turn()
	var foe := map.spawn_actor("brig_warrior", "late", map.player.cell)
	map.combat.provoke(foe)
	var seen := {}
	for a in map.combat.order:
		check(not seen.has(a), "%s twice in the order" % a.uid)
		seen[a] = true
	check(seen.has(foe), "whoever is provoked joins in")
	await _close()


func test_an_essential_foe_who_is_beaten_stops_fighting() -> void:
	await _open("sandbox")
	for a in map.actors:
		if not a.is_player:
			a.fled = true
	var king := _weak_foe("vercingetorix")
	map.combat.start_combat(map.player, king)
	await _strike_until_down(king)
	await _frames(120)
	check(not king.dead, "history needs them alive")
	check(not map.combat.active, "the fight doesn't start over")
	check(not king.hostile, "beaten, they leave it there")
	await _close()


func test_an_archer_with_no_arrows_uses_their_hands() -> void:
	await _open("sandbox")
	for a in map.actors:
		if not a.is_player:
			a.fled = true
	var foe := map.spawn_actor("brig_warrior", "archer", map.player.cell)
	foe.hostile = true
	foe.sheet.inventory.clear()
	foe.sheet.equipment = {"weapon": "hunting_bow", "shield": "", "armor": "", "helmet": ""}
	map.combat.start_combat(map.player, foe)
	await _my_turn()
	map.player.sheet.hp = map.player.sheet.max_hp()
	map.combat.player_end_turn()
	await _frames(1)
	await _my_turn()
	check(foe.ap < foe.sheet.max_ap(), "they did something with their turn")
	eq(foe.sheet.equipped("weapon"), "", "and put the bow away")
	await _close()


func test_opening_a_window_stops_the_walk() -> void:
	await _open("sandbox")
	for a in map.actors:
		if not a.is_player:
			a.fled = true
	var goal := map.player.cell
	for r in range(10, 3, -1):
		for c in Hex.ring(map.player.cell, r):
			if map.is_walkable_free(c) and map.exit_at(c).is_empty() and Pathfinder.find_path(map.map, map.player.cell, c).size() >= 4:
				goal = c
		if goal != map.player.cell:
			break
	check(goal != map.player.cell, "somewhere to walk to")
	map._explore_click(goal)
	await _frames(1)
	map.hud.open_inventory()
	await _frames(400)
	check(map.player.cell != goal, "the player waits while a window is open")
	check(not map.busy and not map.player.has_meta("walking"), "and is ready for the next order")
	await _close()


func test_a_quick_save_keeps_where_you_stand() -> void:
	await _open("sandbox")
	var spot := map.player.cell
	for c in Hex.ring(map.player.cell, 3):
		if map.is_walkable_free(c):
			spot = c
	map.player.cell = spot
	map.quick_save()
	check(Game.load_game("quick"), "loads")
	map.queue_free()
	map = LocalMap.new()
	_tree.root.add_child(map)
	await _frames(3)
	eq(map.player.cell, spot, "the player stands where they saved")
	# Coming back later by the front door is still coming in by the front door.
	map.save_map_state()
	map.queue_free()
	map = LocalMap.new()
	_tree.root.add_child(map)
	await _frames(3)
	eq(map.player.cell, map.map.mark("start"), "a new visit starts at the entry")
	await _close()


func test_you_can_walk_during_a_fight() -> void:
	await _open("sandbox")
	for a in map.actors:
		if not a.is_player:
			a.fled = true
	map.combat.start_combat(map.player)
	await _my_turn()
	var goal := map.player.cell
	for c in Hex.ring(map.player.cell, 2):
		if map.is_walkable_free(c) and map.exit_at(c).is_empty():
			goal = c
	var ap := map.player.ap
	await map.combat.on_click(goal, MOUSE_BUTTON_LEFT)
	eq(map.player.cell, goal, "the player walked there")
	check(map.player.ap < ap, "and paid for it")
	await _close()


func test_you_can_run_from_a_fight_by_an_exit() -> void:
	await _open("alesia_rea")
	while not map.hud._modals.is_empty():
		map.hud.close_modal(map.hud._modals[-1])
	for a in map.actors:
		if a.hostile:
			a.fled = true
	var way: Dictionary = {}
	for e in map.exits:
		if not e.has("require_flag") and not e.has("unless_flag"):
			way = e
	check(not way.is_empty(), "there is a way out")
	var out: Vector2i = map.map.mark(way["mark"])
	for n in Hex.neighbors(out):
		if map.is_walkable_free(n) and map.exit_at(n).is_empty():
			map.player.cell = n
	map.map.def = map.map.def.duplicate()
	map.map.def["battles"] = {"b": {"turns": 8, "win_flag": "b_won", "fled_flag": "b_fled", "waves": [
		{"turn": 6, "template": "brig_warrior", "n": 1, "mark": "band1"}]}}
	map.combat.start_battle("b")
	await _my_turn()
	await map.combat.on_click(out, MOUSE_BUTTON_LEFT)
	eq(Game.state.flag("b_fled"), 1, "fled")
	eq(Game.state.flag("b_won"), 0, "not won")
	check(map._leaving, "and gone")
	await _close()
