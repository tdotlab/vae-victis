class_name CombatRunner
extends Node
## Runs turn-based combat on a LocalMap: turn order, action points, player
## orders, enemy and companion AI, and the animation hand-offs. The math lives
## in CombatRules.

signal _player_done

var map: LocalMap
var active := false
var current: Actor
var order: Array = []
var round_no := 0
var acting := false                # an attack or move is animating
var _cached_hover := Vector2i(-9999, -9999)
var _cached_path: Array[Vector2i] = []
var duel_with: Actor = null        # a one-on-one: nobody else joins
var duel_flag := ""                # set if the player wins it
## A battle: the player's corner of a bigger fight (map def "battles": {id:
## {"turns", "goal", "win_flag", "fled_flag", "after", "waves": [{"turn",
## "template", "n", "mark", "ally", "if"}]}}). Waves come in at their marks on their
## turns; it is won by lasting the turns, reaching the goal mark, or seeing
## off every wave; leaving by an exit sets fled_flag. "after" opens when it ends.
var battle: Dictionary = {}
var battle_id := ""
var _battle_spawned: Array = []


func dice() -> Dice:
	return Game.state.dice


# --- Starting and ending --------------------------------------------------------

func start_combat(initiator: Actor, target: Actor = null) -> void:
	if active:
		return
	active = true
	round_no = 0
	map.path_preview.clear()
	var participants: Array = []
	for a in map.actors:
		if not a.is_active():
			continue
		if a.is_player or a.is_companion:
			participants.append(a)
		elif a.hostile and _aware(a):
			participants.append(a)
	if target and not participants.has(target):
		participants.append(target)
	# Allies within reach of the fight join it on the player's side.
	for a in map.actors:
		if a.ally and a.is_active() and not participants.has(a) and _ally_aware(a, participants):
			participants.append(a)
	# Their friends hear the fight and come, even without seeing you.
	for a in map.actors:
		if a.is_active() and a.hostile and not participants.has(a) and _hears_friends(a, participants):
			participants.append(a)
	for a in participants:
		_join(a)
	order = CombatRules.turn_order(participants)
	# Whoever started the fight gets the first turn.
	order.erase(initiator)
	order.push_front(initiator)
	Game.say("Combat!", "bad")
	Game.hint("hint_fight")
	map.hud.refresh()
	_run.call_deferred()


## A fight between the player and one other, by agreement: companions and
## allies stand back, nobody else joins, and no guest-bond is broken. The
## flag is set if the player is standing at the end and the other is dead,
## down, or has run. Nobody dies of it: whoever drops to nothing yields.
func start_duel(champ: Actor, flag: String = "") -> void:
	if active or champ == null:
		return
	active = true
	round_no = 0
	map.path_preview.clear()
	duel_with = champ
	duel_flag = flag
	champ.hostile = true
	var participants: Array = [map.player, champ]
	for a in participants:
		_join(a)
	order = CombatRules.turn_order(participants)
	Game.say("Combat!", "bad")
	map.hud.refresh()
	_run.call_deferred()


func start_battle(id: String) -> void:
	if active:
		return
	var def: Dictionary = map.map.def.get("battles", {}).get(id, {})
	if def.is_empty():
		push_error("No battle " + id)
		return
	battle = def
	battle_id = id
	_battle_spawned = []
	if def.has("say"):
		Game.say(String(def["say"]), "story")
	_spawn_waves(0)
	start_combat(map.player)
	for a in _battle_spawned:
		if not order.has(a):
			_join(a)
			order.append(a)


func _spawn_waves(turn: int) -> void:
	var i := 0
	for w in battle.get("waves", []):
		i += 1
		if int(w.get("turn", 0)) != turn:
			continue
		# "if": dialogue conditions; a wave whose conditions fail never comes.
		if w.has("if") and not Dialogue.all_true(Game.state, w["if"]):
			continue
		for k in range(int(w.get("n", 1))):
			var uid := "%s_w%d_%d" % [battle_id, i, k]
			var a := map.spawn_actor(String(w["template"]), uid, map.map.mark(String(w["mark"])))
			if w.get("ally", false):
				a.ally = true
				a.hostile = false
			else:
				a.hostile = true
			a.ai = "guard"
			_battle_spawned.append(a)
			if active:
				_join(a)
				order.append(a)
		if w.has("say") and turn > 0:
			Game.say(String(w["say"]), "story")


