extends SceneTree
## Dev only: the goblins' attack cue (sac_story._alert): a red "!" slams down over a goblin in the
## dirt tunnel, then over the leader. Frames of each.
##   godot --path game4 -s res://scripts/dev/goblin_alert_shot.gd -- --shots=DIR
func _initialize() -> void:
	_go.call_deferred()


func _shot(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_tunnel.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	lvl._enter_area("dirt_tunnel", 600.0)
	await create_timer(1.2).timeout
	var story = load("res://scripts/gssm/sac_story.gd").new()
	story.level = lvl
	lvl.add_child(story)
	var g: AnimatedSprite2D = lvl.make_actor("goblin")
	g.flip_h = true
	g.position = Vector2(lvl.player.position.x + 380.0, lvl.GROUND_Y)
	lvl._party.add_child(g)
	await create_timer(0.5).timeout
	story._alert(g, story.GOBLIN_ABOVE)
	for i in 8:
		await _shot(out, "goblin_alert_%02d" % i)
		await create_timer(0.05).timeout
	await create_timer(1.0).timeout
	story._alert(lvl.player)
	await create_timer(0.3).timeout
	await _shot(out, "leader_alert")
	quit()
