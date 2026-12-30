extends SceneTree
## Dev only: GRAVITY WELL in Dr. Godwin's shop can only be bought once. First buy: Sanjeev learns it
## (not castable until a Long Rest prepares it). Shop again: the row reads OWNED and E refuses it
## without taking silver. Then the Long Rest spell list prepares it.
##   godot --path game4 -s res://scripts/dev/gravity_well_buy_shot.gd -- --shots=DIR
func _initialize() -> void:
	_go.call_deferred()


func _shot(out: String, name: String) -> void:
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _names(list: Array) -> Array:
	return list.map(func(m: Dictionary) -> String: return m["name"])


func _open_shop(lvl: Node) -> Node:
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
	return shop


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
	rpg.add_item("Silver", 60)
	print("start moves: ", _names(rpg.moves_of("sanjeev")))
	var shop := _open_shop(lvl)
	await _shot(out, "gw_shop")
	var s0: int = rpg.silver
	shop._buy()   # opens the YES/NO pop-up; YES pays (the shop closes itself after a spell: Ghost COC talks next in the real game)
	if not shop._confirm.is_empty():
		shop._buy_now(shop._confirm[1], shop._confirm[2])
	print("1st buy: silver ", s0, " -> ", rpg.silver, "  learned ", rpg.spells_learned)
	print("moves right after buying (no rest yet): ", _names(rpg.moves_of("sanjeev")))
	await create_timer(0.8).timeout
	if is_instance_valid(shop):
		shop.queue_free()
	shop = _open_shop(lvl)
	await _shot(out, "gw_shop_owned")
	var s1: int = rpg.silver
	shop._buy()
	print("2nd buy: silver ", s1, " -> ", rpg.silver, "  note: ", shop._note, "  learned ", rpg.spells_learned)
	await _shot(out, "gw_shop_owned_refused")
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
