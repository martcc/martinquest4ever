extends SceneTree
## Dev only: each of Sanjeev's spirits following him (spirit_companion.gd), idle then gliding as he walks.
##   godot --path game4 -s res://scripts/dev/spirit_float_shot.gd -- --shots=DIR
var out := "/tmp"
var lvl: Node


func _initialize() -> void:
	_go.call_deferred()


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_rotunda_torch.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	lvl = current_scene
	var rpg := root.get_node("RPG")
	for id in ["beamer", "boneyard", "magna_carta"]:
		for o in ["beamer", "boneyard", "magna_carta"]:
			rpg.clear_flag("sanjeev/spirit_" + o)
		rpg.set_flag("sanjeev/spirit_" + id)
		lvl.make_spirit()
		lvl._enter_area("dorm3_hall", 1200.0)
		await create_timer(2.0).timeout
		print("spirit ", id, " ", lvl.spirit != null)
		await _snap("sp_%s_idle_a" % id)
		await create_timer(0.4).timeout
		await _snap("sp_%s_idle_b" % id)
		lvl.player.scripted = true
		var tw := lvl.create_tween()
		tw.tween_property(lvl.player, "position:x", lvl.player.position.x + 700.0, 2.0)
		await create_timer(0.9).timeout
		await _snap("sp_%s_move_a" % id)
		await create_timer(0.3).timeout
		await _snap("sp_%s_move_b" % id)
		await tw.finished
		lvl.player.scripted = false
	quit()
