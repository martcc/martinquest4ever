extends SceneTree
## Dev only: Martin in the party at both rests (Mrs. Bunn's and the computer's beds), to see where
## he lies on the floor. Films each rest every 0.25 s.
##   godot --path game4 -s res://scripts/dev/martin_sleep_shot.gd -- --shots=DIR [--only=bunn|scis]
var out := "/tmp"
var _filming := false


func _initialize() -> void:
	_go.call_deferred()


func _film(tag: String) -> void:
	_filming = true
	var i := 0
	while _filming:
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [out, tag, i])
		i += 1
		await create_timer(0.5).timeout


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


## Martin joins at the back of the line (not in Game.PARTY yet).
func _add_martin(lvl: Node) -> void:
	var f := Follower.new()
	f.id = "martin"
	f.name = "Martin"
	f.leader = lvl.followers[-1] if lvl.followers.size() > 0 else lvl.player
	f.gap = 95.0
	lvl.followers.append(f)
	lvl._party.add_child(f)
	f.position = f.leader.position - Vector2(95, 0)


func _rest(lvl: Node, area: String, x: float, tag: String) -> void:
	lvl._enter_area(area, x)
	await create_timer(1.5).timeout
	_add_martin(lvl)
	await create_timer(0.8).timeout
	var t: Dictionary = {}
	for th: Dictionary in lvl.area["things"]:
		if th.has("inn_sleep"):
			t = th
	root.get_node("RPG").silver = 99
	_film(tag)
	_tapper()
	_finish_prep()
	lvl._begin()
	await lvl._inn(t)
	lvl._end()
	await create_timer(1.0).timeout
	_filming = false
	await create_timer(0.5).timeout


func _go() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		if a.begins_with("--only="):
			only = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var rpg := root.get_node("RPG")
	if only != "scis":
		rpg.set_flag("bunn_room/caged")
		await _rest(current_scene, "bunn_room", 372.0, "bunn")
	if only != "bunn":
		rpg.set_flag("white_room/beds_for_rent")
		rpg.learn_passive("Passive Light")   # the white room is dark without it
		await _rest(current_scene, "white_room", 600.0, "scis")
	quit()


## The spell prep screen: press DONE on it directly.
func _finish_prep() -> void:
	while _filming:
		await create_timer(0.5).timeout
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.get("_known") != null and n.has_method("pick_index"):
				await create_timer(1.0).timeout
				n.pick_index(n._known.size())
				return
