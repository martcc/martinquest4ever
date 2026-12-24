extends SceneTree
## Dev only: opens the Vishnu hallway (gym fight won) and saves screenshots with the party standing
## at several spots along it.   godot --path game4 -s res://scripts/dev/hall_shot.gd -- --shots=DIR [--xs=1300,1450] [--area=caf]
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	var save := "gssm_west_hall"
	var area := ""
	var xs := [160.0, 700.0, 1250.0, 1600.0, 2120.0, 2400.0, 2620.0, 2700.0]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		if a.begins_with("--save="):   # another test point, e.g. --save=gssm_free_roam
			save = a.get_slice("=", 1)
		if a.begins_with("--area="):   # shoot another area instead, e.g. --area=caf
			area = a.get_slice("=", 1)
		if a.begins_with("--xs="):   # e.g. --xs=1300,1450
			xs = Array(a.get_slice("=", 1).split(",")).map(func(s): return float(s))
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/%s.cfg" % save)
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	if area != "":
		lvl._enter_area(area, xs[0])
		await create_timer(1.5).timeout
	var i := 0
	for x in xs:
		lvl.player.position.x = x
		for f in lvl.followers:
			f.snap()
		await create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		i += 1
		root.get_viewport().get_texture().get_image().save_png("%s/hall_%02d.png" % [out, i])
	quit()
