extends Node
## Testing aid for chapter 1 (never loaded in normal play):
##   godot --path game4 -- --autopilot=gssm            plays the loop with fake key presses
##   godot --path game4 -- --autopilot=gssm --shots=DIR also saves screenshots to DIR (needs a window)
##   godot --path game4 -- --autopilot=gssm_star        jumps into the gym fight with the team on 1 HP
##                                                       to play STAR PLAYER's entrance and the Coach heal
##   godot --path game4 -- --autopilot=gssm_moves       jumps into the gym fight and plays it through the
##                                                       menus: Ben's LONGBOW / ARROWS until he runs out,
##                                                       prints every hit, then the arrows recovered
## Wakes up as Sanjeev, checks the pile, walks into the gym, fights the battle by always picking
## the first move and target, then walks the Vishnu hallway and loots the locker room.

var plan := "gssm"
var shots := ""
var _n := 0
var lvl: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.get_slice("=", 1)
	_run()


func _run() -> void:
	if plan == "gssm_star":
		await _run_star()
		return
	if plan == "gssm_moves":
		await _run_moves()
		return
	if plan == "gssm_spar":
		await _run_spar()
		return
	if plan == "gssm_punch":
		await _run_punch()
		return
	RPG.reset()
	Game.set_prologue_outcome("protect_yes")
	Game.set_player_character("sanjeev")
	Game.set_chapter("courtyard")
	Game.change_scene(Game.CHAPTER_SCENES["courtyard"], 0.1, -1.0)
	await _wait(0.6)
	lvl = get_tree().current_scene
	await _wait(1.6)
	await _shot("intro_campus")
	await _wait(4.0)
	await _shot("intro_sinking")
	await _wait(1.8)
	await _shot("intro_lawn")
	await _tap(KEY_E)   # skip the rest of the opening
	await _wait(3.2)
	await _shot("courtyard_wake")
	await _settle()
	await _shot("courtyard")
	if plan == "gssm_glow":
		await _glow_tour()
		return
	if plan == "gssm_office":
		await _office_tour()
		return
	await _walk_to("pile")
	await _shot("courtyard_pile_prompt")
	await _tap(KEY_E)
	await _settle(true)
	print("[pilot] pile check passed: ", RPG.has_flag("courtyard/pile_scene"))
	await _walk_to("gym_door")
	await _wait(0.6)
	await _shot("courtyard_gym_edge")
	await _tap(KEY_E)
	await _wait(1.2)
	print("[pilot] area: ", lvl.area_id)
	# Talk through the gym's entrance lines (Joseph, then Sanjeev about the rubble).
	await _settle(true)
	await _shot("gym")
	# Walk left: Mabel spots you first (talk through it), then on into the battle.
	_press(KEY_A)
	while not lvl.busy:
		await _wait(0.05)
	_release(KEY_A)
	# Mabel's scene runs into Coach's spar (or the gym fight standing in for it); _fight talks
	# through the lines first. If the spar was its own battle, the gym fight is still further left.
	await _fight()
	print("[pilot] mabel scene passed: ", RPG.has_flag("gym/mabel_met"))
	# A few steps from Coach: the group talk. Then the chained exit doors, and talking to Coach
	# ("Why is the door locked?" and on, always the first option) ends in the gym fight.
	if not RPG.has_flag("gym/fight"):
		_press(KEY_A)
		var tw := 0.0
		while not lvl.busy and tw < 6.0:
			await _wait(0.05)
			tw += 0.05
		_release(KEY_A)
		await _settle()
		print("[pilot] group talk: ", RPG.has_flag("gym/group_talk"))
		await _walk_to("exit_locked")
		await _tap(KEY_E)
		await _wait(0.4)
		await _settle()
		print("[pilot] door seen: ", RPG.has_flag("gym/door_seen"))
		await _walk_to("coach_talk")
		await _tap(KEY_E)
		await _wait(0.4)
		await _fight()
	print("[pilot] after battle, area %s, fight flag %s" % [lvl.area_id, RPG.has_flag("gym/fight")])
	await _menu_tour()
	await _walk_to("volley_bin")
	await _tap(KEY_E)
	await _settle(true)
	await _walk_to("hall_door")
	await _tap(KEY_E)
	await _wait(1.2)
	await _shot("west_hall")
	await _walk_to("locker_door")
	await _tap(KEY_E)
	await _wait(1.2)
	await _shot("locker_room")
	await _walk_to("locker")
	await _tap(KEY_E)
	await _settle(true)
	# Walking up to the bench is enough to spot what's under it; E picks it up.
	await _walk_to("bench")
	await _wait(0.4)
	await _tap(KEY_E)
	await _settle(true)
	await _shot("locker_room_after")
	print("[pilot] silver %d, items %s" % [RPG.silver, RPG.items])
	await _tap(KEY_TAB)
	await _wait(0.4)
	await _tap(KEY_D)
	await _wait(0.3)
	await _shot("menu_items")
	await _tap(KEY_TAB)
	await _wait(0.3)
	print("[pilot] done")
	get_tree().quit()


