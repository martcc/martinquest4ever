extends SceneTree
## Dev only: Dr. Godwin's shop. A shot of the room with the party at the counter, then the shop
## screen (the buy pop-up with YES and with NO picked, after a buy, after a buy you can't afford, a worn item in SELL, the sell prompt,
## and after a sale).
##   godot --path game4 -s res://scripts/dev/shop_shot.gd -- --shots=DIR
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
	await _shot(out, "shop_room")
	var rpg: Node = root.get_node("RPG")
	rpg.add_item("Silver", 12)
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
	await _shot(out, "shop_menu")
	shop._armed = true
	shop._index = 0
	shop._buy()
	await _shot(out, "shop_buy_confirm")
	shop._yes = false
	await _shot(out, "shop_buy_confirm_no")
	shop._confirm = []
	shop._index = 1
	shop._buy()
	shop._buy_now(shop._confirm[1], int(shop._confirm[2]))
	shop._confirm = []
	await _shot(out, "shop_bought")
	shop._index = 5
	shop._buy()
	await _shot(out, "shop_too_poor")
	# SELL: the crown, worn by Ben, and a Large Health Potion; selling asks first
	rpg.add_item("Crown of the Mother Goblin", 1)
	rpg.add_item("Large Health Potion", 1)
	rpg.equip("Crown of the Mother Goblin", "ben")
	shop._mode = "sell"
	var lst: Array = shop._list()
	shop._index = lst.map(func(x: Array) -> String: return x[0]).find("Crown of the Mother Goblin")
	await _shot(out, "shop_sell_worn")
	shop._sell()
	await _shot(out, "shop_sell_confirm")
	shop._sell_now(shop._confirm[1], int(shop._confirm[2]))
	shop._confirm = []
	print("crown left ", rpg.items.get("Crown of the Mother Goblin", 0), " ben wears '", rpg.worn("ben"), "'")
	await _shot(out, "shop_sold")
	quit()