func _waves_pending() -> bool:
	for w in battle.get("waves", []):
		if int(w.get("turn", 0)) > round_no and (not w.has("if") or Dialogue.all_true(Game.state, w["if"])):
			return true
	return false


## Ends a battle: "won" (lasted, reached the goal, or saw them off) or
## "fled". The wave fighters leave the map with it.
func _battle_end(outcome: String) -> void:
	var def := battle
	battle = {}
	battle_id = ""
	var key := "win_flag" if outcome == "won" else "fled_flag"
	if def.has(key):
		Game.state.set_flag(String(def[key]))
	for a in _battle_spawned:
		if a.is_active():
			a.fled = true
			a.in_combat = false
	_battle_spawned = []
	if def.has("end_say_" + outcome):
		Game.say(String(def["end_say_" + outcome]), "story")
	if active:
		_end_combat()
	if def.has("after") and outcome == "won":
		map.open_dialogue.call_deferred(String(def["after"]), null)


func _at_goal() -> bool:
	return battle.has("goal") and map.map.mark_cells(String(battle["goal"])).has(map.player.cell)


func _aware(a: Actor) -> bool:
	for o in map.actors:
		if (o.is_player or o.is_companion) and o.is_active():
			if map.can_see(a, o) or Hex.distance(a.cell, o.cell) <= 3:
				return true
	return false


## True if an ally is close enough to the player, or sees an enemy in the
## fight, to come in on the player's side.
func _ally_aware(a: Actor, fighters: Array) -> bool:
	if Hex.distance(a.cell, map.player.cell) <= int(DB.rules().get("ally_join_radius", 10)):
		return true
	for o in fighters:
		if o.hostile and o.is_active() and map.can_see(a, o):
			return true
	return false


## True if a hostile who hasn't noticed the player has a same-faction friend
## already fighting within earshot.
func _hears_friends(a: Actor, fighters: Array) -> bool:
	for o in fighters:
		if o != a and o.hostile and o.is_active() and o.faction == a.faction and Hex.distance(a.cell, o.cell) <= 10:
			return true
	return false


## Readies someone for the fight. Their place in the turn order is the
## caller's to give: adding them here too gave latecomers two turns a round.
func _join(a: Actor) -> void:
	a.in_combat = true
	a.bonus_defense = 0
	a.morale = 100


func _end_combat() -> void:
	active = false
	current = null
	_note_beaten_factions()
	if duel_with:
		var beaten := duel_with.dead or duel_with.unconscious or duel_with.has_meta("broken")
		if beaten and map.player.is_active() and duel_flag != "":
			Game.state.set_flag(duel_flag)
		if not duel_with.dead:
			duel_with.hostile = false
		duel_with = null
		duel_flag = ""
	for a in map.actors:
		a.in_combat = false
		a.bonus_defense = 0
		a.shield_fouled = false
		a.knocked_down = false
		a.ap = 0
		if a.unconscious and not a.dead:
			a.unconscious = false
		if a.has_meta("beaten"):
			# Someone history needs, beaten: they come round, but they've had
			# enough. Left hostile they would start the same fight again.
			a.remove_meta("beaten")
			a.hostile = false
		if a.has_meta("broken"):
			a.remove_meta("broken")
	_note_wiped_factions()
	Game.say("The fighting is over.")
	map.busy = false
	map.hud.refresh()
	map.save_map_state()
	map.check_quiet.call_deferred()


## Sets beaten_<faction> when the player is still standing at the end of a
## fight and nobody of a faction that fought them is left on their feet and
## willing: dead, fled, down or broken. Content reads it to know a fight was
## won without counting bodies (the robbers at the Bone Field). A duel
## doesn't count.
func _note_beaten_factions() -> void:
	if not map.player.is_active() or duel_with:
		return
	var fought := {}
	var standing := {}
	for a in map.actors:
		if a.is_player or a.is_companion or a.faction == "neutral" or a.faction == "player":
			continue
		if a.hostile:
			fought[a.faction] = true
			if a.is_active() and not a.has_meta("broken"):
				standing[a.faction] = true
	for f in fought:
		if not standing.has(f):
			Game.state.set_flag("beaten_" + f)


