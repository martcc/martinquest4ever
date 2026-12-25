extends SceneTree
## Dev only: Dr. Monkey's boss moves, filmed in her real fight: CHEST BEAT (chest beat then punch),
## MONKEY DANCE (-30% DEF), GORILLA RUSH, her rage at half HP, the banana feast, and DIVERSITY DAY.
##   godot --path game4 -s res://scripts/dev/monkey_moves_shot.gd -- --shots=DIR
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
	# let the real round get to a party member's menu first, so it isn't running her turn alongside
	for i in 200:
		if String(bt._current.get("side", "")) == "party":
			break
		await create_timer(0.2).timeout
	var e: Dictionary = bt.enemies[0]
	var all: Array = e["attacks"]
	for mv in ["CHEST BEAT", "MONKEY DANCE", "GORILLA RUSH"]:
		for p: Dictionary in bt.party:
			p["hp"] = p["max"]
			p["stun"] = false
		e["attacks"] = all.filter(func(a: Dictionary) -> bool: return a["name"] == mv)
		e["cool"] = {}
		_film(mv.replace(" ", "_").to_lower())
		await bt._enemy_turn(e)
		await create_timer(0.6).timeout
		_filming = false
		await create_timer(0.3).timeout
	# rage
	e["hp"] = 24
	e["attacks"] = all.filter(func(a: Dictionary) -> bool: return a["name"] == "BANANA THROW")
	_film("rage")
	_tap(16)
	await bt._enemy_turn(e)
	_filming = false
	print("RAGE cut ", e.get("rage_cut"), " cool ", e.get("cool"))
	await create_timer(0.3).timeout
	# knocked to 0 before the feast: back on 1, then she feasts
	await bt._hurt(e, 99, bt.party[0])
	print("after 0 hit, before feast: hp ", e["hp"], " finale ", bt._finale_pending, " feast ", not bt._feast_pending.is_empty())
	_film("feast")
	bt._feast_pending = {}
	_tap(14)
	await bt._feast(e)
	_filming = false
	print("after feast hp ", e["hp"])
	await create_timer(0.3).timeout
	# knocked to 0 again, by the party for real this time: the round loop runs DIVERSITY DAY,
	# then the victory screen and the loot (tapping picks ATTACK on her and gets the talk through)
	for p: Dictionary in bt.party:
		p["hp"] = p["max"]
	e["hp"] = 1
	e["feasted"] = true
	e["finale_done"] = false
	_film("finale")
	_keep_tapping(1.6)
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(bt) and bt.is_inside_tree() and Time.get_ticks_msec() - t0 < 240000:
		await create_timer(0.5).timeout
	print("end: battle over ", not (is_instance_valid(bt) and bt.is_inside_tree()), " her hp ", e["hp"], " finale_done ", e.get("finale_done"))
	await create_timer(4.0).timeout   # the jungle after
	_tapping = false
	_filming = false
	print("Staff Key ", root.get_node("RPG").items.get("Staff Key", 0))
	await create_timer(0.5).timeout
	quit()
