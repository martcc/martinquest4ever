extends SceneTree
## Dev only: walks every description-bearing screen through ALL of its content so the text audit
## (scripts/dev/text_fit_audit.gd, turned on with --text-audit=FILE) can list what doesn't fit:
##  - the TAB menu: every item, every member's bio at each story step, every move, every stat
##  - every battle: each member's menus (root, ACTIONS, PHYSICAL, MAGIC, monkey moves, ITEMS),
##    every move aimed at every enemy, every enemy attack, a victory screen
##  - the journal pages
##   godot --path game4 -s res://scripts/dev/text_fit_sweep.gd -- --text-audit=FILE [--only=menu,battle,journal]

var only := ""


func _initialize() -> void:
	_go.call_deferred()


func _frames(n := 3) -> void:
	for i in n:
		await process_frame


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true   # never touch the real save
	_fill_bag()
	if only == "" or "menu" in only:
		await _menu()
	if only == "" or "journal" in only:
		await _journal()
	if only == "" or "shop" in only:
		await _shops()
	if only == "" or "prompt" in only:
		await _prompts()
	if only == "" or "spirit" in only:
		await _spirits()
	if only == "" or "battle" in only:
		await _battles()
	await _frames(5)
	root.get_node("Game").get_node_or_null("TextFitAudit")
	for c in root.get_node("Game").get_children():
		if c.has_method("dump"):
			c.dump()
	quit()


func _fill_bag() -> void:
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	rpg.give_xp(40)
	if OS.has_environment("AUDIT_CONTROL"):   # a planted overflow, to prove the audit sees one
		rpg.stats["items"]["Extremely Long Named Control Item Of Overflowing"] = {"icon": "banana", "battle": "support",
			"desc": "word ".repeat(120)}
		rpg.member("joseph")["bio"].append({"flag": "", "text": "Supercalifragilisticexpialidocious-and-then-some-more-letters-without-any-spaces-at-all bio."})
	for it: String in rpg.stats["items"]:
		var info: Dictionary = rpg.stats["items"][it]
		if info.has("spell"):
			rpg.learn_spell(it)
		elif info.has("passive"):
			rpg.learn_passive(it)
		rpg.add_item(it, 12)
	rpg.add_item("Pistol Ammo", 3)
	rpg.spells_prepared = rpg.known_spells("sanjeev").map(func(m: Dictionary) -> String: return String(m["name"]))
	print("sweep: bag ", rpg.items.size(), " items, sanjeev moves ", rpg.moves_of("sanjeev").map(func(m: Dictionary) -> String: return m["name"]))


func _menu() -> void:
	var rpg: Node = root.get_node("RPG")
	var menu = load("res://scripts/ui/game_menu.gd").new()
	root.add_child(menu)
	await _frames(5)
	# items tab: every item
	menu._page = ""
	menu._tab = 1
	for i in menu._item_list().size():
		menu._index = i
		menu._redraw()
		await _frames(2)
		var it: String = menu._item_list()[i]
		if rpg.stats["items"][it].get("equip", false):
			menu.show_item(it)
			menu.show_picker(true)
			for k in 4:
				menu._pick_index = k
				menu._redraw()
				await _frames(2)
			menu.show_picker(false)
	# party list
	menu._tab = 0
	for i in 3:
		menu._index = i
		menu._redraw()
		await _frames(2)
	# every member page: every bio step, every move, every stat (and with points pending)
	for id: String in rpg.stats["party"]:
		menu._page = id
		menu._focus = ""
		var saved: Dictionary = rpg.flags.duplicate()
		for b: Dictionary in rpg.member(id).get("bio", []):
			if String(b["flag"]) != "":
				rpg.flags[b["flag"]] = true
			menu._redraw()
			await _frames(2)
		rpg.flags = saved
		menu._focus = "moves"
		menu._on_moves = true
		for i in rpg.moves_of(id).size():
			menu._move_index = i
			menu._redraw()
			await _frames(2)
		menu._on_moves = false
		menu._focus = "stats"
		for i in rpg.STATS.size():
			menu._stat_index = i
			menu._pending = {}
			menu._redraw()
			await _frames(2)
			menu._pending = {rpg.STATS[i]: 2}
			menu._redraw()
			await _frames(2)
		menu._pending = {}
		menu._focus = ""
	menu.queue_free()
	await _frames(2)