## Sets wiped_<faction> when every member of a faction on this map is dead,
## so quests can notice a clean kill without the player carrying proof.
func _note_wiped_factions() -> void:
	var seen := {}
	for a in map.actors:
		if a.faction == "neutral" or a.is_player or a.is_companion:
			continue
		seen[a.faction] = bool(seen.get(a.faction, true)) and a.dead
	for f in seen:
		if seen[f]:
			Game.state.set_flag("wiped_" + f)


func can_end_combat() -> bool:
	for a in order:
		if a.hostile and a.is_active() and Hex.distance(a.cell, map.player.cell) <= 10 and map.has_line_of_sight_between(a, map.player):
			return false
	return true


## On an exit hex the player can run for it, as long as nobody is close
## enough to grab them.
func can_escape() -> bool:
	var r := int(DB.rules().get("escape_radius", 2))
	for a in order:
		if a.hostile and a.is_active() and not a.has_meta("broken") and Hex.distance(a.cell, map.player.cell) <= r:
			return false
	return true


func request_end() -> void:
	if not active or current != map.player or acting:
		return
	if not battle.is_empty():
		Game.say(String(battle.get("no_end", "The fight goes on around you. Hold, or get out by the way you came.")), "bad")
	elif can_end_combat():
		_end_combat()
		_player_done.emit()
	else:
		Game.say("There are still enemies close by.", "bad")


func _fight_over() -> bool:
	if not map.player.is_active():
		return true
	if not battle.is_empty() and _waves_pending():
		return false
	for a in order:
		if a.hostile and a.is_active() and not a.has_meta("broken"):
			return false
	return true


# --- The turn loop -----------------------------------------------------------

func _run() -> void:
	while active:
		round_no += 1
		if not battle.is_empty():
			if int(battle.get("turns", 0)) > 0 and round_no > int(battle["turns"]):
				_battle_end("won")
				return
			_spawn_waves(round_no)
		_recruit_newly_aware()
		for a in order.duplicate():
			if not active:
				return
			if a.dead or a.fled:
				continue
			if a.unconscious:
				if round_no >= int(a.get_meta("wake_round", 0)):
					a.unconscious = false
					Game.say("%s comes to." % a.display_name())
				continue
			current = a
			a.ap = a.sheet.max_ap()
			a.bonus_defense = 0
			if a.knocked_down:
				a.knocked_down = false
				a.ap = maxi(0, a.ap - 2)
			map.hud.refresh()
			if a.is_player:
				await _player_done
				if not active:
					return
			else:
				await get_tree().create_timer(0.2).timeout
				await _ai_turn(a)
			# Unused action points make you harder to hit until your next turn.
			a.bonus_defense = a.ap * 2
			if not map.player.is_active():
				if duel_with:
					_end_combat()
				else:
					_player_died()
				return
			if not battle.is_empty() and a.is_player and _at_goal():
				_battle_end("won")
				return
			if _fight_over():
				if not battle.is_empty():
					_battle_end("won")
				else:
					_end_combat()
				return
		order = order.filter(func(x: Actor): return not x.fled)


func _recruit_newly_aware() -> void:
	if duel_with:
		return
	for a in map.actors:
		if a.hostile and a.is_active() and not order.has(a) and (_aware(a) or _hears_friends(a, order)):
			_join(a)
			order.append(a)
		elif a.ally and a.is_active() and not order.has(a) and _ally_aware(a, order):
			_join(a)
			order.append(a)


func player_end_turn() -> void:
	if active and current == map.player and not acting:
		_player_done.emit()


func _player_died() -> void:
	active = false
	Game.say("You die.", "bad")
	await get_tree().create_timer(1.5).timeout
	Game.goto("death", {"text": DB.text_file("text/death.txt")})


# --- Player orders -------------------------------------------------------------

