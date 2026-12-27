extends SceneTree
## Dev only: films Martin in a fight (the test battle "martin_test", the whole party plus him):
## SABER SLASH, FIREBALL, taking a hit, GUARD, then the victory cheer. Art from tools/build_martin.py.
##   godot --path game4 -s res://scripts/dev/martin_shot.gd -- --shots=DIR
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
	lvl.start_battle_spec({"id": "martin_test", "battle": "martin_test"}, {"no_intro": true})
	await create_timer(3.0).timeout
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
	var ma: Variant = bt._member("martin")
	var moves: Array = root.get_node("RPG").moves_of("martin")
	print("martin moves: ", moves.map(func(m: Dictionary) -> String: return "%s/%s" % [m.get("id", ""), m.get("anim", "")]))
	var e: Dictionary = bt.enemies[0]
	_film("still")
	await create_timer(0.5).timeout
	_filming = false
	for m: Dictionary in moves:
		if String(m["id"]) in ["saber", "fireball"]:
			e["hp"] = e["max"]
			_film(String(m["id"]))
			await bt._do_party_action(ma, m, e)
			await create_timer(0.5).timeout
			_filming = false
			await create_timer(0.2).timeout
	_film("hurt")
	await bt._hurt(ma, 1, e)
	await create_timer(0.8).timeout
	_filming = false
	_film("guard")
	await bt._do_party_action(ma, {"kind": "guard", "name": "GUARD"}, ma)
	await create_timer(0.6).timeout
	_filming = false
	_film("victory")
	bt._victory()
	await create_timer(3.0).timeout
	_filming = false
	await create_timer(0.2).timeout
	quit()
