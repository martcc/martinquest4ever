extends SceneTree
## Dev only: the Diversity Day Slide Clicker's LECTURE on Dr. Monkey, filmed frame by frame.
##   godot --path game4 -s res://scripts/dev/lecture_shot.gd -- --shots=DIR
var out := "/tmp"
var _filming := false


func _initialize() -> void:
	_go.call_deferred()


func _film(prefix: String) -> void:
	_filming = true
	var i := 0
	while _filming:
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [out, prefix, i])
		i += 1
		await create_timer(0.2).timeout


## Taps E for a while (to get through lines said mid-fight).
var _tapping := false


## Presses interact every `every` seconds until _tapping is cleared (gets the talk boxes through).
func _keep_tapping(every: float) -> void:
	_tapping = true
	while _tapping:
		await create_timer(every).timeout
		if not _tapping:
			break
		var e := InputEventAction.new()
		e.action = &"interact"
		e.pressed = true
		Input.parse_input_event(e)
		await create_timer(0.05).timeout
		var r := InputEventAction.new()
		r.action = &"interact"
		Input.parse_input_event(r)


func _tap(times: int) -> void:
	for i in times:
		await create_timer(0.5).timeout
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
	lvl._enter_area("monkey_jungle", 1650.0)
	await create_timer(1.0).timeout
	lvl.start_battle_spec({"id": "dr_monkey", "battle": "dr_monkey"})
	await create_timer(4.0).timeout
	var bt: Node = null
	for n in root.find_children("*", "", true, false):
		if n.get("enemies") != null and n.get("party") != null and n.has_method("_enemy_turn"):
			bt = n
	if bt == null:
		push_error("no battle")
		quit()
		return
	for i in 200:
		if bt._current.get("side", "") == "party":
			break
		await create_timer(0.1).timeout
	var e: Dictionary = bt.enemies[0]
	var sp: Dictionary = root.get_node("RPG").stats["items"]["Diversity Day Slide Clicker"]["special"]
	print("her def cut before ", bt._effect_sum(e, "def_bonus"))
	_film("lecture")
	await bt._lecture(bt.party[1], sp, e)
	await create_timer(0.6).timeout
	_filming = false
	print("her def cut after ", bt._effect_sum(e, "def_bonus"), " effects ", bt._effects(e).map(func(x: Dictionary) -> String: return "%s %d" % [x["kind"], x["turns"]]))
	quit()
