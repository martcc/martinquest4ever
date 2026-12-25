extends SceneTree
## Dev only: Sanjeev's GRAVITY WELL (as if bought and prepared) in Dr. Monkey's real fight. Cast 1: her ATTACK (3) ties his
## INTELLECT (3), so she's PINNED 1 turn; her turn is skipped, then it wears off. Cast 2 with her
## ATTACK set to 0: PINNED 2 turns.
##   godot --path game4 -s res://scripts/dev/gravity_well_shot.gd -- --shots=DIR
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
		await create_timer(0.08).timeout


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	var rpg := root.get_node("RPG")
	# bought from Dr. Godwin and prepared at a Long Rest
	rpg.spells_learned = ["Gravity Well"]
	rpg.spells_prepared = ["FIREBOLT", "CRACKLE", "GRAVITY WELL"]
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
	var sj: Variant = bt._member("sanjeev")
	if sj == null:
		push_error("no sanjeev in this party")
		quit()
		return
	var gw: Dictionary = {}
	for m: Dictionary in root.get_node("RPG").moves_of("sanjeev"):
		if m.get("id", "") == "gravity_well":
			gw = m
	print("sanjeev moves: ", root.get_node("RPG").moves_of("sanjeev").map(func(m: Dictionary) -> String: return m["name"]))
	var e: Dictionary = bt.enemies[0]
	e["hp"] = e["max"]
	print("cast 1: sanjeev int ", sj["int"], " vs her atk ", e["atk"], " -> pin turns ", bt._pin_turns(sj, e))
	var hp0: int = e["hp"]
	_film("cast1")
	await bt._do_party_action(sj, gw, e)
	await create_timer(0.4).timeout
	_filming = false
	print("damage ", hp0 - int(e["hp"]), "  pinned ", bt._has_effect(e, "pin"))
	_film("skip1")
	await bt._enemy_turn(e)
	await bt._tick_effects(e)
	await create_timer(0.3).timeout
	_filming = false
	print("after her turn: pinned ", bt._has_effect(e, "pin"))
	e["atk"] = 0
	print("cast 2: her atk 0 -> pin turns ", bt._pin_turns(sj, e))
	_film("cast2")
	await bt._do_party_action(sj, gw, e)
	await create_timer(0.6).timeout
	_filming = false
	for k in 2:
		await bt._enemy_turn(e)
		await bt._tick_effects(e)
		print("after skipped turn ", k + 1, ": pinned ", bt._has_effect(e, "pin"))
	quit()