func _journal() -> void:
	var sac = load("res://scripts/gssm/sac_story.gd")
	for set in [[sac.PAGES_A, null, null], [sac.PAGES_B, null, null], [sac.GREYSON_NOTE, sac.NOTE_PAGE, sac.PEN_INK]]:
		var j: CanvasLayer = load("res://scripts/ui/journal.gd").new()
		if set[1] != null:
			j._tex = set[1]
			j._ink = set[2]
		root.add_child(j)
		j._open(set[0])
		await _frames(3)
		while j._at < j._pages.size() - 1:
			j._at += 1
			j._show()
			await _frames(3)
		j.queue_free()
		await _frames(2)


func _battles() -> void:
	var rpg: Node = root.get_node("RPG")
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"joseph\"\nvar player: Node\nfunc say_lines(_l) -> void:\n\tawait get_tree().process_frame\n"
	lv.reload()
	for bid: String in rpg.stats["battles"]:
		var level: Node = lv.new()
		level.player = lv.new()
		root.add_child(level)
		var sub := GDScript.new()
		sub.source_code = 'extends "res://scripts/battle/battle.gd"\nvar bid := ""\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"][bid]\n\t_build()\n\t_setup()\n'
		sub.reload()
		var bt = sub.new()
		bt.bid = bid
		bt.level = level
		root.add_child(bt)
		await _frames(20)
		print("sweep: battle ", bid, " enemies ", bt.enemies.map(func(e: Dictionary) -> String: return e["name"]))
		await _battle_menus(bt)
		# every enemy attack, aimed at each party member
		for e: Dictionary in bt.enemies:
			for atk: Dictionary in e["attacks"]:
				bt._choosing = ""
				bt._current = e
				bt._say("%s uses %s!" % [e["name"], atk["name"]])
				bt._enemy_aim = {"atk": atk, "t": bt.party[0], "dmg": 12}
				await _frames(3)
		bt._enemy_aim = {}
		if bid == "gym":
			var found := []
			for it: String in rpg.stats["items"]:
				found.append([it, 12, "(recovered)"])
			found.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]).length() > String(b[0]).length())
			bt._victory_screen(found.slice(0, 6))
			await create_timer(1.5).timeout
		bt.queue_free()
		level.queue_free()
		await _frames(5)


func _battle_menus(bt) -> void:
	var rpg: Node = root.get_node("RPG")
	for c: Dictionary in bt.party:
		c["mana"] = 99
		c["stamina"] = 99
		bt._current = c
		bt._menu_trail.clear()
		# the root menu: look at each option, leave by GUARD
		bt._turn_menu_pick(c)
		await _frames(2)
		for i in bt._options.size():
			bt._index = i
			bt._draw_menu()
			await _frames(2)
		bt._picked.emit(2)
		await _frames(2)
		# SPECIAL: wear each item that gives one; its description on the root menu, then aimed at each enemy
		for it: String in rpg.stats["items"]:
			if not rpg.stats["items"][it].has("special"):
				continue
			rpg.equip(it, c["id"])
			bt._specials_used.erase(c["id"])
			bt._menu_trail.clear()
			bt._turn_menu_pick(c)
			await _frames(2)
			bt._index = 3
			bt._draw_menu()
			await _frames(3)
			var opt: Dictionary = bt._options[3]
			bt._picked.emit(2)
			await _frames(2)
			if String(opt.get("special", {}).get("kind", "")) == "lecture":
				bt._menu_trail.clear()
				bt._menu_trail.append({"title": c["name"], "opts": [{"name": "ACTIONS"}, {"name": "ITEMS"}, {"name": "GUARD"}, opt], "index": 3})
				bt._do_special(c, opt)
				await _frames(2)
				for k in bt._targets.size():
					bt._index = k
					bt._place_arrow()
					await _frames(3)
				bt._picked.emit(-1)
				await _frames(2)
			bt._specials_used.erase(c["id"])
		for it: String in rpg.stats["items"]:
			if rpg.worn_by(it) == c["id"]:
				rpg.equip(it, "")
		for monkey in [0]:   # (Monkey Mode is off for now: _monkey() has no moves)
			bt.monkey_turns = monkey
			for kind in ["physical", "magic"]:
				bt._menu_trail.clear()
				bt._menu_trail.append({"title": "ACTIONS", "opts": [], "index": 0})
				bt._moves_menu(c, kind)
				await _frames(2)
				var n: int = bt._options.size()
				for i in n:
					bt._index = i
					bt._draw_menu()
					await _frames(2)
				for i in n:
					var o: Dictionary = bt._options[i]
					if o.has("blocked") or o.get("arrows", false) or o.get("pray", false):
						continue
					bt._picked.emit(i)
					await _frames(2)
					if bt._choosing == "target":
						for k in bt._targets.size():
							bt._index = k
							bt._place_arrow()
							await _frames(2)
						bt._picked.emit(-1)
						await _frames(2)
					elif bt._choosing != "menu":
						break   # it went off and did something (an all-enemies move): stop here
				if bt._choosing == "menu":
					bt._picked.emit(-1)
					await _frames(2)
		bt.monkey_turns = 0
		# ITEMS
		bt._menu_trail.clear()
		bt._items_menu(c)
		await _frames(2)
		for i in bt._options.size():
			bt._index = i
			bt._draw_menu()
			await _frames(2)
		bt._picked.emit(-1)
		await _frames(2)
		bt._choosing = ""


