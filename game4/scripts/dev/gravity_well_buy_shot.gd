extends SceneTree
## Dev only: buying GRAVITY WELL from Dr. Godwin. It isn't castable after buying (Sanjeev only knows
## it); the Long Rest spell list offers it, and once prepared it's in his fight moves.
##   godot --path game4 -s res://scripts/dev/gravity_well_buy_shot.gd -- --shots=DIR
func _initialize() -> void:
	_go.call_deferred()


func _shot(out: String, name: String) -> void:
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _names(list: Array) -> Array:
	return list.map(func(m: Dictionary) -> String: return m["name"])


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	lvl._enter_area("godwin_class", 420.0)
	await create_timer(1.5).timeout
	var rpg: Node = root.get_node("RPG")
	rpg.add_item("Silver", 30)
	print("start moves: ", _names(rpg.moves_of("sanjeev")))
	var t: Dictionary = {}
	for th: Dictionary in lvl.area["things"]:
		if th.get("shop", null) != null:
			t = th
	var shop = load("res://scripts/ui/shop_menu.gd").new()
	shop.title = String(t["shop_title"])
	shop.goods = t["shop"]
	shop.keeper = String(t["label"])
	shop.keeper_lines = t["keeper_lines"]
	shop.buys = t["buys"]
	root.add_child(shop)
	for i in shop.goods.size():
		if shop.goods[i][0] == "Gravity Well":
			shop._index = i
	await _shot(out, "gw_shop")
	shop._buy()
	await _shot(out, "gw_shop_bought")
	print("learned: ", rpg.spells_learned, "  new_spell flag: ", rpg.has_flag("sanjeev/new_spell"))
	print("moves right after buying (no rest yet): ", _names(rpg.moves_of("sanjeev")))
	shop.queue_free()
	await create_timer(0.3).timeout
	var prep: CanvasLayer = load("res://scripts/ui/spell_prep.gd").new()
	root.add_child(prep)
	await create_timer(1.2).timeout
	prep._index = 2   # GRAVITY WELL in the Long Rest list
	prep._pick()
	await _shot(out, "gw_long_rest_prep")
	prep._index = prep._known.size()   # DONE
	prep._pick()
	await create_timer(1.0).timeout
	print("moves after the Long Rest prep: ", _names(rpg.moves_of("sanjeev")))
	quit()
