extends SceneTree
## Dev only: Martin leading the party and the TAB menu's swaps (the martin_leads test save).
##   godot --path game4 -s res://scripts/dev/party_swap_shot.gd -- --shots=/tmp/x
func _initialize() -> void:
	_go.call_deferred()


func _shot(out: String, n: String) -> void:
	await create_timer(0.3).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game: Node = root.get_node("Game")
	game.autopilot = true   # saves go to save_autopilot.cfg, never the real save
	var rpg: Node = root.get_node("RPG")
	game.load_save_file("res://data/test_saves/martin_leads.cfg")
	print("party ", rpg.active_party(), " bench ", rpg.bench(), " leads ", rpg.martin_leads())
	game.change_scene(game.chapter_scene(), 0.0, 0.0)
	await create_timer(3.0).timeout
	var level: Node = root.get_tree().current_scene
	print("player ", level.player.id, " followers ", level.followers.map(func(f): return f.id))
	await _shot(out, "0_walking")
	# dialogue: Ben is benched, so his line is skipped; the "if" block needs Ben
	print("speak ben ", rpg.can_speak("ben"), " joseph ", rpg.can_speak("joseph"), " coach ", rpg.can_speak("coach"))
	print("fits if ben ", rpg.party_fits({"if": ["ben"]}), " unless ben ", rpg.party_fits({"unless": ["ben"]}))
	var menu = load("res://scripts/ui/game_menu.gd").new()
	root.add_child(menu)
	await _shot(out, "1_party")
	menu._move(1)            # Joseph
	await _shot(out, "2_on_joseph")
	menu._swap_open()
	await _shot(out, "3_swap_joseph")
	menu._move(1)            # BENCH THEM
	await _shot(out, "4_bench_option")
	menu._ok()
	print("after bench: ", rpg.active_party(), " bench ", rpg.bench())
	await _shot(out, "5_joseph_benched")
	menu._index = 2          # the empty row
	menu._ok()               # ADD WHO?
	await _shot(out, "6_add_who")
	menu._ok()
	print("after add: ", rpg.active_party(), " bench ", rpg.bench())
	await _shot(out, "7_after_add")
	menu._index = 0
	menu._swap_open()        # Martin: nothing opens
	print("leader swap opened: ", menu._swapping, " swap martin ok: ", rpg.swap_member("martin", "joseph"))
	menu._back(true)
	await create_timer(0.3).timeout
	level.rebuild_party()
	await create_timer(1.0).timeout
	print("rebuilt: player ", level.player.id, " followers ", level.followers.map(func(f): return f.id))
	await _shot(out, "8_walking_after")
	quit()
