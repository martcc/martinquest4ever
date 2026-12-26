extends SceneTree
## Dev only: screenshots of the battle screens whose text used to overflow (the SPECIAL hint, the
## long move and item descriptions), to check them by eye after the text-fit pass.
##   godot --path game4 -s res://scripts/dev/text_fit_shot.gd -- --shots=DIR

var out := "/tmp"
var bt


func _initialize() -> void:
	_go.call_deferred()


func _shot(name: String) -> void:
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	for it in [["Banana", 2], ["Arrow", 6], ["Power Cell", 1], ["Small Health Potion", 2]]:
		rpg.add_item(it[0], it[1])
	rpg.learn_spell("Gravity Well")
	rpg.spells_prepared = ["FIREBOLT", "CRACKLE", "GRAVITY WELL"]
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"joseph\"\nvar player: Node\nfunc say_lines(_l) -> void:\n\tawait get_tree().process_frame\n"
	lv.reload()
	var level: Node = lv.new()
	level.player = lv.new()
	root.add_child(level)
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"]["tunnel_goblins"]\n\t_build()\n\t_setup()\n'
	sub.reload()
	bt = sub.new()
	bt.level = level
	root.add_child(bt)
	await create_timer(0.6).timeout
	for c: Dictionary in bt.party:
		c["mana"] = 9
		c["stamina"] = 9
	var ben: Dictionary = bt._member("ben")
	var san: Dictionary = bt._member("sanjeev")
	# 1. the root menu with SPECIAL (nothing worn) hovered
	bt._current = ben
	bt._menu_trail.clear()
	bt._turn_menu_pick(ben)
	await process_frame
	bt._index = 3
	bt._draw_menu()
	await _shot("1_special_hint")
	bt._picked.emit(2)
	await process_frame
	# 2. Sanjeev's MAGIC: CRACKLE, then GRAVITY WELL
	bt._current = san
	bt._menu_trail.clear()
	bt._menu_trail.append({"title": "ACTIONS", "opts": [], "index": 0})
	bt._moves_menu(san, "magic")
	await process_frame
	for i in bt._options.size():
		bt._index = i
		bt._draw_menu()
		await _shot("2_magic_%s" % String(bt._options[i]["name"]).to_lower().replace(" ", "_"))
	# 3. GRAVITY WELL aimed
	bt._index = bt._options.size() - 1
	bt._picked.emit(bt._index)
	await process_frame
	await _shot("3_gravity_aim")
	bt._picked.emit(-1)
	await process_frame
	bt._picked.emit(-1)
	await process_frame
	# 5. Dr. Godwin's shop: the spell scrolls and the arrow
	var lvl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/gssm_level.json"))
	for t: Dictionary in lvl["areas"]["godwin_class"]["things"]:
		if t.get("shop", null) == null:
			continue
		rpg.add_item("Silver", 40)
		var shop = load("res://scripts/ui/shop_menu.gd").new()
		shop.title = String(t["shop_title"])
		shop.goods = t["shop"]
		shop.keeper = String(t["label"])
		shop.keeper_lines = t["keeper_lines"]
		shop.buys = t["buys"]
		shop.layer = 50
		root.add_child(shop)
		for i in shop.goods.size():
			if String(shop.goods[i][0]) in ["Gravity Well", "Passive Light", "Arrow"]:
				shop._index = i
				shop._desc_t0 = Time.get_ticks_msec()
				await _shot("5_shop_%s" % String(shop.goods[i][0]).to_lower().replace(" ", "_"))
		shop.queue_free()
	# 4. ITEMS with ARROW hovered
	bt._current = ben
	bt._menu_trail.clear()
	bt._items_menu(ben)
	await process_frame
	for i in bt._options.size():
		bt._index = i
		bt._draw_menu()
		await _shot("4_items_%d" % i)
	quit()
