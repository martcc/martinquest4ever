extends SceneTree
## Dev only: Dr. Godwin's purchase limits. The shop with fresh stock (N LEFT), then after buying the one
## Banana and the one Hennessy (SOLD OUT), and trying to buy a sold-out one.
##   godot --path game4 -s res://scripts/dev/shop_limit_shot.gd -- --shots=DIR
func _initialize() -> void:
	_go.call_deferred()


func _shot(out: String, name: String) -> void:
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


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
	rpg.shop_bought = {}
	rpg.add_item("Silver", 60)
	var t: Dictionary = {}
	for th: Dictionary in lvl.area["things"]:
		if th.get("shop", null) != null:
			t = th
	var shop = load("res://scripts/ui/shop_menu.gd").new()
	shop.title = String(t["shop_title"])
	shop.goods = t["shop"]
	shop.shop_id = String(t["id"])
	shop.keeper = String(t["label"])
	shop.keeper_lines = t["keeper_lines"]
	shop.buys = t["buys"]
	root.add_child(shop)
	shop._armed = true
	await _shot(out, "limit_1_fresh")
	for i in [0, 3]:      # Banana, Hennessy
		shop._index = i
		shop._buy()
		shop._buy_now(shop._confirm[1], int(shop._confirm[2]))
		shop._confirm = []
	print("bought ", rpg.shop_bought, " banana left ", shop._left(0), " hennessy left ", shop._left(3))
	shop._index = 3
	await _shot(out, "limit_2_sold_out")
	var silver_before: int = rpg.silver
	shop._buy()
	print("confirm after sold-out buy: ", shop._confirm, " silver same: ", rpg.silver == silver_before)
	await _shot(out, "limit_3_try_sold_out")
	quit()