func on_click(c: Vector2i, button: int) -> void:
	if current != map.player or acting:
		return
	var target := map.actor_at(c)
	if target and target.ally and button == MOUSE_BUTTON_LEFT:
		return  # your own side: no blow, no walking into them
	if target and not target.friendly():
		if button == MOUSE_BUTTON_RIGHT:
			map.hud.open_aim(target)
		else:
			player_attack(target, "torso")
		return
	if button == MOUSE_BUTTON_RIGHT:
		map.examine(c)
		return
	if not map.map.is_walkable(c) and Hex.distance(map.player.cell, c) <= 1 and map.player.ap >= 4:
		if map.try_fill(c):
			map.player.ap -= 4
			map.hud.refresh()
			return
	if not map.is_walkable_free(c):
		return
	var path := Pathfinder.find_path(map.map, map.player.cell, c, map.occupied(map.player))
	if path.is_empty():
		return
	acting = true
	for step in path:
		var cost := CombatRules.move_ap(map.map, step, map.player)
		if cost > map.player.ap or map.actor_at(step) != null:
			break
		map.player.ap -= cost
		await map.step_actor(map.player, step, map.COMBAT_STEP_TIME)
		map.hud.refresh()
		if map.trap_step(map.player):
			map.player.ap = 0
			break
	acting = false
	_cached_hover = Vector2i(-9999, -9999)
	if not battle.is_empty() and _at_goal():
		_battle_end("won")
		_player_done.emit()
		return
	if map.exit_at(map.player.cell).size() > 0 and can_escape():
		Game.say("You slip away from the fight.")
		if not battle.is_empty():
			_battle_end("fled")
		else:
			_end_combat()
		_player_done.emit()
		map.take_exit(map.exit_at(map.player.cell))


func player_attack(target: Actor, aim: String) -> void:
	if acting or current != map.player:
		return
	var w := map.player.sheet.weapon_def()
	var reason := attack_blocker(map.player, target, w, aim)
	if reason != "":
		Game.say(reason)
		return
	acting = true
	await attack(map.player, target, w, aim)
	acting = false
	map.hud.refresh()
	if not active:
		return
	if _fight_over():
		if not battle.is_empty():
			_battle_end("won")
		else:
			_end_combat()
		_player_done.emit()


## Why this attack can't happen right now, or "" if it can.
func attack_blocker(att: Actor, target: Actor, w: Dictionary, aim: String) -> String:
	var dist := Hex.distance(att.cell, target.cell)
	if CombatRules.attack_ap(w, aim != "torso") > att.ap:
		return "Not enough action points."
	if dist > CombatRules.weapon_range(w):
		return "Out of range."
	if not CombatRules.has_ammo(att, w):
		return "You have nothing to shoot."
	if CombatRules.is_ranged(w) and not map.map.has_line_of_sight(att.cell, target.cell):
		return "You don't have a clear shot."
	return ""


func cover_between(att: Actor, def: Actor) -> int:
	var l := Hex.line(att.cell, def.cell)
	if l.size() < 3:
		return 0
	var before: Vector2i = l[l.size() - 2]
	var c := int(map.map.terrain_at(before).get("cover", 0))
	if map.actor_at(before) != null:
		c += 15
	return c


func chance_for(att: Actor, def: Actor, w: Dictionary, aim: String) -> int:
	var dist := Hex.distance(att.cell, def.cell)
	var cov := cover_between(att, def) if CombatRules.is_ranged(w) else 0
	return CombatRules.hit_chance(att, def, w, dist, aim, cov)


# --- Resolving an attack -------------------------------------------------------

