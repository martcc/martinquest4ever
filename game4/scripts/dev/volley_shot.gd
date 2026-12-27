extends SceneTree
## Dev only: opens the gym at the volleyball bin and saves a burst of frames of Mabel and Kevius
## passing.   godot --path game4 -s res://scripts/dev/volley_shot.gd -- --shots=DIR [--save=gssm_free_roam]
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	var save := "gssm_free_roam"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		if a.begins_with("--save="):
			save = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/%s.cfg" % save)
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	lvl._enter_area("gym", 380.0)
	await create_timer(1.5).timeout
	for i in 60:
		await create_timer(0.064).timeout
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/v_%02d.png" % [out, i])
	quit()