## Gym fight, fast: the team starts on 1 HP so STAR PLAYER shows up right away; the party hits
## harder so she gets low and Coach O'Connor feeds himself to her. Shots of each step.
func _run_star() -> void:
	RPG.reset()
	Game.set_prologue_outcome("protect_yes")
	Game.set_player_character("sanjeev")
	RPG.set_place("gym", 1500.0)
	for f in ["gym/mabel_met", "gym/spar", "gym/spar_xp", "gym/levelup_tut", "gym/group_talk"]:
		RPG.set_flag(f)   # skip the story scenes before the fight
	Game.set_chapter("gssm")
	Game.change_scene(Game.CHAPTER_SCENES["gssm"], 0.1, -1.0)
	await _wait(1.0)
	lvl = get_tree().current_scene
	await _settle()
	lvl.start_battle_thing("fight")
	var b: Node = null
	while b == null:
		await _wait(0.1)
		for c in lvl.get_children():
			if c.get_script() == lvl.BATTLE:
				b = c
	while b.enemies.is_empty():
		await _wait(0.1)
	for e: Dictionary in b.enemies:
		e["hp"] = 1
	for p: Dictionary in b.party:
		p["hp"] = 40
		p["max"] = 40
		p["atk"] = 4
	var seen := {}
	var t := 0.0
	var guard_next := false
	while t < 400.0 and is_instance_valid(b) and b.visible:
		var star: Node = null
		for n in b._stage.get_children():
			if n is AnimatedSprite2D and (n as AnimatedSprite2D).sprite_frames.has_animation(&"transform"):
				star = n
		if star:
			var a := String((star as AnimatedSprite2D).animation)
			var key := "%s_%d" % [a, (star as AnimatedSprite2D).frame]
			for want in ["walk_in_3", "stand_0", "transform_6", "transform_11", "spike_3", "eat_2", "eat_5", "eat_9", "down_0"]:
				if key == want and not seen.has(want):
					seen[want] = true
					print("[pilot] star: ", want, "  coach eaten: ", b._eaten, "  log: ", b._log.text)
					await _shot("star_" + want)
		for e: Dictionary in b.enemies:
			if e["id"] == "mabel":
				var mn := e["node"] as AnimatedSprite2D
				if mn.animation == &"idle" and b._boss_done and not seen.has("run_0") and star == null:
					seen["run_0"] = true
					await _shot("star_run_0")
				if mn.animation == &"walk" and mn.speed_scale > 1.0:
					for k in [[700.0, "run_1"], [900.0, "run_2"], [1050.0, "run_3"]]:
						if mn.position.x > k[0] and not seen.has(k[1]):
							seen[k[1]] = true
							await _shot("star_" + k[1])
		if b._boss_done and not seen.has("corner") and not b._coach.is_empty() and absf((b._coach["node"] as Node2D).position.x - b.COACH_CORNER[0]) < 2.0:
			seen["corner"] = true
			await _shot("star_coach_corner")
		if seen.has("down_0"):
			await _wait(3.0)
			break
		# never mash on something that can't be picked (LONGBOW with no arrows): move down to the
		# next usable option, and if nothing in this menu is usable, back out and GUARD instead
		if b._choosing == "menu" and not b._options.is_empty():
			var names: Array = b._options.map(func(o: Dictionary) -> String: return String(o["name"]))
			var cur: Dictionary = b._options[b._index]
			var key := -1
			if guard_next:
				if names.has("GUARD"):
					if cur["name"] == "GUARD":
						guard_next = false
						key = KEY_E
					else:
						key = KEY_DOWN
				else:
					key = KEY_Q
			elif cur.has("blocked"):
				var all_blocked := true
				for o: Dictionary in b._options:
					all_blocked = all_blocked and o.has("blocked")
				if all_blocked:
					guard_next = true
					key = KEY_Q
				else:
					key = KEY_DOWN
			if key != -1:
				await _tap(key)
				await _wait(0.05)
				t += 0.13
				continue
		await _tap(KEY_E)
		await _wait(0.05)
		t += 0.13
	for e: Dictionary in b.enemies:
		print("[pilot] %s hp %d/%d down %s" % [e["name"], e["hp"], e["max"], e["down"]])
	print("[pilot] star test done, saw ", seen.keys())
	get_tree().quit()