func attack(att: Actor, def: Actor, w: Dictionary, aim: String = "torso") -> void:
	att.ap -= CombatRules.attack_ap(w, aim != "torso")
	map.face(att, def.cell)
	var chance := chance_for(att, def, w, aim)
	var thrown: bool = w.get("thrown", false)
	if w.has("ammo"):
		att.sheet.inventory.remove(w["ammo"], 1)
	if thrown:
		_consume_thrown(att, w)
	if att.is_player and not def.hostile and not def.friendly():
		# Striking the first blow under a host's roof breaks the guest-bond.
		var host := Hospitality.roof_at(Game.state, map.map, def.cell)
		if host != "":
			for m in Hospitality.violate(Game.state, host):
				Game.say(m[0], m[1])
		provoke(def)
	if CombatRules.is_ranged(w):
		await map.shoot(att.cell, def.cell)
	else:
		await map.lunge(att, def.cell)
	var who := att.display_name()
	var whom := def.display_name()
	var part: String = CombatRules.AIM_NAMES.get(aim, "body")
	var roll := dice().d100()
	if roll > chance:
		map.float_text(def.cell, "miss", Color(0.85, 0.85, 0.8))
		if roll > 100 - CombatRules.fumble_chance(att):
			Game.say("%s stumbles and loses the moment." % who, "bad" if att.is_player else "info")
			att.ap = 0
		else:
			Game.say("%s misses %s." % [who, whom])
		return
	var crit := dice().chance(CombatRules.crit_chance(att, aim))
	if not crit and CombatRules.shield_covers(def, att.cell) and dice().chance(def.shield_block()):
		map.float_text(def.cell, "blocked", Color(0.8, 0.75, 0.55))
		Game.say("%s takes %s's blow on the shield." % [whom, who])
		var sb := int(w.get("shield_breaker", 0))
		if sb > 0 and dice().chance(sb):
			def.shield_fouled = true
			Game.say("The %s sticks fast in %s's shield. It's dead weight now." % [DB.lc_first(str(w.get("name", "weapon"))), whom], "good" if att.is_player else "bad")
		if thrown:
			def.sheet.inventory.add(w["id"], 1)
		return
	var r := CombatRules.roll_damage(att, def, w, aim, crit, dice())
	var d: int = r["damage"]
	def.sheet.hp -= d
	if thrown:
		def.sheet.inventory.add(w["id"], 1)
	map.float_text(def.cell, str(d) if d > 0 else "0", Color(1, 0.4, 0.3) if not crit else Color(1, 0.85, 0.3))
	var line := "%s hits %s%s for %d damage." % [who, whom, (" in the " + part) if aim != "torso" else "", d]
	if crit:
		line = "A critical hit! " + line
	Game.say(line, "bad" if def.is_player else ("good" if att.is_player else "info"))
	if def.sheet.hp <= 0 and duel_with and (def == duel_with or def.is_player):
		# A duel is by agreement: it ends when one of the two can't stand.
		def.sheet.hp = 1
		def.unconscious = true
		def.set_meta("wake_round", round_no + 1000)
		Game.say("%s goes down, and yields." % whom)
		return
	if def.sheet.hp <= 0 and DB.npc_template(def.template).get("essential", false):
		# History needs some people alive. They go down hard and stay down.
		def.sheet.hp = 1
		def.unconscious = true
		def.set_meta("wake_round", round_no + 1000)
		def.set_meta("beaten", true)
		Game.say("%s goes down and doesn't get up." % whom)
		return
	if def.sheet.hp <= 0:
		_kill(def, att)
		return
	_apply_effect(def, r["effect"])
	if not def.is_player and not def.has_meta("broken"):
		if not CombatRules.morale_holds(def, d * 2, dice()):
			def.set_meta("broken", true)
			Game.say("%s breaks and runs!" % whom, "good" if def.hostile else "bad")


func _consume_thrown(att: Actor, w: Dictionary) -> void:
	var id: String = w["id"]
	if att.sheet.equipped("weapon") == id:
		att.sheet.equipment["weapon"] = ""
		if att.sheet.inventory.count(id) > 0:
			att.sheet.equip(id)
	else:
		att.sheet.inventory.remove(id, 1)


func _apply_effect(def: Actor, effect: String) -> void:
	var whom := def.display_name()
	match effect:
		"knockdown":
			def.knocked_down = true
			Game.say("%s is knocked down." % whom)
		"leg":
			def.crippled["leg"] = true
			Game.say("%s's leg is crippled." % whom)
		"arm":
			def.crippled["arms"] = true
			Game.say("%s's arm is crippled." % whom)
		"disarm":
			var wid := def.sheet.equipped("weapon")
			if wid != "":
				def.sheet.unequip("weapon")
				Game.say("%s drops their weapon." % whom)
		"eyes":
			def.crippled["eyes"] = true
			Game.say("%s is blinded." % whom)
		"knockout":
			def.unconscious = true
			def.set_meta("wake_round", round_no + 3)
			Game.say("%s is knocked senseless." % whom)


