extends SceneTree
## Dev only: Dr. Monkey in her (placeholder) boss fight, every animation, then her show in the jungle.
##   godot --path game4 -s res://scripts/dev/monkey_shot.gd -- --shots=DIR
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true   # saves go to save_autopilot.cfg, never the real save
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"joseph\"\nvar player: Node\n"
	lv.reload()
	var level: Node = lv.new()
	level.player = lv.new()
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"]["dr_monkey"]\n\t_build()\n\t_setup()\n'
	sub.reload()
	var bt = sub.new()
	bt.level = level
	root.add_child(bt)
	await create_timer(0.5).timeout
	var spr: AnimatedSprite2D = bt.enemies[0]["node"]
	await _shot(out, "monkey_battle_idle")
	for anim in ["chest_bang", "dance", "pound", "throw", "hurt", "down", "walk"]:
		spr.play(StringName(anim))
		var n := spr.sprite_frames.get_frame_count(StringName(anim))
		spr.pause()
		spr.frame = n / 2
		await _shot(out, "monkey_battle_%s" % anim)
	bt.queue_free()
	var game := root.get_node("Game")
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	current_scene._enter_area("monkey_jungle", 1790.0)
	for i in 3:
		await create_timer(1.1).timeout
		await _shot(out, "monkey_jungle_%d" % i)
	quit()


func _shot(out: String, name: String) -> void:
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