## --autopilot=gssm_punch [--sanjeev_down]: the gym fight up to STAR PLAYER eating Coach and her punch
## on Sanjeev. With --sanjeev_down he is knocked out first, so he gets up for his line and drops again.
## Shots every half second from the eat on.
func _run_punch() -> void:
	var knock := OS.get_cmdline_user_args().has("--sanjeev_down")
	RPG.reset()
	Game.set_prologue_outcome("protect_yes")
	Game.set_player_character("sanjeev")
	RPG.set_place("gym", 1500.0)
	for f in ["gym/mabel_met", "gym/spar", "gym/spar_xp", "gym/levelup_tut", "gym/group_talk"]:
		RPG.set_flag(f)   # skip the story scenes before the fight
	Game.set_chapter("gssm")
	Game.change_scene(Game.CHAPTER_SCENES["gssm"], 0.1, -1.0)
	await _wait(1.0)
	lvl = get_tree().current_scene
	await _settle()
	lvl.start_battle_thing("fight")
	var b: Node = null
	while b == null:
		await _wait(0.1)
		for c in lvl.get_children():
			if c.get_script() == lvl.BATTLE:
				b = c
	while b.enemies.is_empty():
		await _wait(0.1)
	for e: Dictionary in b.enemies:
		e["hp"] = 1
	for p: Dictionary in b.party:
		p["hp"] = 40
		p["max"] = 40
		p["atk"] = 4
	var knocked := false
	var t := 0.0
	var since := -1.0
	var next_shot := 0.0
	var open_for := 0.0
	while t < 400.0 and is_instance_valid(b) and b.visible:
		for e: Dictionary in b.enemies:
			if e["id"] == b._boss_id() and not b._eaten and not e["down"]:
				var at := int(ceil(int(e["max"]) * float(b.data["boss"].get("heal_at", 0.4)))) + 1
				e["hp"] = mini(int(e["hp"]), at)
				if knock and not knocked and b._boss_done:
					for p: Dictionary in b.party:
						if p["id"] == "sanjeev":
							p["hp"] = 0
							p["down"] = true
							(p["node"] as PartyMember).knock_down()
							b._refresh()
							knocked = true
							print("[pilot] Sanjeev knocked out before the eat")
		if b._eaten and since < 0.0:
			since = t
		if since >= 0.0:
			if t >= next_shot:
				next_shot = t + 0.5
				var sj := ""
				for p: Dictionary in b.party:
					if p["id"] == "sanjeev":
						var sp := (p["node"] as PartyMember).sprite
						sj = "%s%d_hp%d" % [sp.animation, sp.frame, p["hp"]]
				await _shot("punch_%s_%s" % ["down" if knock else "up", sj])
			if t - since > 22.0:
				break
			await _wait(0.1)
			t += 0.1
			if lvl._talk_box.is_open:
				open_for += 0.1
				if open_for > 1.6:
					open_for = 0.0
					await _tap(KEY_E)
			else:
				open_for = 0.0
			continue
		await _tap(KEY_E)
		await _wait(0.05)
		t += 0.13
	for p: Dictionary in b.party:
		print("[pilot] %s hp %d down %s" % [p["name"], p["hp"], p["down"]])
	print("[pilot] punch test done")
	get_tree().quit()


