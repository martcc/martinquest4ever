extends SceneTree
## Dev only: the transition into a fight (scripts/ui/battle_intro.gd). Starts the lab fight from the lab
## and snaps every 0.05 s through the intro.
##   godot --path game4 -s res://scripts/dev/battle_intro_shot.gd -- --shots=DIR
var out := "/tmp"


func _initialize() -> void:
	_go.call_deferred()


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
	await create_timer(1.5).timeout
	lvl.start_battle_spec({"id": "bots_test", "battle": "lab_bots"})
	for i in 30:
		await create_timer(0.05).timeout
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/b_%02d.png" % [out, i])
	quit()
