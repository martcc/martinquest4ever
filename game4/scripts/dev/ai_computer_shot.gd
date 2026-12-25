extends SceneTree
## Dev only: Ben & Sanjeev's AI master computer as an enemy: idle, CLAW SLAM, SYSTEM SHOCK, hurt, destroyed.
## With -- --battle=pickle_room --area=pickle_room: the pickle room fight, everyone wading.
##   godot --path game4 -s res://scripts/dev/ai_computer_shot.gd -- --shots=DIR
var out := "/tmp"
var _filming := false
var battle_id := "ai_computer"
var area_id := "white_room"


func _initialize() -> void:
	_go.call_deferred()


func _film(prefix: String) -> void:
	_filming = true
	var i := 0
	while _filming:
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [out, prefix, i])
		i += 1
		await create_timer(0.07).timeout


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		if a.begins_with("--battle="):
			battle_id = a.get_slice("=", 1)
		if a.begins_with("--area="):
			area_id = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	lvl._enter_area(area_id, 400.0)
	await create_timer(1.0).timeout
	lvl.start_battle_spec({"id": battle_id, "battle": battle_id})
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
	root.get_viewport().get_texture().get_image().save_png("%s/aic_idle.png" % out)
	var e: Dictionary = bt.enemies[0]
	var all: Array = e["attacks"]
	for mv in ["CLAW SLAM", "SYSTEM SHOCK", "STAB", "ANGRY PUNCH", "PICKLE TOSS", "ARM CANNON", "SCYTHE LEGS", "ROBOT PUNCH", "WRENCH SMASH", "UPPERCUT", "ROBO HOOK", "EYE LASER"]:
		if not all.any(func(a: Dictionary) -> bool: return a["name"] == mv):
			continue
		for p: Dictionary in bt.party:
			p["hp"] = p["max"]
		e["attacks"] = all.filter(func(a: Dictionary) -> bool: return a["name"] == mv)
		e["cool"] = {}
		_film("aic_" + mv.replace(" ", "_").to_lower())
		await bt._enemy_turn(e)
		await create_timer(0.4).timeout
		_filming = false
		await create_timer(0.3).timeout
	_film("aic_hurt")
	await bt._hurt(e, 3, bt.party[0])
	await create_timer(0.6).timeout
	_filming = false
	e["hp"] = 1
	_film("aic_down")
	await bt._hurt(e, 99, bt.party[0])
	await create_timer(1.5).timeout
	_filming = false
	print("ai hp ", e["hp"])
	quit()