## --autopilot=gssm_spar: Coach's tutorial on the battle screen. Reads every line (a shot each), tries
## the wrong button where only one is allowed, then the right one, and checks it ends back on the map.
func _run_spar() -> void:
	RPG.reset()
	Game.set_prologue_outcome("protect_yes")
	Game.set_player_character("joseph")
	RPG.set_place("gym", 1500.0)
	Game.set_chapter("gssm")
	Game.change_scene(Game.CHAPTER_SCENES["gssm"], 0.1, -1.0)
	await _wait(1.0)
	lvl = get_tree().current_scene
	# The gym scene may start the spar by itself (the story's Coach scene): read through it until
	# a battle shows up; if the level settles with none, start the spar here.
	var b: Node = null
	var idle := 0.0
	while b == null:
		await _wait(0.2)
		for c in lvl.get_children():
			if c.get_script() == lvl.BATTLE:
				b = c
		if b != null:
			break
		if lvl._talk_box.is_open:
			idle = 0.0
			await _tap(KEY_E)
		elif not lvl.busy:
			idle += 0.2
			if idle > 3.0:
				lvl._start_battle({"battle": "gym_spar", "id": "pilot_spar", "kind": "fight"})
				idle = -999.0
	print("[pilot] in the spar")
	print("[pilot] bag at the start: ", RPG.items)
	var n := 0
	var t := 0.0
	var last_menu := ""
	var rizz := OS.get_cmdline_user_args().has("--spar_rizz")
	var free_done := {}
	while t < 300.0 and is_instance_valid(b) and b.visible:
		if lvl._talk_box.is_open:
			await _wait(0.9)
			if lvl._talk_box.is_open:
				n += 1
				await _shot("spar_%02d" % n)
				await _tap(KEY_E)
				await _wait(0.3)
			continue
		if b._choosing == "menu" and b._lesson_only != "":
			var want: String = b._lesson_only
			if b._menu_title.text != last_menu:
				last_menu = b._menu_title.text
				n += 1
				await _shot("spar_%02d_only_%s" % [n, want])
				var wrong := 0 if b._options[0]["name"] != want else 1
				b._index = wrong
				await _tap(KEY_E)
				await _wait(0.3)
				print("[pilot] pressed %s while only %s works: still in %s (%s)" % [b._options[wrong]["name"], want, b._menu_title.text, b._choosing])
				if want != "BACK":
					await _tap(KEY_Q)
					await _wait(0.3)
					print("[pilot] back while locked: still in ", b._menu_title.text)
			if want == "BACK":
				await _tap(KEY_Q)
			else:
				await _pick(b, want)
			await _wait(0.4)
			continue
		if b._choosing == "menu" and b._lesson_free and not b._current.is_empty():
			var who: String = b._current["id"]
			if free_done.has(who):
				await _wait(0.1)
				continue
			free_done[who] = true
			n += 1
			await _shot("spar_%02d_free_%s" % [n, who])
			while not b._menu_title.text.begins_with(b._current["name"]):
				await _tap(KEY_Q)
				await _wait(0.3)
			# a potion first: Coach must stop it
			await _pick(b, "ITEMS")
			print("[pilot] %s's items: %s" % [who, b._options.map(func(o: Dictionary) -> String: return o["name"])])
			for o: Dictionary in b._options:
				if String(o["name"]).contains("POTION"):
					await _pick(b, o["name"])
					break
			if b._choosing == "target":
				await _tap(KEY_E)
			while not lvl._talk_box.is_open:
				await _wait(0.1)
			while lvl._talk_box.is_open:
				await _wait(0.9)
				n += 1
				await _shot("spar_%02d_potion_%s" % [n, who])
				await _tap(KEY_E)
				await _wait(0.3)
			while b._choosing != "menu":
				await _wait(0.1)
			print("[pilot] after the potion: %s, potions in bag %d" % [b._menu_title.text, int(RPG.items.get("Small Health Potion", 0))])
			await _pick(b, "ACTIONS")
			if who == "joseph":
				if rizz:
					await _pick(b, "MAGIC")
					await _pick(b, "RIZZ")
				else:
					await _pick(b, "PHYSICAL")
					await _pick(b, "GLIZZY BASH")
			elif who == "sanjeev":
				await _pick(b, "MAGIC")
				await _pick(b, "FIREBOLT")
				print("[pilot] coach hp before firebolt %d/%d" % [b.enemies[0]["hp"], b.enemies[0]["max"]])
			elif rizz:
				await _pick(b, "PHYSICAL")
				await _pick(b, "SHADOW BACKSHOT")
			else:
				await _pick(b, "PHYSICAL")
				await _pick(b, "LONGBOW")
				if b._menu_title.text.begins_with("ARROWS"):
					b._index = 0
					await _tap(KEY_E)
					await _wait(0.3)
			if b._choosing == "target":
				await _wait(0.3)
				n += 1
				await _shot("spar_%02d_aim_%s" % [n, who])
				await _tap(KEY_E)
			continue
		await _wait(0.1)
		t += 0.1
	print("[pilot] arrows %d, potions %d" % [int(RPG.items.get("Arrow", 0)), int(RPG.items.get("Small Health Potion", 0))])
	await _wait(1.5)
	print("[pilot] spar over: battle gone %s, level busy %s" % [not is_instance_valid(b), lvl.busy])
	await _shot("spar_after")
	get_tree().quit()


