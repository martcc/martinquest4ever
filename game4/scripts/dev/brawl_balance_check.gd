extends SceneTree
## Dev only: plays a brawler stage with a bot and prints how it went, to check the balance.
##   godot --headless --path game4 -s res://scripts/dev/brawl_balance_check.gd -- --style=spam [--stage=test_goons] [--secs=40]
## --style=spam: walks up to the nearest foe and jump kicks, over and over (what Martín did)
## --style=mix: punch combos, kicks, the odd jump kick
var style := "spam"


func _initialize() -> void:
	_go.call_deferred()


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
	var secs := 40.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--style="):
			style = a.get_slice("=", 1)
		elif a.begins_with("--stage="):
			stage = a.get_slice("=", 1)
		elif a.begins_with("--secs="):
			secs = a.get_slice("=", 1).to_float()
	var game: Node = root.get_node("Game")
	game.autopilot = true
	var b: CanvasLayer = load("res://scripts/brawler/brawler.gd").new()
	root.add_child(b)
	b.play(root, stage)
	await create_timer(3.0).timeout
	var t0 := Time.get_ticks_msec()
	var knocks := 0
	var downs := {}
	var hero_downs := 0
	var was_down := false
	var killed := 0
	var seen := {}
	var step := 0
	while (Time.get_ticks_msec() - t0) / 1000.0 < secs:
		step += 1
		for f in b.foes:
			seen[f] = true
			var d: bool = f.state == &"down"
			if d and not downs.get(f, false):
				knocks += 1
			downs[f] = d
		if b.hero.state == &"down" and not was_down:
			hero_downs += 1
		was_down = b.hero.state == &"down"
		if b.hero.state == &"dead":
			print("KO at ", (Time.get_ticks_msec() - t0) / 1000.0)
			break
		if b.foes.is_empty():
			await _hold(&"move_right", 0.4)
			continue
		var f = b.foes[0]
		var best := 1e9
		for g in b.foes:
			var dd: float = g.gpos.distance_to(b.hero.gpos)
			if dd < best:
				best = dd
				f = g
		var dx: float = f.gpos.x - b.hero.gpos.x
		var dy: float = f.gpos.y - b.hero.gpos.y
		if absf(dy) > 12.0:
			await _hold(&"crouch" if dy > 0 else &"move_up", minf(0.3, absf(dy) / 165.0))
			continue
		if absf(dx) > 110.0:
			await _hold(&"move_right" if dx > 0 else &"move_left", minf(0.4, (absf(dx) - 80.0) / 300.0))
			continue
		if dx * b.hero.facing < 0:
			await _tap(&"move_right" if dx > 0 else &"move_left")
		if style == "spam":
			await _tap(&"brawl_jump")
			await create_timer(0.12).timeout
			await _tap(&"brawl_kick")
			await create_timer(0.6).timeout
		else:
			var r := step % 4
			if r == 3:
				await _tap(&"brawl_jump")
				await create_timer(0.12).timeout
				await _tap(&"brawl_kick")
				await create_timer(0.7).timeout
			elif r == 2:
				await _tap(&"brawl_kick")
				await create_timer(0.45).timeout
			else:
				for i in 3:
					await _tap(&"brawl_punch")
					await create_timer(0.12).timeout
				await create_timer(0.35).timeout
	var left := 0
	for f in b.foes:
		left += f.hp
	for f in seen:
		if not is_instance_valid(f) or not b.foes.has(f):
			killed += 1
	print("RESULT style=%s stage=%s secs=%.0f hero_hp=%d/%d hero_downs=%d foe_knockdowns=%d killed=%d foes_left=%d foe_hp_left=%d wave=%d hits=%d" % [
		style, stage, secs, b.hero.hp, b.hero.max_hp, hero_downs, knocks, killed, b.foes.size(), left, b.wave_i, b.hits_landed])
	quit()
