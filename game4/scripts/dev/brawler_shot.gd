extends SceneTree
## Dev only: the beat 'em up. Plays a stage with fake key presses and saves screenshots.
##   godot --path game4 -s res://scripts/dev/brawler_shot.gd -- --shots=/tmp/x [--stage=test_goons] [--switch]
## --switch: starts the Titan battle from the Goodwill instead (martin_leads save), lets the party's
## attacks fizzle, and films the switch: lines, the transformation, the brawler.
var out := "/tmp"
var n := 0


func _initialize() -> void:
	_go.call_deferred()


func _shot(name: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, name])
	n += 1


## Key presses as input events (Input.action_press from here can land after the game's frame and
## never count as "just pressed").
func _key(action: StringName, down: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = down
	Input.parse_input_event(ev)


func _hold(action: StringName, t: float) -> void:
	_key(action, true)
	await create_timer(t).timeout
	_key(action, false)


func _tap(action: StringName) -> void:
	_key(action, true)
	await process_frame
	await process_frame
	_key(action, false)


func _go() -> void:
	var stage := "test_goons"
	var switch := false
	var rounds := 14
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		elif a.begins_with("--stage="):
			stage = a.get_slice("=", 1)
		elif a.begins_with("--rounds="):
			rounds = a.get_slice("=", 1).to_int()
		elif a == "--switch":
			switch = true
	var game: Node = root.get_node("Game")
	game.autopilot = true
	if switch:
		await _switch()
		return
	var b: CanvasLayer = load("res://scripts/brawler/brawler.gd").new()
	root.add_child(b)
	b.play(root, stage)
	await create_timer(0.8).timeout
	await _shot("card")
	await create_timer(2.0).timeout
	await _shot("start")
	# walk into the first goons and punch away
	for round in rounds:
		var dx: float = 0.0
		var dy: float = 0.0
		if not b.foes.is_empty():
			var f = b.foes[0]
			dx = f.gpos.x - b.hero.gpos.x
			dy = f.gpos.y - b.hero.gpos.y
		else:
			dx = 400.0
		if absf(dy) > 12.0:
			await _hold(&"crouch" if dy > 0 else &"move_up", minf(0.4, absf(dy) / 165.0))
		if absf(dx) > 110.0:
			await _hold(&"move_right" if dx > 0 else &"move_left", minf(0.6, (absf(dx) - 80.0) / 300.0))
		elif dx * b.hero.facing < 0:
			await _tap(&"move_right" if dx > 0 else &"move_left")
		for i in 3:
			await _tap(&"brawl_punch")
			await create_timer(0.12).timeout
			if round == 2 and i == 1:
				await _shot("combo")
		if round == 4:
			await _tap(&"brawl_jump")
			await create_timer(0.15).timeout
			await _tap(&"brawl_kick")
			await create_timer(0.08).timeout
			await _shot("jump_kick")
		await create_timer(0.5).timeout
		print("round ", round, " dx ", int(dx), " dy ", int(dy), " landed ", b.hits_landed, " foes ", b.foes.map(func(f): return f.hp), " hero ", b.hero.hp, " state ", b.hero.state)
		if round % 3 == 0 and round < 20:
			await _shot("fight_%d" % round)
	print("wave ", b.wave_i, " foes ", b.foes.size(), " hero hp ", b.hero.hp, " coins ", b.coins_got, " cam ", b.cam_x)
	await _shot("end")
	quit()


func _switch() -> void:
	var game: Node = root.get_node("Game")
	game.load_save_file("res://data/test_saves/martin_leads.cfg")
	game.change_scene(game.chapter_scene(), 0.0, 0.0)
	await create_timer(3.0).timeout
	var level: Node = root.get_tree().current_scene
	level.start_battle_spec({"id": "titan", "battle": "titan"}, {"no_intro": true})
	await create_timer(2.0).timeout
	await _shot("rpg_fight")
	var battle: Node = null
	for c in level.get_children():
		if c.get_script() == load("res://scripts/battle/battle.gd"):
			battle = c
	var t: Dictionary = battle.enemies[0]
	var c: Dictionary = battle._member("martin")
	if c == null:
		c = battle.party[0]
	battle._brawl_fizzle(t)
	await create_timer(0.4).timeout
	await _shot("no_effect")
	await create_timer(1.0).timeout
	battle._brawl()
	for i in 30:
		await create_timer(0.5).timeout
		if root.get_node("Game").has_method("advance_dialogue"):
			pass
		await _tap(&"confirm")
		if i % 2 == 0:
			await _shot("switch_%d" % i)
	# skip to the end of the stage: the battle's victory screen should follow
	for k in battle.get_children():
		if k.has_signal("ended"):
			k.ended.emit(true)
	await create_timer(5.0).timeout
	await _shot("after_clear")
	await create_timer(3.0).timeout
	await _shot("victory")
	quit()