func _pick(b: Node, name: String) -> void:
	for i in b._options.size():
		if b._options[i]["name"] == name:
			b._index = i
	b._draw_menu()
	await _tap(KEY_E)
	await _wait(0.35)


## --autopilot=gssm_moves: the gym fight through the real menus. Enemies get 12 HP so it lasts a few rounds.
func _run_moves() -> void:
	RPG.reset()
	Game.set_prologue_outcome("protect_yes")
	Game.set_player_character("sanjeev")
	RPG.set_place("gym", 1500.0)
	for f in ["gym/mabel_met", "gym/spar", "gym/spar_xp", "gym/levelup_tut", "gym/group_talk"]:
		RPG.set_flag(f)   # skip the story scenes before the fight
	Game.set_chapter("gssm")
	Game.change_scene(Game.CHAPTER_SCENES["gssm"], 0.1, -1.0)
	await _wait(1.0)
	lvl = get_tree().current_scene
	await _settle()
	lvl.start_battle_thing("fight")
	var b: Node = null
	while b == null:
		await _wait(0.1)
		for c in lvl.get_children():
			if c.get_script() == lvl.BATTLE:
				b = c
	while b.enemies.is_empty():
		await _wait(0.1)
	# the opening lines (Coach's turn-order lesson): a shot of each
	var opened := 0
	while b.round_no == 0:
		if lvl._talk_box.is_open:
			await _wait(1.4)
			opened += 1
			await _shot("gym_open_%d" % opened)
			await _tap(KEY_E)
			await _wait(0.3)
		else:
			await _wait(0.1)
	RPG.add_item("Banana", 1)
	for e: Dictionary in b.enemies:
		e["hp"] = 12
		e["max"] = 12
	for p: Dictionary in b.party:
		print("[pilot] %s hp %d mana %d/%d stamina %d atk %d def %d int %d" % [p["name"], p["hp"], p["mana"], p["mana_max"], p["stamina"], p["atk"], p["def"], p["int"]])
		p["hp"] = 40
		p["max"] = 40
	var hp := {}
	var ben_turns := 0
	var jo_turns := 0
	var item_tried := false
	var last_log := ""
	var t := 0.0
	var last_talk := ""
	var talk_n := 0
	var star_shots := 0
	var eat_shots := 0
	var cheated := false
	var loot_shot := false
	var lose_shot := false
	while t < 300.0 and is_instance_valid(b) and b.visible:
		if b._boss_done and star_shots < 60 and not b._eaten and not lvl._talk_box.is_open and b._choosing == "":
			# the STAR PLAYER entrance, frame by frame-ish
			star_shots += 1
			await _shot("star_%02d" % star_shots)
			await _wait(0.25)
			continue
		if b._eaten and eat_shots < 40 and not lvl._talk_box.is_open and b._choosing == "":
			eat_shots += 1
			await _shot("eat_%02d" % eat_shots)
			await _wait(0.2)
			continue
		if eat_shots >= 40 and not cheated and (OS.get_cmdline_user_args().has("--quick_win") or OS.get_cmdline_user_args().has("--quick_lose")):
			# skip the long rest of the fight: the star player (or the party) is one hit from done
			cheated = true
			var lose := OS.get_cmdline_user_args().has("--quick_lose")
			for c: Dictionary in (b.party if lose else b.enemies):
				c["hp"] = 1
			if lose:
				for e: Dictionary in b.enemies:
					e["hp"] = 99
					e["max_hp"] = 99
			print("[pilot] cheat: ", "party" if lose else "star player", " at 1 HP")
		if b._log.text.begins_with("VICTORY") and not loot_shot:
			loot_shot = true
			for i in 6:
				await _wait(1.0)
				await _shot("win_%02d" % i)
		if b._log.text.contains("knocked out") and b._alive(b.party).is_empty() and not lose_shot:
			lose_shot = true
			for i in 6:
				await _wait(0.8)
				await _shot("lose_%02d" % i)
		if lvl._talk_box.is_open and lvl._talk_box._text.text != last_talk:
			# a story line mid-fight: let it type out, then a shot
			last_talk = lvl._talk_box._text.text
			await _wait(1.6)
			talk_n += 1
			print("[pilot] talk: ", last_talk)
			await _shot("talk_%02d" % talk_n)
			continue
		for c: Dictionary in b.party + b.enemies:
			var k: String = c["name"]
			if hp.has(k) and int(hp[k]) != int(c["hp"]):
				print("[pilot] %s %d -> %d   (%s)" % [k, hp[k], c["hp"], b._log.text])
			hp[k] = c["hp"]
		if b._log.text != last_log:
			last_log = b._log.text
			for key in ["A blessing", "RIZZ!", "JOSEPH KNEELS", "is blessed", "GLIZZY"]:
				if last_log.contains(key):
					await _wait(0.5 if key != "A blessing" else 0.45)
					await _shot("log_" + key.to_lower().replace(" ", "_").replace("!", ""))
			for c: Dictionary in b.party + b.enemies:
				for e: Dictionary in c.get("effects", []):
					print("[pilot]   effect on %s: %s %d turns" % [c["name"], e["kind"], e["turns"]])
		if b._choosing == "menu" and not b._current.is_empty() and b._current["id"] == "sanjeev" and b._menu_title.text.begins_with("SANJEEV") and not item_tried:
			# one free item, then still a move
			item_tried = true
			await _wait(0.3)
			await _tap(KEY_S)              # ITEMS
			await _tap(KEY_E)
			await _wait(0.2)
			print("[pilot] items: ", b._options.map(func(o: Dictionary) -> String: return o["name"]))
			await _tap(KEY_E)              # first item
			await _wait(0.2)
			await _tap(KEY_E)              # first target
			while b._choosing != "menu":
				await _wait(0.1)
			await _wait(0.3)
			await _shot("sanjeev_after_item")
			print("[pilot] after the item, still %s's turn: %s, ITEMS: %s" % [b._current["name"], b._menu_title.text, b._options[1].get("blocked", "open")])
			continue
		if b._choosing == "menu" and not b._current.is_empty() and b._current["id"] == "joseph" and b._menu_title.text.begins_with("JOSEPH") and jo_turns < 3:
			jo_turns += 1
			await _wait(0.3)
			await _tap(KEY_E)              # ACTIONS
			await _wait(0.15)
			if jo_turns == 2:
				await _tap(KEY_S)          # MAGIC
				await _wait(0.1)
			await _tap(KEY_E)
			await _wait(0.25)
			if jo_turns == 3:
				await _tap(KEY_S)          # GLIZZY BASH
				await _wait(0.1)
			await _shot("joseph_%d_moves" % jo_turns)
			print("[pilot] joseph's moves: ", b._options.map(func(o: Dictionary) -> String: return o["name"] + (" [blocked]" if o.has("blocked") else "")))
			await _tap(KEY_E)
			await _wait(0.25)
			if jo_turns == 1:
				await _shot("joseph_prayers")
				print("[pilot] prayers: ", b._options.map(func(o: Dictionary) -> String: return o["name"]))
				await _tap(KEY_S)          # STRENGTH
				await _wait(0.1)
				await _tap(KEY_E)
				await _wait(0.2)
				await _tap(KEY_D)          # Ben
				await _wait(0.1)
			await _tap(KEY_E)              # target
			await _wait(0.1)
			continue
		if b._choosing == "menu" and not b._current.is_empty() and b._current["id"] == "ben" and b._menu_title.text.begins_with("BEN"):
			ben_turns += 1
			await _wait(0.3)
			await _shot("ben_%d_root" % ben_turns)
			await _tap(KEY_E)            # ACTIONS
			await _wait(0.2)
			await _tap(KEY_E)            # PHYSICAL
			await _wait(0.3)
			await _shot("ben_%d_physical" % ben_turns)
			print("[pilot] ben's moves: ", b._options.map(func(o: Dictionary) -> String: return o["name"] + (" [blocked]" if o.has("blocked") else "")))
			if b._options[0].has("blocked"):
				await _tap(KEY_S)
				await _tap(KEY_S)     # PUNCH
				await _wait(0.2)
				await _tap(KEY_E)
			else:
				await _tap(KEY_E)        # LONGBOW -> ARROWS
				await _wait(0.3)
				await _shot("ben_%d_arrows" % ben_turns)
				print("[pilot] arrows menu: ", b._menu_title.text, " ", b._options.map(func(o: Dictionary) -> String: return o["name"]))
				await _tap(KEY_E)
			await _wait(0.2)
			await _tap(KEY_E)            # target
			await _wait(0.1)
			continue
		await _unstick(b)
		await _tap(KEY_E)
		await _wait(0.05)
		t += 0.13
	print("[pilot] after the fight: arrows %d, log %s" % [int(RPG.items.get("Arrow", 0)), last_log])
	for id: String in ["joseph", "sanjeev", "ben"]:
		print("[pilot] %s mana now %d" % [id, RPG.mana_now(id)])
	get_tree().quit()