func _kill(def: Actor, killer: Actor) -> void:
	def.sheet.hp = 0
	def.dead = true
	def.in_combat = false
	Game.say("%s is dead." % def.display_name(), "bad" if def.friendly() else "info")
	if def.is_player:
		return
	if killer.is_player or killer.is_companion:
		var xp := int(DB.npc_template(def.template).get("xp", 25 + 15 * def.sheet.level))
		Game.give_xp(xp, "Killed " + def.display_name())
	# Both count: the template's flag says who died (Epomeduos), the map
	# entry's says in what part (the house's man at Brigodunon).
	var tkf: String = DB.npc_template(def.template).get("kill_flag", "")
	if tkf != "":
		Game.state.set_flag(tkf)
	if def.has_meta("kill_flag") and String(def.get_meta("kill_flag")) != "":
		Game.state.set_flag(String(def.get_meta("kill_flag")))
	# Quest consequences of a death, applied only when it actually happens.
	var kfx: Array = DB.npc_template(def.template).get("kill_fx", [])
	if not kfx.is_empty():
		var r := Dialogue.apply(Game.state, kfx)
		for m in r["messages"]:
			Game.say(m[0], m[1])
		if int(r["xp"]) > 0:
			Game.give_xp(int(r["xp"]))
	var rules := DB.rules()
	var shock := int(rules.get("kill_shock", 10)) + (int(rules.get("leader_shock", 50)) if def.leader else 0)
	var head_taker := killer.is_player and killer.sheet.has_flag("head_taker")
	for o in order:
		if o == def or not o.is_active() or o.is_player or o.has_meta("broken"):
			continue
		var s := 0
		if o.faction == def.faction:
			s += shock
		if head_taker and o.hostile and map.can_see(o, killer):
			s += 15
		if s > 0 and not CombatRules.morale_holds(o, s, dice()):
			o.set_meta("broken", true)
			Game.say("%s loses heart and runs!" % o.display_name(), "good" if o.hostile else "bad")


## A neutral the player attacked turns hostile, and so do their friends.
func provoke(def: Actor) -> void:
	def.hostile = true
	Game.state.add_standing(def.faction, -10)
	_add(def)
	for o in map.actors:
		if o != def and o.is_active() and not o.friendly() and o.faction == def.faction:
			if map.can_see(o, map.player) or Hex.distance(o.cell, def.cell) <= 6:
				o.hostile = true
				_add(o)


func _add(a: Actor) -> void:
	if not order.has(a):
		_join(a)
		order.append(a)


# --- AI -------------------------------------------------------------------------

func _enemies_of(a: Actor) -> Array:
	var out: Array = []
	for o in order:
		if not o.is_active() or o == a:
			continue
		if a.hostile != o.hostile and (o.is_player or o.is_companion or o.hostile or a.hostile):
			out.append(o)
	return out


