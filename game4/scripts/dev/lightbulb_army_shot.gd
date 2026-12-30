extends SceneTree
## Dev only: Dr. Lightbulb's new robots (zap_bot, floodlight, fuse; tools/build_lightbulb_army.py).
## Each one alone against Martin standing still on its line: counts the hits that land on him, films
## its moves, then Martin punches it out.
##   godot --path game4 -s res://scripts/dev/lightbulb_army_shot.gd -- --shots=/tmp/x
var out := "/tmp"
var n := 0


func _initialize() -> void:
	_go.call_deferred()


func _shot(name: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, name])
	n += 1


func _key(action: StringName, down: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = down
	Input.parse_input_event(ev)


func _tap(action: StringName) -> void:
	_key(action, true)
	await process_frame
	await process_frame
	_key(action, false)


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true
	var b: CanvasLayer = load("res://scripts/brawler/brawler.gd").new()
	root.add_child(b)
	b.play(root, "test_goons")
	await create_timer(3.0).timeout
	for foe in ["zap_bot", "floodlight", "fuse"]:
		for f in b.foes.duplicate():
			b.foes.erase(f)
			f.queue_free()
		b.wave_on = true
		b._start_wave({"foes": [[foe, 1]]})
		var f = b.foes[0]
		f.gpos = Vector2(b.hero.gpos.x + 420.0, b.hero.gpos.y)
		b.hero.face(1)
		var hits := 0
		var last_hp: int = b.hero.hp
		var moves := {}
		var shots := 0
		for i in 160:   # 8 s
			await create_timer(0.05).timeout
			if not is_instance_valid(f):
				break
			b.hero.hp = maxi(b.hero.hp, 60)
			last_hp = maxi(last_hp, 60)
			if b.hero.hp < last_hp:
				hits += 1
			last_hp = b.hero.hp
			if f.state in [&"move", &"laser", &"charge"] and not f.move.is_empty():
				var nm := String(f.move.get("name", "?"))
				if not moves.has(nm):
					moves[nm] = 0
				moves[nm] += 1
				if shots < 4 and i % 4 == 0:
					await _shot("%s_%s" % [foe, nm.replace(" ", "_")])
					shots += 1
			b.hero.state = &"idle" if b.hero.state in [&"down", &"getup"] and b.hero.t > 1.2 else b.hero.state
		print(foe, ": hits on Martin ", hits, " moves seen ", moves, " foe alive ", is_instance_valid(f) and f.alive())
		# Martin punches it out
		var rounds := 0
		while is_instance_valid(f) and f.alive() and rounds < 60:
			rounds += 1
			b.hero.hp = 100
			b.hero.gpos = Vector2(f.gpos.x - 90.0, f.gpos.y)
			b.hero.face(1)
			await _tap(&"brawl_punch")
			await create_timer(0.15).timeout
			if rounds % 10 == 0:
				print("  ", foe, " hp ", f.hp, " state ", f.state, " hero ", b.hero.state, " landed ", b.hits_landed)
		print(foe, ": punched out in ", rounds, " rounds")
		await create_timer(1.5).timeout
		await _shot("%s_after" % foe)
	quit()