## Opens the game menu, spends level-up points on Joseph, looks at the items tab, closes it.
func _menu_tour() -> void:
	await _wait(0.6)
	await _shot("after_battle_toast")
	await _wait(2.5)
	await _tap(KEY_TAB)
	await _wait(0.5)
	await _shot("menu_party")
	await _tap(KEY_E)
	await _wait(0.3)
	await _tap(KEY_D)
	await _tap(KEY_D)
	await _tap(KEY_S)
	await _tap(KEY_D)
	await _wait(0.3)
	await _shot("menu_levelup")
	await _tap(KEY_E)
	await _wait(0.3)
	await _shot("menu_spent")
	print("[pilot] joseph lv %d, points left %d, spent %s" % [RPG.level_of("joseph"), RPG.points_of("joseph"), RPG.progress.get("joseph", {}).get("spent", {})])
	await _tap(KEY_TAB)
	await _wait(0.5)
	print("[pilot] menu closed, busy ", lvl.busy)


## Holds A or D until the thing is the one you'd use (or, with any_spot, until standing on its x).
func _walk_to(thing_id: String, any_spot := false) -> void:
	var target := -1.0
	for t: Dictionary in lvl.area["things"]:
		if t["id"] == thing_id:
			target = t["x"]
	if target < 0:
		print("[pilot] no thing ", thing_id)
		return
	var key := KEY_D if target > lvl.player.position.x else KEY_A
	_press(key)
	var timeout := 12.0
	while timeout > 0.0:
		if any_spot and absf(lvl.player.position.x - target) < 20.0:
			break
		if not any_spot and not lvl._near.is_empty() and lvl._near["id"] == thing_id and absf(lvl.player.position.x - target) < 30.0:
			break
		if lvl.busy:
			break
		timeout -= 0.03
		await _wait(0.03)
	_release(key)
	await _wait(0.2)