## Sanjeev's guardian spirit pick: each card, and the pop-up asking to be sure for each spirit.
func _spirits() -> void:
	var sp = load("res://scripts/ui/spirit_pick.gd").new()
	root.add_child(sp)
	for c in sp._cards:
		c.modulate.a = 1.0
	sp._live = true
	for i in sp.SPIRITS.size():
		sp._sel = i
		sp._confirming = false
		sp._box.visible = false
		await _frames(3)
		sp._confirming = true
		sp._box.visible = true
		sp._box_t0 = 0
		sp._box.queue_redraw()
		await _frames(3)
	sp.queue_free()
	await _frames(2)


func _flag(what: String, s: String, why: String) -> void:
	NightUI.audit_issues["%s|%s|%s" % [what, s, why]] = true


func _shops() -> void:
	var rpg: Node = root.get_node("RPG")
	var lvl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/gssm_level.json"))
	var T: Dictionary = NightUI.PAL
	for aid: String in lvl["areas"]:
		for t: Dictionary in lvl["areas"][aid].get("things", []):
			if t.get("shop", null) == null:
				continue
			var shop = load("res://scripts/ui/shop_menu.gd").new()
			shop.title = String(t.get("shop_title", "SHOP"))
			shop.goods = t["shop"]
			shop.keeper = String(t.get("label", ""))
			shop.keeper_lines = t.get("keeper_lines", {})
			shop.buys = t.get("buys", [])
			root.add_child(shop)
			await _frames(3)
			# what he says: it has 3 lines above the item (the box moves on 96 px down)
			for kind: String in shop.keeper_lines:
				for line in shop.keeper_lines[kind]:
					var n := NightUI.lines(T, String(line), 400 - 44).size()
					if n > 3:
						_flag("shop_menu.gd keeper", String(line), "%d lines in room for 3" % n)
			for wear in ["", "ben"]:
				for it: String in rpg.stats["items"]:
					if rpg.stats["items"][it].get("equip", false):
						rpg.equip(it, wear)
				for mode in ["buy", "sell"]:
					shop._mode = mode
					for i in shop._list().size():
						shop._index = i
						shop._desc_t0 = Time.get_ticks_msec()
						await _frames(2)
						# the line under the list: the sell question, then what happened
						var it: String = shop._list()[i][0]
						var price := maxi(1, int(shop._list()[i][1]))
						shop._confirm = [mode, it, price]
						shop._confirm_t0 = 0
						await _frames(2)
						shop._confirm = []
						for note in ["BOUGHT 1 %s." % it.to_upper(), "SOLD 1 %s FOR %d SILVER." % [it.to_upper(), price], "SANJEEV LEARNED %s!" % it.to_upper()]:
							shop._note = note
							shop._note_t = Time.get_ticks_msec()
							await _frames(2)
						shop._note = ""
			for it: String in rpg.stats["items"]:
				rpg.equip(it, "")
			shop.queue_free()
			await _frames(2)
	# Sanjeev's spell prep: every spell he knows
	var prep = load("res://scripts/ui/spell_prep.gd").new()
	root.add_child(prep)
	await create_timer(0.6).timeout
	for i in prep._rows():
		prep._index = i
		prep._desc_t0 = Time.get_ticks_msec()
		await _frames(2)
	prep.queue_free()
	await _frames(2)


## The bottom bar's "[E]  GO TO ..." for everything in every room, in the label the level uses.
func _prompts() -> void:
	var lvl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/gssm_level.json"))
	var level_script = load("res://scripts/gssm/level.gd")
	var probe = level_script.new()
	var l: Label = probe._small_label("", 14)
	l.size = Vector2(600, 36)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	layer.add_child(l)
	for aid: String in lvl["areas"]:
		for t: Dictionary in lvl["areas"][aid].get("things", []):
			if not t.has("kind"):
				continue
			var s: String = "[E]  " + probe._verb(t) + String(t.get("label", ""))
			l.text = s
			l.size = Vector2(600, 36)
			await process_frame
			if l.get_minimum_size().x > 600:
				_flag("level.gd hint bar", s, "%d px in a 600 px bar" % int(l.get_minimum_size().x))
	layer.queue_free()
	probe.free()
