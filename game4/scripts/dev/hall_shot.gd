extends SceneTree
## Dev only: opens the Vishnu hallway (gym fight won) and saves screenshots with the party standing
## at several spots along it.   godot --path game4 -s res://scripts/dev/hall_shot.gd -- --shots=DIR
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	var i := 0
	for x in [300.0, 780.0, 1100.0, 1330.0, 1640.0, 1930.0, 2300.0, 2650.0]:
		lvl.player.position.x = x
		for f in lvl.followers:
			f.snap()
		await create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		i += 1
		root.get_viewport().get_texture().get_image().save_png("%s/hall_%02d.png" % [out, i])
	quit()
