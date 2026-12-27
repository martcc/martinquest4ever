extends SceneTree
## Dev only: the whole long rest at Mrs. Bunn's through level._inn (walk to the beds, the cage, then the
## sleepers laid out), filmed every 0.1 s, with the lit torch on.
##   godot --path game4 -s res://scripts/dev/bunn_rest_shot.gd -- --shots=DIR
var out := "/tmp"
var _filming := false


func _initialize() -> void:
	_go.call_deferred()


func _film() -> void:
	_filming = true
	var i := 0
	while _filming:
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/rest_%03d.png" % [out, i])
		i += 1
		await create_timer(0.1).timeout


func _tapper() -> void:
	while _filming:
		await create_timer(1.2).timeout
		var e := InputEventAction.new()
		e.action = &"interact"
		e.pressed = true
		Input.parse_input_event(e)
		await create_timer(0.05).timeout
		var r := InputEventAction.new()
		r.action = &"interact"
		Input.parse_input_event(r)


func _go() -> void:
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
	root.get_node("RPG").clear_flag("bunn_room/caged")
	var t: Dictionary = {}
	for th: Dictionary in lvl.area["things"]:
		if th.has("inn_sleep"):
			t = th
	var rpg := root.get_node("RPG")
	rpg.set_flag("nurse/lit")
	lvl.refresh_torch()
	rpg.silver = 99
	_film()
	_tapper()
	_finish_prep()
	lvl._begin()
	await lvl._inn(t)
	lvl._end()
	await create_timer(1.5).timeout
	_filming = false
	var san = null
	for m in [lvl.player] + lvl.followers:
		if m.id == "sanjeev":
			san = m
	print("torch back: ", san != null and san._flame != null, " sanjeev y ", san.position.y, " leader y ", lvl.player.position.y, " ids ", [lvl.player.id] + lvl.followers.map(func(f): return f.id))
	await create_timer(0.5).timeout
	quit()


## The spell prep screen: tapping E toggles a spell forever, so press DONE on it directly.
func _finish_prep() -> void:
	while _filming:
		await create_timer(0.5).timeout
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get("_known") != null and n.has_method("pick_index"):
				await create_timer(1.0).timeout
				n.pick_index(n._known.size())
				return