func _ai_turn(a: Actor) -> void:
	if a.has_meta("broken"):
		await _flee(a)
		return
	var guard := 0
	while a.ap > 0 and active and guard < 20:
		guard += 1
		var foes := _enemies_of(a)
		if foes.is_empty():
			return
		foes.sort_custom(func(x, y): return Hex.distance(a.cell, x.cell) < Hex.distance(a.cell, y.cell))
		var t: Actor = foes[0]
		var dist := Hex.distance(a.cell, t.cell)
		# Throw a javelin first if one is carried and the target is not yet in reach.
		var w := a.sheet.weapon_def()
		if not CombatRules.has_ammo(a, w):
			# Nothing left to shoot: a blade if they carry one, or their hands.
			CombatRules.put_up_empty(a)
			a.ap -= 1
			continue
		var throw_w := _throwable(a)
		if not throw_w.is_empty() and dist >= 2 and dist <= CombatRules.weapon_range(throw_w) \
				and map.map.has_line_of_sight(a.cell, t.cell) and CombatRules.attack_ap(throw_w, false) <= a.ap:
			await attack(a, t, throw_w)
			if not map.player.is_active():
				return
			continue
		if attack_blocker(a, t, w, "torso") == "":
			await attack(a, t, w)
			if not map.player.is_active():
				return
			continue
		if dist <= CombatRules.weapon_range(w) and CombatRules.attack_ap(w, false) > a.ap:
			return  # in reach but out of breath; keep the AP as defense
		# Close in.
		var path := Pathfinder.find_path(map.map, a.cell, t.cell, map.occupied(a), 200, true)
		if path.is_empty():
			return
		var moved := false
		for step in path:
			var cost := CombatRules.move_ap(map.map, step, a)
			if cost > a.ap or map.actor_at(step) != null:
				break
			a.ap -= cost
			await map.step_actor(a, step, map.COMBAT_STEP_TIME)
			moved = true
			if Hex.distance(a.cell, t.cell) <= CombatRules.weapon_range(w) and attack_blocker(a, t, w, "torso") == "":
				break
		if not moved:
			return


func _throwable(a: Actor) -> Dictionary:
	for id in a.sheet.inventory.ids():
		var d := DB.item(id)
		if d.get("thrown", false):
			return d
	var w := a.sheet.weapon_def()
	if w.get("thrown", false):
		return w
	return {}


func _flee(a: Actor) -> void:
	var foes := _enemies_of(a)
	while a.ap > 0:
		if map.map_edge(a.cell):
			a.fled = true
			a.in_combat = false
			Game.say("%s flees the field." % a.display_name())
			return
		var best := a.cell
		var best_score := -999.0
		var occ := map.occupied(a)
		for n in Hex.neighbors(a.cell):
			if not map.map.is_walkable(n) or occ.has(n):
				continue
			var s := 0.0
			for f in foes:
				s += minf(12.0, Hex.distance(n, f.cell))
			if map.map_edge(n):
				s += 3.0
			if s > best_score:
				best_score = s
				best = n
		if best == a.cell:
			return
		var cost := CombatRules.move_ap(map.map, best, a)
		if cost > a.ap:
			return
		a.ap -= cost
		await map.step_actor(a, best, map.COMBAT_STEP_TIME)


# --- Overlay --------------------------------------------------------------------

func draw_overlay(ci: CanvasItem) -> void:
	if current != map.player or acting:
		return
	var h := map.hover
	var target := map.actor_at(h)
	var font := UITheme.BODY_FONT
	if target and not target.friendly():
		var w := map.player.sheet.weapon_def()
		var txt := "%d%%" % chance_for(map.player, target, w, "torso")
		if attack_blocker(map.player, target, w, "torso") != "":
			txt = "--"
		var p := Hex.to_pixel(h, Paint.HEX) + Vector2(-30, 14)
		ci.draw_string_outline(font, p, txt, HORIZONTAL_ALIGNMENT_CENTER, 60, 15, 4, Color.BLACK)
		ci.draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_CENTER, 60, 15, Color(1, 0.9, 0.6))
		return
	if h != _cached_hover:
		_cached_hover = h
		_cached_path = []
		if map.is_walkable_free(h):
			_cached_path = Pathfinder.find_path(map.map, map.player.cell, h, map.occupied(map.player), 60)
	var ap := map.player.ap
	var spent := 0
	for step in _cached_path:
		spent += CombatRules.move_ap(map.map, step, map.player)
		var ok := spent <= ap
		ci.draw_circle(Hex.to_pixel(step, Paint.HEX), 3.0, Color(0.5, 0.9, 0.4, 0.8) if ok else Color(0.9, 0.3, 0.2, 0.7))
	if not _cached_path.is_empty():
		var p := Hex.to_pixel(_cached_path[-1], Paint.HEX) + Vector2(-30, 16)
		var txt := "%d AP" % spent
		ci.draw_string_outline(font, p, txt, HORIZONTAL_ALIGNMENT_CENTER, 60, 14, 4, Color.BLACK)
		ci.draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_CENTER, 60, 14, Color(0.9, 0.95, 0.8) if spent <= ap else Color(1, 0.5, 0.4))
