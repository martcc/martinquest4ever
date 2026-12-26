extends SceneTree
## Dev only: films Joseph's GLIZZY BASH and RIZZ in Dr. Monkey's fight (the Diffus poses,
## tools/build_joseph_poses.py).
##   godot --path game4 -s res://scripts/dev/joseph_moves_shot.gd -- --shots=DIR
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
		await create_timer(0.06).timeout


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
		if String(bt._current.get("side", "")) == "party":
			break
		await create_timer(0.2).timeout
	var jo: Variant = bt._member("joseph")
	var moves: Array = root.get_node("RPG").moves_of("joseph")
	print("joseph moves: ", moves.map(func(m: Dictionary) -> String: return "%s/%s" % [m.get("id", ""), m.get("anim", "")]))
	var e: Dictionary = bt.enemies[0]
	for want in ["bash", "rizz"]:
		for m: Dictionary in moves:
			if String(m.get("anim", "")) == want:
				e["hp"] = e["max"]
				_film(want)
				await bt._do_party_action(jo, m, e)
				await create_timer(0.4).timeout
				_filming = false
				await create_timer(0.2).timeout
	quit()
