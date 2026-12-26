extends SceneTree
## Dev only: Dera's door in the 2nd floor hall rattling after the slam (sac_story.gd _rattle_door),
## with the hall lit so the door shows. Saves a frame every 0.05 s.
##   godot --path game4 -s res://scripts/dev/dera_door_rattle_shot.gd -- --shots=DIR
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
	game.player_character = "sanjeev"
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl: Node = current_scene
	rpg.set_flag("dorm2_hall/enter_scene")
	lvl._enter_area("dorm2_hall", 1100.0)
	await create_timer(1.0).timeout
	lvl.area["pitch_black"] = false
	lvl.refresh_decals()
	await create_timer(0.3).timeout
	var story = lvl._story if lvl._story != null else load("res://scripts/gssm/sac_story.gd").new()
	if story.get_parent() == null:
		lvl.add_child(story)
	story.level = lvl
	story._rattle_door(story.DERA_DOOR_LEAF)
	for n in 10:
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/f_%02d.png" % [out, n])
		await create_timer(0.05).timeout
	await create_timer(0.5).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/f_end.png" % out)
	quit()
