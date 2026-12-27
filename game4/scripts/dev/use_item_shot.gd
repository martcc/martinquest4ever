extends SceneTree
## Dev only: the TAB menu's ITEMS tab using healing items outside a fight (USE ON WHO?).
##   godot --path game4 -s res://scripts/dev/use_item_shot.gd -- --shots=/tmp/x
func _initialize() -> void:
	_go.call_deferred()


func _shot(out: String, n: String) -> void:
	await create_timer(0.25).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true   # saves go to save_autopilot.cfg, never the real save
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	rpg.add_item("Banana", 2)
	rpg.add_item("Hennessy", 1)
	rpg.add_item("Nausea Tablets", 1)
	rpg.set_hp("joseph", 3)
	rpg.set_hp("ben", rpg.pool_of("ben", "hp") - 2)
	rpg.set_mana("sanjeev", 1)
	var menu = load("res://scripts/ui/game_menu.gd").new()
	root.add_child(menu)
	await create_timer(0.3).timeout
	menu.show_item("Banana")
	await _shot(out, "1_banana")
	menu._ok()
	await _shot(out, "2_who")
	var hp0: int = rpg.hp_now("joseph")
	menu._ok()
	await create_timer(0.1).timeout
	await _shot(out, "3_used")
	print("joseph hp ", hp0, " -> ", rpg.hp_now("joseph"), "  bananas ", rpg.items.get("Banana", 0))
	menu._move(1)   # sanjeev: full HP
	menu._ok()
	await create_timer(0.1).timeout
	await _shot(out, "4_full")
	print("bananas after full ", rpg.items.get("Banana", 0))
	menu._move(1)   # ben: 2 missing
	menu._ok()
	print("ben hp ", rpg.hp_now("ben"), "/", rpg.pool_of("ben", "hp"), " bananas ", rpg.items.get("Banana", 0), " using ", menu._using)
	await _shot(out, "5_last")
	menu.show_item("Hennessy")
	menu._ok()
	print("hennessy starts on ", menu._party_ids()[menu._pick_index])
	menu._ok()
	print("sanjeev mana ", rpg.mana_now("sanjeev"), " items ", rpg.items)
	menu.show_item("Nausea Tablets")
	menu._ok()
	print("nausea opens picker: ", menu._using)
	await _shot(out, "6_nausea")
	quit()
