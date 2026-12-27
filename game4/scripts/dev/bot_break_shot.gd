extends SceneTree
## Dev only: the robot people breaking apart (scripts/battle/bot_break.gd). Starts the lab fight and
## knocks each bot down in turn, a frame every 0.08 s.
##   godot --path game4 -s res://scripts/dev/bot_break_shot.gd -- --shots=DIR
var out := "/tmp"
var n := 0
var snapping := true


func _initialize() -> void:
	_go.call_deferred()


func _snapper() -> void:
	while snapping:
		await create_timer(0.08).timeout
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/k_%04d.png" % [out, n])
		n += 1


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true
	game.load_save_file("res://data/test_saves/gssm_rotunda_torch.cfg")
	var rpg := root.get_node("RPG")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	for f in ["lounge3/enter_scene", "lounge3/paper", "lounge3/lab"]:
		rpg.set_flag(f)
	lvl._enter_area("lounge3", 1300.0)
	await create_timer(1.0).timeout
	lvl.start_battle_spec({"id": "bots_test", "battle": "lab_bots", "no_intro": true}, {"no_intro": true})
	await create_timer(1.5).timeout
	var b: Node = null
	for c in lvl.get_children():
		if c.get_script() != null and String(c.get_script().resource_path).ends_with("battle.gd"):
			b = c
	_snapper()
	for e in b.enemies.duplicate():
		await b._hurt(e, 999, {"side": "party", "id": "ben"})
		await create_timer(0.5).timeout
	# the second wave: the drones, the bench, Mecha Kirti (kirti_bench.gd), till he's in the fight
	# (the battle's waiting on Ben's menu here, so the scene is run straight off, as _run would)
	await load("res://scripts/battle/kirti_bench.gd").new().play(b)
	print("kirti in ", b.enemies.any(func(e): return e["id"] == "mecha_kirti"))
	await create_timer(1.5).timeout
	# and beaten: the drone carries him off before the victory (kirti_bench.gd outro)
	for e in b.enemies:
		if e["id"] == "mecha_kirti":
			await b._hurt(e, 999, {"side": "party", "id": "ben"})
	await create_timer(0.8).timeout
	await load("res://scripts/battle/kirti_bench.gd").new().outro(b)
	print("outro done")
	await create_timer(0.5).timeout
	snapping = false
	await create_timer(0.3).timeout
	quit()
