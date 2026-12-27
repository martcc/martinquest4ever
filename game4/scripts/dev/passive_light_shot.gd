extends SceneTree
## Dev only: PASSIVE LIGHT from Dr. Godwin's shop (25 silver). Sanjeev has the lit torch; buying it
## closes the shop, he says his two lines, the torch leaves the bag and his animations go back to
## normal, and in a pitch-black hall the torch's ring of light still goes with him.
##   godot --path game4 -s res://scripts/dev/passive_light_shot.gd -- --shots=DIR
func _initialize() -> void:
	_go.call_deferred()


func _shot(out: String, name: String, wait := 0.6) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _press() -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = &"confirm"
		e.pressed = down
		Input.parse_input_event(e)


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	var rpg: Node = root.get_node("RPG")
	rpg.set_flag("nurse/torch")
	rpg.set_flag("nurse/lit")
	rpg.add_item("Torch", 1)
	rpg.add_item("Silver", 40)
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	lvl._enter_area("main_hall", 900.0)
	await _shot(out, "pl_1_dark_with_torch", 1.5)
	lvl._enter_area("godwin_class", 420.0)
	await create_timer(1.5).timeout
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
	lvl.add_child(shop)
	for i in shop.goods.size():
		if shop.goods[i][0] == "Passive Light":
			shop._index = i
	await _shot(out, "pl_2_shop", 1.2)
	var s0: int = rpg.silver
	shop._buy()
	print("buy: silver ", s0, " -> ", rpg.silver, "  learned ", rpg.spells_learned, "  passive ", shop.learned_passive)
	print("prepared spells (no slot taken): ", rpg.prepared_spells("sanjeev").map(func(m): return m["name"]))
	await create_timer(0.5).timeout
	lvl._run_story("passive_light", t)
	await _shot(out, "pl_3_glow", 0.4)
	await _shot(out, "pl_4_line1", 1.2)
	_press()
	await _shot(out, "pl_5_line2", 1.6)
	for k in 4:
		_press()
		await create_timer(0.8).timeout
	await _shot(out, "pl_6_after", 0.5)
	print("torch in bag: ", rpg.items.get("Torch", 0), "  aura: ", rpg.has_light_aura())
	lvl._enter_area("main_hall", 900.0)
	await _shot(out, "pl_7_dark_aura", 1.5)
	lvl.player.sprite.play(&"walk")
	await _shot(out, "pl_8_dark_aura_walk", 0.5)
	var sh2 = load("res://scripts/ui/shop_menu.gd").new()
	sh2.title = String(t["shop_title"])
	sh2.goods = t["shop"]
	sh2.keeper = String(t["label"])
	sh2.keeper_lines = t["keeper_lines"]
	sh2.buys = t["buys"]
	lvl.add_child(sh2)
	for i in sh2.goods.size():
		if sh2.goods[i][0] == "Passive Light":
			sh2._index = i
	var s1: int = rpg.silver
	sh2._buy()
	print("2nd buy: ", s1, " -> ", rpg.silver, " note ", sh2._note)
	await _shot(out, "pl_9_owned", 1.0)
	quit()
