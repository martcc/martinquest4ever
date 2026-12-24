extends SceneTree
## Dev only: Mrs. Bunn's inn. A shot of the room with the party at her desk, the night
## with everyone asleep (four shots through the breathing), then her first line (her portrait).
##   godot --path game4 -s res://scripts/dev/bunn_shot.gd -- --shots=DIR
func _initialize() -> void:
	_go.call_deferred()


func _shot(out: String, name: String) -> void:
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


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
	lvl._enter_area("bunn_room", 372.0)
	await create_timer(1.5).timeout
	await _shot(out, "bunn_room")
	# the night: everyone tucked in (beds, the cage), shot through the breathing loop
	var made: Array = []
	var order: Array = [lvl.player.id]
	for f in lvl.followers:
		order.append(f.id)
	for t: Dictionary in lvl.area["things"]:
		if t.has("inn_sleep"):
			made = lvl._tuck_in(t["inn_sleep"], order)
	for i in 4:
		await create_timer(0.7).timeout
		await _shot(out, "bunn_sleep_%d" % i)
	for n: Node in made:
		n.queue_free()
	for m in [lvl.player] + lvl.followers:
		m.visible = true
	lvl.say_lines([["bunn", "Oh, look at you! Come in, come in. You poor things look exhausted."]])
	await create_timer(2.5).timeout
	await _shot(out, "bunn_talk")
	quit()