## Presses U until nothing is going on (dialogue, the yes/no box, a die roll). With shoot, grabs
## the yes/no box and the landed die.
func _settle(shoot := false) -> void:
	var asked := false
	var landed := false
	while lvl.busy or lvl._talk_box.is_open:
		if shoot and not asked and lvl.dice._ask_open:
			await _wait(0.3)
			await _shot("roll_ask")
			asked = true
		if shoot and not landed and lvl.dice._landed and lvl.dice._root.visible:
			await _wait(1.4)
			await _shot("roll_landed")
			landed = true
		await _tap(KEY_E)
		await _wait(0.15)
	await _wait(0.3)


## Watches the fight every frame and grabs one shot each of: someone walking over, Ben's arrow
## in flight, and a red hit flash.
func _watch_fight() -> void:
	var want := {"battle_walk": true, "battle_bow": true, "battle_arrow": true, "battle_hit": true}
	var t := 0.0
	while not want.is_empty() and t < 200.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var b: Node = null
		for c in lvl.get_children():
			if c.get_script() == lvl.BATTLE:
				b = c
		if b == null:
			continue
		for c: Dictionary in b.party:
			var pm := c["node"] as PartyMember
			if want.has("battle_bow") and pm.sprite.animation == &"bow" and pm.sprite.frame == 2:
				want.erase("battle_bow")
				await _shot("battle_bow")
			if want.has("battle_walk") and pm.sprite.animation == &"walk" and absf(pm.position.x - c["x"]) > 60.0:
				want.erase("battle_walk")
				await _shot("battle_walk")
		for c: Dictionary in b.party + b.enemies:
			if want.has("battle_hit") and (c["node"] as Node2D).modulate.g < 0.3 and not c["down"]:
				want.erase("battle_hit")
				await _shot("battle_hit")
		if want.has("battle_arrow"):
			for n in b._stage.get_children():
				if n is Line2D and String(n.name).begins_with("Arrow"):
					want.erase("battle_arrow")
					await _shot("battle_arrow")
					break


