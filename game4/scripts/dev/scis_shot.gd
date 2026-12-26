extends SceneTree
## Dev only: Sanjeev's room, the first time in (white_enter), the bed silver, and the Sanjeev Central
## Intelligence System up to question one (answers YES first, then the right one). Saves a frame per
## line plus the quiz, then Sanjeev's MOVES page in the menu (active and passive spells).
##   godot --path game4 -s res://scripts/dev/scis_shot.gd -- --shots=DIR
var out := "/tmp"
var lvl: Node
var n := 0


func _initialize() -> void:
	_go.call_deferred()


func _key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	await create_timer(0.05).timeout
	var r := InputEventKey.new()
	r.keycode = k
	Input.parse_input_event(r)


func _tap() -> void:
	var e := InputEventAction.new()
	e.action = &"interact"
	e.pressed = true
	Input.parse_input_event(e)
	await create_timer(0.05).timeout
	var r := InputEventAction.new()
	r.action = &"interact"
	Input.parse_input_event(r)


func _snap(tag := "") -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/f_%04d%s.png" % [out, n, tag])
	n += 1


func _talk_through(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await create_timer(0.6).timeout
		t += 0.6
		if lvl._talk_box._box.visible:
			await _snap()
			_tap()
			t = 0.0 if secs > 0 else t


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true
	game.load_save_file("res://data/test_saves/gssm_rotunda_torch.cfg")
	var rpg := root.get_node("RPG")
	game.player_character = "joseph"
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	lvl = current_scene
	rpg.learn_passive("Passive Light")
	lvl._enter_area("dorm2_hall", 1200.0)
	await create_timer(0.5).timeout
	lvl.go_to("white_room", "door", true)
	await create_timer(2.0).timeout
	await _talk_through(3.0)
	print("enter done ", rpg.has_flag("white_room/enter_scene"))
	# the silver by the beds
	lvl.player.position.x = 880.0
	await create_timer(1.5).timeout
	await _snap("_silver")
	await _talk_through(2.0)
	lvl.player.position.x = 610.0
	await create_timer(0.6).timeout
	await _snap("_prompt")
	var comp: Dictionary = {}
	for t in lvl.area["things"]:
		if t["id"] == "assistant":
			comp = t
	lvl._use(comp)
	# all scripted: snap every 0.3 s, tap through each line after a moment, until the spirits are in
	var talking := 0.0
	for i in 900:
		await create_timer(0.3).timeout
		await _snap()
		if lvl._talk_box._box.visible:
			talking += 0.3
			if talking >= 1.2:
				talking = 0.0
				_tap()
		else:
			talking = 0.0
		for c in lvl.get_children():
			if c.get_script() != null and String(c.get_script().resource_path).ends_with("spirit_pick.gd") and not c.has_meta("seen"):
				c.set_meta("seen", true)
				await create_timer(2.0).timeout
				await _snap("_pick0")
				_key(KEY_A)
				await create_timer(0.5).timeout
				await _snap("_pick1")
				_key(KEY_D)
				await create_timer(0.4).timeout
				_key(KEY_D)
				await create_timer(0.5).timeout
				await _snap("_pick2")
				_key(KEY_E)
				await create_timer(0.4).timeout
				await _snap("_pick3")
				_key(KEY_E)
				for k in 8:
					await create_timer(0.3).timeout
					await _snap("_pick4")
		if rpg.has_flag("white_room/beds_for_rent") and not lvl.busy:
			break
	for i in 6:
		await create_timer(0.3).timeout
		await _snap()
	print("spell ", rpg.spells_learned)
	# rent the beds from the computer: YES, then everyone to bed and a Long Rest
	rpg.silver = 25
	var rent: Dictionary = {}
	for t in lvl.area["things"]:
		if t["id"] == "rent_bed":
			rent = t
	lvl.player.position.x = 610.0
	await create_timer(0.5).timeout
	lvl._use(rent)
	var idle := 0
	for i in 400:
		await create_timer(0.3).timeout
		await _snap("_bed")
		if i % 4 == 3:
			_tap()
		idle = idle + 1 if not lvl.busy else 0
		if idle > 6:
			break
	print("silver after ", rpg.silver)
	# Sanjeev's spirit follows him: walk the leader right, then left
	for dirn in [1.0, -1.0]:
		for k in 10:
			lvl.player.position.x += dirn * 40.0
			lvl.player.face(int(dirn))
			await create_timer(0.1).timeout
		await _snap("_follow")
		await create_timer(1.2).timeout
		await _snap("_follow")
	print("done ", rpg.has_flag("white_room/scis_done"), " ladder ", rpg.has_flag("white_room/ladder_down"), " spirits ", lvl.npcs.keys())
	# Sanjeev's MOVES page: the active spells, then PASSIVE LIGHT at the bottom
	if true:
		quit()
		return
	lvl._open_menu()
	await create_timer(0.8).timeout
	var menu: Node = null
	for c in lvl.get_children():
		if c.has_method("_menu_moves"):
			menu = c
	menu._page = "sanjeev"
	menu._on_moves = true
	menu._focus = "moves"
	var mv: Array = menu._menu_moves("sanjeev")
	print("moves ", mv.map(func(m): return m["name"]))
	for i in [mv.size() - 1, mv.size() - 2]:
		menu._move_index = i
		menu._redraw()
		await create_timer(0.5).timeout
		await _snap("_menu")
	quit()