func _fight() -> void:
	_watch_fight()
	var b: Node = null
	var t := 0.0
	var shot_at := [3.0, 16.0]
	var turn_shots := 0
	var seen_battle := false
	while t < 400.0:
		for c in lvl.get_children():
			if c.get_script() == lvl.BATTLE:
				b = c
		# Before the fight there can be talk (U moves it on); only give up once a fight has come
		# and gone, or nothing has started after 60 s.
		if b == null and not lvl.busy and (seen_battle or t > 8.0):
			return
		if b != null and not seen_battle:
			seen_battle = true
			# The pilot only ever picks the first move, which isn't enough to win the gym fight
			# at the real numbers: give the party 40 HP and max ATTACK so the test reaches the end.
			while is_instance_valid(b) and b.party.is_empty():
				await _wait(0.1)
			for p: Dictionary in b.party:
				p["hp"] = 40
				p["max"] = 40
				p["atk"] = 20
		if b and is_instance_valid(b) and b._choosing == "menu" and turn_shots < 3:
			await _wait(0.3)
			turn_shots += 1
			await _shot("battle_turn")
		if b and not shot_at.is_empty() and t >= shot_at[0]:
			shot_at.pop_front()
			await _shot("battle")
		if b and is_instance_valid(b):
			_quick_win_tick(b)
			await _unstick(b)
		if b == null and lvl.busy:
			# Coach's menu walkthrough after the spar: TAB opens the menu, U picks / upgrades,
			# D puts a point in before U levels up.
			await _tap(KEY_TAB)
			for c in lvl.get_children():
				if c.get_script() == lvl.GAME_MENU and c.tutorial and "spend" in c.allow:
					await _shot("levelup_spend")
					await _tap(KEY_D)
					await _wait(0.1)
		await _tap(KEY_E)
		await _wait(0.12)
		t += 0.2
		if b and not is_instance_valid(b):
			b = null
	print("[pilot] battle timed out")


## Always pressing U gets stuck on a greyed-out option (no STAMINA for the move, ITEMS already
## used this turn): back out to the top of the turn menu and GUARD instead.
func _unstick(b: Node) -> void:
	if b._choosing != "menu" or b._options.is_empty() or not b._options[b._index].has("blocked"):
		return
	for i in 3:
		await _tap(KEY_Q)
		await _wait(0.1)
	await _tap(KEY_S)
	await _tap(KEY_S)
	await _wait(0.1)


func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_n += 1
	img.save_png("%s/%02d_%s.png" % [shots, _n, name])


func _key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)


func _press(code: Key) -> void:
	_key(code, true)


func _release(code: Key) -> void:
	_key(code, false)


func _tap(code: Key) -> void:
	_press(code)
	await _wait(0.08)
	_release(code)


## --autopilot=gssm_glow: stand at a few distances from the courtyard's gym exit and shoot the
## glow at the bright and dim ends of its pulse.
func _glow_tour() -> void:
	for x in [800.0, 450.0, 200.0, float(lvl.area["width"]) - 260.0]:
		lvl.player.position.x = x
		for f in lvl.followers:
			f.position.x = x + 90.0
		await _wait(1.2)
		await _shot("glow_%d_a" % int(x))
		await _wait(1.1)
		await _shot("glow_%d_b" % int(x))


## --autopilot=gssm_office: Dr. Parshall's office, locked and then with the door open.
func _office_tour() -> void:
	lvl._enter_area("parshall_office", 300.0)
	for open in [false, true]:
		if open:
			RPG.set_flag("office/door_open")
			lvl.refresh_decals()
		for x in [300.0, 700.0, 1100.0, 1650.0]:
			lvl.player.position.x = x
			for f in lvl.followers:
				f.position.x = x - 90.0
			await _wait(1.2)
			await _shot("office_%s_%d" % ["open" if open else "locked", int(x)])
	await _tap(KEY_E)   # search the supplies
	for i in 6:
		await _wait(0.5)
		if not lvl.busy:
			break
		await _tap(KEY_E)
	await _wait(0.4)
	await _shot("office_stash_popup")
	await _wait(3.6)
	await _shot("office_stash_after")
	print("[pilot] stash taken: ", RPG.has_flag("parshall_office/stash"), " arrows ", RPG.items.get("Arrow", 0))
	lvl.player.position.x = 672.0
	await _wait(1.0)
	await _tap(KEY_E)
	await _wait(1.5)
	await _shot("office_whiteboard_closeup")


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


## --quick_win: keeps every enemy one hit from done so a full run reaches the end of a fight. The
## STAR PLAYER is kept just above the point where she eats Coach, so the eat and punch scenes still
## play; after that she is at 1 HP too.
func _quick_win_tick(b: Node) -> void:
	if not OS.get_cmdline_user_args().has("--quick_win"):
		return
	for e: Dictionary in b.enemies:
		if e["down"] or int(e["hp"]) <= 1 or String(e["id"]) == "coach":
			continue
		if e["id"] == b._boss_id() and not b._eaten:
			var at := int(ceil(int(e["max"]) * float(b.data["boss"].get("heal_at", 0.4)))) + 1
			e["hp"] = mini(int(e["hp"]), at)
		elif not b._eat_pending:
			e["hp"] = 1

