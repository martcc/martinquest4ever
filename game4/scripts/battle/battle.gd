extends CanvasLayer
## Turn-based party battle, D&D rules on a d20 (numbers in data/rpg_stats.json):
## - Initiative: everyone rolls d20 + DEX (enemies: + their init bonus); highest goes first.
## - Attacks: d20 + to-hit vs the target's AC. Natural 20 is a crit (double the damage dice),
##   natural 1 always misses. Damage dice are rolled on screen.
## - Spells with a save: the target rolls d20 + its save vs the caster's DC; it takes the effect on a fail.
## - Darkness: attack rolls have disadvantage, except Ben (From the Closet: advantage). Sanjeev's
##   Light ends it.
## - Joseph's Rizz Bolt needs concentration: he can keep zapping the same target for 1d12 each turn,
##   but taking damage makes him roll a CON save (DC 10 or half the damage) to keep it.
## - Sanjeev's monkey meter fills when he gets hit and when Ben provokes him; full = Monkey Mode.
## - 0 HP = knocked out. A banana gets someone back up. Everyone down = try the fight again.
##
## Controls: W/S (or arrows) to pick, A/D to pick a target, U/E/Enter to confirm, I/Esc to go back.

signal finished
signal _picked(index: int)

## 2.5D stage, like Paper Mario: party on the left, enemies on the right, each side staggered in
## depth (further back = higher up and smaller). [x, feet y, scale]
const PARTY_SPOTS := [[100.0, 372.0, 0.70], [255.0, 410.0, 0.78], [410.0, 452.0, 0.86]]
const ENEMY_SPOTS := [[650.0, 452.0, 2.7], [790.0, 410.0, 2.45], [915.0, 372.0, 2.2]]
## Where the back wall meets the floor, and the vanishing point of the floor boards.
const HORIZON_Y := 330.0
const VANISH := Vector2(512, 40)

var battle_id := "gym"
## The GSSM level that started the battle (for its dice popup and dialogue).
var level: Node

var data: Dictionary
var party: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var order: Array[Dictionary] = []
var dark := false
var monkey_meter := 0
var monkey_turns := 0
var round_no := 0

var _bg: TextureRect
var _dark_rect: ColorRect
var _stage: Node2D
var _log: Label
var _order_label: Label
var _party_panel: Label
var _menu_panel: Panel
var _menu_title: Label
var _menu_desc: Label
var _menu_labels: Array[Label] = []
var _arrow: Label
var _choosing := ""            # "", "menu" or "target"
var _options: Array = []
var _index := 0
var _targets: Array[Dictionary] = []
var _hit_sfx: AudioStreamPlayer
var _music_was := 0.0


func _ready() -> void:
	layer = 6
	data = RPG.stats["battles"][battle_id]
	_build()
	_setup()
	_run()


# ------------------------------------------------------------------ building

func _build() -> void:
	var tex: Texture2D = load(data.get("bg", "res://assets/gssm/bg_gym.png"))
	var at := AtlasTexture.new()
	at.atlas = tex
	var bx := clampf(float(data.get("bg_x", 0)) / 4.0, 0.0, tex.get_width() - 256.0)
	at.region = Rect2(bx, 0, 256, 150)
	_bg = TextureRect.new()
	_bg.texture = at
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Only the back wall shows; the floor is drawn in perspective on top of it.
	_bg.position = Vector2(0, HORIZON_Y - 448.0)
	_bg.size = Vector2(1024, 600)
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_bg)
	var floor_node := Node2D.new()
	floor_node.draw.connect(_draw_floor.bind(floor_node))
	add_child(floor_node)
	_dark_rect = ColorRect.new()
	_dark_rect.color = Color(0.0, 0.0, 0.04, 0.6)
	_dark_rect.size = Vector2(1024, 600)
	_dark_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark_rect)
	_stage = Node2D.new()
	add_child(_stage)

	_log = _label(Vector2(40, 64), Vector2(944, 30), 15)
	_order_label = _label(Vector2(40, 18), Vector2(944, 24), 12)
	_order_label.add_theme_color_override("font_color", Color(0.85, 0.82, 0.72))

	var bottom := Panel.new()
	bottom.position = Vector2(0, 478)
	bottom.size = Vector2(1024, 122)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.05, 0.11, 0.92)
	st.border_color = Color(0.85, 0.82, 0.72)
	st.border_width_top = 3
	bottom.add_theme_stylebox_override("panel", st)
	add_child(bottom)
	_party_panel = _label(Vector2(24, 488), Vector2(470, 104), 13)
	_party_panel.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_party_panel.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_party_panel.add_theme_constant_override("line_spacing", 6)

	_menu_panel = Panel.new()
	_menu_panel.position = Vector2(520, 484)
	_menu_panel.size = Vector2(490, 110)
	var ms := StyleBoxFlat.new()
	ms.bg_color = Color(0, 0, 0, 0)
	_menu_panel.add_theme_stylebox_override("panel", ms)
	add_child(_menu_panel)
	_menu_title = _label(Vector2(0, 0), Vector2(230, 20), 12, _menu_panel)
	_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_menu_desc = _label(Vector2(240, 0), Vector2(250, 108), 11, _menu_panel)
	_menu_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_menu_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_menu_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_desc.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65))
	for i in 7:
		var l := _label(Vector2(0, 20 + i * 13), Vector2(236, 14), 11, _menu_panel)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_menu_labels.append(l)
	_menu_panel.visible = false

	_arrow = _label(Vector2.ZERO, Vector2(40, 30), 26)
	_arrow.text = "v"
	_arrow.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	_arrow.visible = false

	_hit_sfx = AudioStreamPlayer.new()
	_hit_sfx.stream = load("res://assets/audio/selecting.mp3")
	_hit_sfx.volume_db = -10.0
	add_child(_hit_sfx)


func _label(pos: Vector2, size: Vector2, font_size: int, parent: Node = null) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent == _stage:
		l.z_index = 500
	(parent if parent else self).add_child(l)
	return l


func _setup() -> void:
	for c in _stage.get_children():
		c.queue_free()
	party.clear()
	enemies.clear()
	dark = bool(data.get("dark", false))
	_dark_rect.modulate.a = 1.0 if dark else 0.0
	monkey_meter = 0
	monkey_turns = 0
	round_no = 0
	# The player's character stands in front (rightmost).
	var ids: Array = Game.PARTY.duplicate()
	ids.erase(level.player.id)
	ids.append(level.player.id)
	for i in ids.size():
		var id: String = ids[i]
		var s: Dictionary = RPG.member(id)
		var spot: Array = PARTY_SPOTS[i]
		_shadow(spot)
		var m := PartyMember.new()
		m.id = id
		m.position = Vector2(spot[0], spot[1])
		m.scale = Vector2.ONE * spot[2]
		m.z_index = int(spot[1]) - 300
		_stage.add_child(m)
		m.face(1)
		var c := {"id": id, "name": s["name"], "side": "party", "hp": int(s["hp"]), "max": int(s["hp"]),
			"ac": int(s["ac"]), "temp": 0, "init_mod": int(s["mods"]["dex"]), "saves": s["mods"],
			"tokens": int(s.get("tokens", 0)), "node": m, "down": false, "skip": false, "pushed": false,
			"conc": null, "x": spot[0], "y": spot[1], "s": spot[2], "top": spot[1] - 240.0 * spot[2]}
		c["bar"] = _hp_bar(Vector2(spot[0], c["top"]))
		party.append(c)
	var list: Array = data["enemies"]
	for i in list.size():
		var e: Dictionary = RPG.stats["enemies"][list[i]]
		var spot: Array = ENEMY_SPOTS[i]
		_shadow(spot, 1.0 / 3.0)
		var t := Sprite2D.new()
		t.texture = load("res://assets/gssm/tokens/%s.png" % e["token"])
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.scale = Vector2.ONE * spot[2]
		t.centered = true
		t.offset = Vector2(0, -t.texture.get_height() / 2.0)
		t.position = Vector2(spot[0], spot[1])
		t.z_index = int(spot[1]) - 300
		_stage.add_child(t)
		var c := {"id": list[i], "name": e["name"], "side": "enemy", "hp": int(e["hp"]), "max": int(e["hp"]),
			"ac": int(e["ac"]), "temp": 0, "init_mod": int(e["init"]), "saves": e["saves"], "attacks": e["attacks"],
			"node": t, "down": false, "skip": false, "pushed": false, "sliver": 0,
			"x": spot[0], "y": spot[1], "s": spot[2], "top": spot[1] - t.texture.get_height() * spot[2] - 8.0}
		c["bar"] = _hp_bar(Vector2(spot[0], c["top"]))
		enemies.append(c)
	_refresh()


## Floor boards in perspective, running back to the wall.
func _draw_floor(n: Node2D) -> void:
	var bottom := 600.0
	n.draw_rect(Rect2(0, HORIZON_Y, 1024, bottom - HORIZON_Y), Color(0.42, 0.29, 0.18))
	# Bands get thinner towards the back.
	var y := bottom
	var h := 56.0
	var k := 0
	while y > HORIZON_Y and k < 40:
		var y0 := maxf(HORIZON_Y, y - h)
		n.draw_rect(Rect2(0, y0, 1024, y - y0), Color(0.47, 0.33, 0.2) if k % 2 == 0 else Color(0.4, 0.27, 0.17))
		y = y0
		h = maxf(4.0, h * 0.8)
		k += 1
	for i in range(-12, 13):
		var bx := 512.0 + i * 110.0
		var t := (HORIZON_Y - VANISH.y) / (bottom - VANISH.y)
		var top_x := VANISH.x + (bx - VANISH.x) * t
		n.draw_line(Vector2(top_x, HORIZON_Y), Vector2(bx, bottom), Color(0.3, 0.2, 0.12), 2.0)
	# Court line and the wall's skirting.
	n.draw_rect(Rect2(0, HORIZON_Y - 4, 1024, 6), Color(0.24, 0.22, 0.2))
	n.draw_line(Vector2(0, 432), Vector2(1024, 432), Color(0.85, 0.82, 0.75, 0.7), 3.0)


func _shadow(spot: Array, mul := 1.0) -> void:
	var sh := Polygon2D.new()
	var pts := PackedVector2Array()
	var w: float = 60.0 * float(spot[2]) * mul
	for i in 16:
		var a := i * TAU / 16.0
		pts.append(Vector2(cos(a) * w, sin(a) * w * 0.22))
	sh.polygon = pts
	sh.color = Color(0, 0, 0, 0.45)
	sh.position = Vector2(spot[0], spot[1])
	_stage.add_child(sh)


func _hp_bar(center: Vector2) -> Dictionary:
	center.y -= 6.0
	var name_l := _label(center + Vector2(-90, -34), Vector2(180, 18), 11, _stage)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.8)
	back.position = center + Vector2(-42, -14)
	back.size = Vector2(84, 10)
	back.z_index = 500
	_stage.add_child(back)
	var fill := ColorRect.new()
	fill.position = back.position + Vector2(2, 2)
	fill.size = Vector2(80, 6)
	fill.z_index = 501
	_stage.add_child(fill)
	var num := _label(center + Vector2(-60, -4), Vector2(120, 16), 10, _stage)
	return {"name": name_l, "fill": fill, "num": num}


func _refresh() -> void:
	for c in party + enemies:
		var b: Dictionary = c["bar"]
		b["name"].text = c["name"]
		var f := clampf(float(c["hp"]) / float(c["max"]), 0.0, 1.0)
		b["fill"].size.x = 80.0 * f
		b["fill"].color = Color(0.3, 0.85, 0.4) if f > 0.5 else (Color(0.95, 0.75, 0.2) if f > 0.25 else Color(0.9, 0.25, 0.2))
		b["num"].text = ("DOWN" if c["down"] else "%d / %d" % [c["hp"], c["max"]]) + ("  +%d" % c["temp"] if c["temp"] > 0 else "")
	var lines: Array[String] = []
	for c in party:
		var extra := ""
		if c["tokens"] > 0 or c["id"] == "joseph":
			extra += "   TOKENS %d" % c["tokens"]
		if c["conc"] != null and not c["conc"]["down"]:
			extra += "   ZAPPING " + c["conc"]["name"]
		if c["id"] == "sanjeev":
			extra += "   MONKEY %s" % ("MODE!" if monkey_turns > 0 else "%d/%d" % [monkey_meter, _monkey_full()])
		lines.append("%s  HP %d/%d%s  AC %d%s" % [c["name"], c["hp"], c["max"],
			(" +%d" % c["temp"]) if c["temp"] > 0 else "", c["ac"], extra])
	lines.append("BANANAS: %d      %s" % [int(RPG.items.get("Banana", 0)), "DARK" if dark else "LIT"])
	_party_panel.text = "\n".join(lines)


func _monkey_full() -> int:
	return int(RPG.member("sanjeev")["monkey"]["meter"])


# ------------------------------------------------------------------ flow

func _run() -> void:
	await level.say_lines(data.get("intro", []))
	await _roll_initiative()
	while true:
		round_no += 1
		for c in order:
			if c["down"]:
				continue
			_show_order(c)
			if c["side"] == "party":
				await _party_turn(c)
			else:
				await _enemy_turn(c)
			_refresh()
			if _all_down(enemies):
				await _victory()
				return
			if _all_down(party):
				await _defeat()
				return


func _roll_initiative() -> void:
	order.clear()
	var parts: Array[String] = []
	for c in party + enemies:
		var total: int
		if c["id"] == level.player.id:
			total = await level.dice.plain("INITIATIVE  -  %s  (DEX %s)" % [c["name"], Dice.mod_text(c["init_mod"])], c["init_mod"])
		else:
			total = Dice.d20()["kept"] + int(c["init_mod"])
		c["init"] = total
		order.append(c)
	order.sort_custom(func(a, b): return a["init"] > b["init"] or (a["init"] == b["init"] and a["side"] == "party"))
	for c in order:
		parts.append("%s %d" % [c["name"], c["init"]])
	_say("INITIATIVE:  " + ",  ".join(parts))
	Game.log_beat("battle: initiative " + ", ".join(parts))
	await _wait(1.6)


func _show_order(current: Dictionary) -> void:
	var parts: Array[String] = []
	for c in order:
		if c["down"]:
			continue
		parts.append(("> %s <" % c["name"]) if c == current else c["name"])
	_order_label.text = "ROUND %d:   %s" % [round_no, "   ".join(parts)]


func _all_down(list: Array[Dictionary]) -> bool:
	for c in list:
		if not c["down"]:
			return false
	return true


func _alive(list: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in list:
		if not c["down"]:
			out.append(c)
	return out


func _say(text: String) -> void:
	_log.text = text


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


# ------------------------------------------------------------------ party turns

func _party_turn(c: Dictionary) -> void:
	var node: PartyMember = c["node"]
	# Rizz Shield lasts until Joseph's next turn.
	if c["id"] == "joseph":
		for p in party:
			if p.get("shield_from", "") == "joseph":
				p["temp"] = 0
				p.erase("shield_from")
	if c["id"] == "sanjeev" and monkey_turns == 0 and monkey_meter >= _monkey_full():
		monkey_turns = int(RPG.member("sanjeev")["monkey"]["turns"])
		monkey_meter = 0
		_say("SANJEEV GOES MONKEY MODE!  STR, DEX and CON 20.")
		var tw := create_tween()
		tw.tween_property(node, "scale", Vector2.ONE * 1.05, 0.25)
		node.modulate = Color(1.0, 0.8, 0.5)
		_refresh()
		await _wait(1.4)
	node.modulate = Color(1.0, 0.8, 0.5) if (c["id"] == "sanjeev" and monkey_turns > 0) else Color.WHITE
	var bonus_used := false
	while true:
		var opts := _party_options(c, bonus_used)
		_say("%s'S TURN" % c["name"])
		var pick: int = await _choose_option(c["name"], opts)
		var act: Dictionary = opts[pick]
		if act["type"] == "pass":
			_say("%s waits." % c["name"])
			await _wait(0.7)
			break
		var target = null
		if act["type"] in ["attack", "save", "command", "backshot"] and not act.get("all", false) and act["type"] != "zap":
			var pool := _alive(enemies)
			if act["type"] == "backshot":
				pool = pool.filter(func(e): return e["hp"] < 4)
			target = await _choose_target(pool)
			if target == null:
				continue  # backed out
		elif act["type"] in ["shield", "item"]:
			var pool: Array[Dictionary] = party.duplicate() if act["type"] == "item" else _alive(party)
			target = await _choose_target(pool)
			if target == null:
				continue
		await _do_party_action(c, act, target)
		_refresh()
		if act.get("bonus", false):
			bonus_used = act.get("again", false) == false
			if _all_down(enemies):
				break
			continue
		break
	if c["id"] == "sanjeev" and monkey_turns > 0:
		monkey_turns -= 1
		if monkey_turns == 0:
			_say("Sanjeev calms down. Monkey Mode is over.")
			node.modulate = Color.WHITE
			create_tween().tween_property(node, "scale", Vector2.ONE * 0.85, 0.25)
			await _wait(1.0)


func _party_options(c: Dictionary, bonus_used: bool) -> Array:
	var s: Dictionary = RPG.member(c["id"])
	var opts: Array = []
	if c["id"] == "joseph" and c["conc"] != null and not c["conc"]["down"]:
		opts.append({"name": "KEEP ZAPPING " + c["conc"]["name"], "type": "zap", "dmg": "1d12",
			"desc": "Rizz Bolt is still on. 1d12 lightning, no roll to hit."})
	var actions: Array = s["actions"]
	if c["id"] == "sanjeev" and monkey_turns > 0:
		actions = s["monkey"]["actions"]
	for a: Dictionary in actions:
		if a.get("bonus", false) and bonus_used:
			continue
		if int(a.get("token", 0)) > c["tokens"]:
			continue
		if a["type"] == "light" and not dark:
			continue
		if a["type"] == "backshot":
			if not dark or _alive(enemies).filter(func(e): return e["hp"] < 4).is_empty():
				continue
		if a["type"] == "provoke":
			var sj = _member("sanjeev")
			if sj == null or sj["down"] or monkey_turns > 0:
				continue
		opts.append(a)
	var bananas := int(RPG.items.get("Banana", 0))
	if bananas > 0:
		var it: Dictionary = RPG.stats["items"]["Banana"]
		opts.append({"name": "EAT BANANA (%d)" % bananas, "type": "item", "item": "Banana", "dmg": it["dmg"], "desc": it["desc"]})
	opts.append({"name": "WAIT", "type": "pass", "desc": "Do nothing this turn."})
	return opts


func _member(id: String) -> Variant:
	for p in party:
		if p["id"] == id:
			return p
	return null


## Attack rolls get advantage/disadvantage from the dark (Ben sees in it) and from being pushed.
func _attack_mode(attacker: Dictionary) -> int:
	var adv := 0
	var dis := 0
	if dark:
		if attacker["id"] == "ben":
			adv += 1
		else:
			dis += 1
	if attacker.get("pushed", false):
		dis += 1
	if adv > 0 and dis > 0:
		return Dice.NORMAL
	return Dice.ADVANTAGE if adv > 0 else (Dice.DISADVANTAGE if dis > 0 else Dice.NORMAL)


func _do_party_action(c: Dictionary, act: Dictionary, target) -> void:
	var node: PartyMember = c["node"]
	Game.log_beat("battle: %s uses %s%s" % [c["name"], act["name"], (" on " + target["name"]) if target else ""])
	await _lunge(node, 1.0)
	match act["type"]:
		"attack":
			var targets: Array = _alive(enemies) if act.get("all", false) else [target]
			for t in targets:
				var mode := _attack_mode(c)
				var d := Dice.d20(mode)
				var tag: String = {Dice.ADVANTAGE: "  (ADVANTAGE)", Dice.DISADVANTAGE: "  (DISADVANTAGE)"}.get(mode, "")
				var hit: bool = await level.dice.check("%s: %s -> %s%s" % [c["name"], act["name"], t["name"], tag],
						d, int(act["hit"]), t["ac"], "AC")
				if hit:
					var r := Dice.roll(act["dmg"], d["kept"] == 20)
					await level.dice.damage(act["name"] + (" - CRIT!" if d["kept"] == 20 else ""), r)
					await _hurt(t, r["total"], c)
					if act.get("concentrate", false) and not t["down"]:
						c["conc"] = t
				else:
					_say("%s misses %s." % [c["name"], t["name"]])
					await _wait(0.5)
			if int(act.get("token", 0)) > 0:
				c["tokens"] -= int(act["token"])
		"zap":
			var t: Dictionary = c["conc"]
			var r := Dice.roll("1d12")
			await level.dice.damage("RIZZ BOLT KEEPS ZAPPING " + t["name"], r)
			await _hurt(t, r["total"], c)
		"save", "command":
			var save_key: String = act["save"]
			var save_mod := int(target["saves"].get(save_key, 0))
			var d := Dice.d20()
			# Mind Sliver: -1d4 on the next save.
			if target.get("sliver", 0) > 0:
				save_mod -= int(target["sliver"])
				target["sliver"] = 0
			var resisted: bool = await level.dice.check("%s: %s SAVE vs %s" % [target["name"], save_key.to_upper(), act["name"]],
					d, save_mod, int(act["dc"]), "DC")
			if int(act.get("token", 0)) > 0:
				c["tokens"] -= int(act["token"])
			if resisted:
				_say("%s resists %s." % [target["name"], act["name"]])
				await _wait(0.8)
			elif act["type"] == "command":
				target["skip"] = true
				_say("\"GROVEL!\"  %s drops to the floor and grovels. It loses its next turn." % target["name"])
				await _wait(1.2)
			else:
				if act.get("pushed", false):
					target["pushed"] = true
					_say("A gust shoves %s back. Disadvantage on its next attack." % target["name"])
					await _push(target)
				var r := Dice.roll(act["dmg"])
				if r["total"] > 0 and act["dmg"] != "0":
					await level.dice.damage(act["name"], r)
					await _hurt(target, r["total"], c)
					if act["id"] == "mind_sliver" and not target["down"]:
						target["sliver"] = Dice.die(4)
		"shield":
			var r := Dice.roll(act["dmg"])
			await level.dice.damage("RIZZ SHIELD -> " + target["name"], r, "TEMP HP")
			target["temp"] = maxi(target["temp"], r["total"])
			target["shield_from"] = "joseph"
			_say("%s is shielded by pure rizz." % target["name"])
			await _wait(0.6)
		"light":
			dark = false
			create_tween().tween_property(_dark_rect, "modulate:a", 0.0, 0.8)
			_say("Sanjeev casts LIGHT. The gym is lit up. No more darkness.")
			await _wait(1.2)
		"provoke":
			monkey_meter = mini(_monkey_full(), monkey_meter + 2)
			_say("Ben provokes Sanjeev. Monkey meter %d/%d." % [monkey_meter, _monkey_full()])
			var sj = _member("sanjeev")
			await _shake(sj["node"])
		"backshot":
			var d := Dice.d20()
			var ok: bool = await level.dice.check("SHADOW BACKSHOT -> " + target["name"], d, 0, 15, "NEED")
			if ok:
				await _hurt(target, target["hp"] + target["temp"], c)
				_say("Ben slips out of the dark. %s drops." % target["name"])
				await _wait(0.8)
			if d["kept"] == 20:
				act["again"] = true
				_say("NATURAL 20: Ben gets another bonus action!")
				await _wait(1.0)
			else:
				act["again"] = false
		"item":
			if RPG.use_item(act["item"]):
				var r := Dice.roll(act["dmg"])
				await level.dice.damage("%s EATS A BANANA" % target["name"], r, "HP")
				_heal(target, r["total"])
	await _lunge(node, -1.0)


# ------------------------------------------------------------------ enemy turns

func _enemy_turn(e: Dictionary) -> void:
	if e["skip"]:
		e["skip"] = false
		_say("%s is still groveling." % e["name"])
		await _wait(1.0)
		return
	var targets := _alive(party)
	if targets.is_empty():
		return
	# Picks on whoever is easiest to hit, most of the time.
	targets.sort_custom(func(a, b): return a["ac"] < b["ac"])
	var t: Dictionary = targets[0] if randf() < 0.45 else targets.pick_random()
	var atk: Dictionary = e["attacks"].pick_random()
	var mode := _attack_mode(e)
	e["pushed"] = false
	var tag: String = {Dice.ADVANTAGE: "  (ADVANTAGE)", Dice.DISADVANTAGE: "  (DISADVANTAGE)"}.get(mode, "")
	var node: Node2D = e["node"]
	var tw := create_tween()
	tw.tween_property(node, "position:x", e["x"] - 50.0, 0.15)
	await tw.finished
	var d := Dice.d20(mode)
	var hit: bool = await level.dice.check("%s: %s -> %s%s" % [e["name"], atk["name"], t["name"], tag], d, int(atk["hit"]), t["ac"], "AC")
	if hit:
		var r := Dice.roll(atk["dmg"], d["kept"] == 20)
		await level.dice.damage(atk["name"] + (" - CRIT!" if d["kept"] == 20 else ""), r)
		await _hurt(t, r["total"], e)
	else:
		_say("%s misses %s." % [e["name"], t["name"]])
		await _wait(0.6)
	tw = create_tween()
	tw.tween_property(node, "position:x", e["x"], 0.2)
	await tw.finished


# ------------------------------------------------------------------ damage

func _hurt(t: Dictionary, amount: int, source: Dictionary) -> void:
	var dmg := amount
	if t["temp"] > 0:
		var soak := mini(t["temp"], dmg)
		t["temp"] -= soak
		dmg -= soak
	t["hp"] = maxi(0, t["hp"] - dmg)
	_float_number(t, "-%d" % amount, Color(1, 0.35, 0.3))
	_hit_sfx.pitch_scale = 0.5
	_hit_sfx.play()
	await _shake(t["node"])
	_refresh()
	if t["side"] == "party":
		if t["id"] == "sanjeev" and monkey_turns == 0:
			monkey_meter = mini(_monkey_full(), monkey_meter + 1)
		# Concentration check when Joseph takes damage.
		if t["id"] == "joseph" and t["conc"] != null and amount > 0 and t["hp"] > 0:
			var dc := maxi(10, amount / 2)
			var kept: bool = await level.dice.check("JOSEPH: CON SAVE TO KEEP RIZZ BOLT", Dice.d20(), int(t["saves"]["con"]), dc, "DC")
			if not kept:
				t["conc"] = null
				_say("Joseph loses his concentration. The Rizz Bolt fizzles.")
				await _wait(0.8)
	if t["hp"] <= 0 and not t["down"]:
		t["down"] = true
		t["temp"] = 0
		if t["side"] == "party":
			(t["node"] as PartyMember).lie_down()
			t["conc"] = null
			_say("%s is knocked out!" % t["name"])
		else:
			var tw := create_tween().set_parallel()
			tw.tween_property(t["node"], "rotation", PI / 2.2, 0.35)
			tw.tween_property(t["node"], "modulate", Color(0.45, 0.45, 0.5, 0.8), 0.35)
			_say("%s goes down!" % t["name"])
			# Rizz Absorption: Joseph gains temp HP when he drops someone.
			if source.get("id", "") == "joseph":
				var gain := 5 + 1
				source["temp"] = maxi(source["temp"], gain)
				_say("%s goes down!  RIZZ ABSORPTION: Joseph gains %d temp HP." % [t["name"], gain])
		Game.log_beat("battle: %s down" % t["name"])
		_refresh()
		await _wait(1.0)


func _heal(t: Dictionary, amount: int) -> void:
	var was_down: bool = t["down"]
	t["hp"] = mini(t["max"], t["hp"] + amount)
	t["down"] = false
	_float_number(t, "+%d" % amount, Color(0.4, 1, 0.5))
	if was_down and t["side"] == "party":
		(t["node"] as PartyMember).get_up(0.5)
		_say("%s gets back up!" % t["name"])
	_refresh()


func _float_number(t: Dictionary, text: String, color: Color) -> void:
	var l := _label(Vector2(t["x"] - 40, t["top"] + 20), Vector2(80, 30), 22, _stage)
	l.text = text
	l.add_theme_color_override("font_color", color)
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 50, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)


func _shake(node: Node2D) -> void:
	var x := node.position.x
	var was := node.modulate
	node.modulate = Color(1, 0.4, 0.4)
	var tw := create_tween()
	for i in 4:
		tw.tween_property(node, "position:x", x + (8.0 if i % 2 == 0 else -8.0), 0.04)
	tw.tween_property(node, "position:x", x, 0.04)
	await tw.finished
	node.modulate = was


func _push(t: Dictionary) -> void:
	var tw := create_tween()
	tw.tween_property(t["node"], "position:x", t["x"] + 40.0, 0.12)
	tw.tween_property(t["node"], "position:x", t["x"], 0.3)
	await tw.finished


func _lunge(node: PartyMember, dir: float) -> void:
	var tw := create_tween()
	tw.tween_property(node, "position:x", node.position.x + 40.0 * dir, 0.15)
	if dir > 0:
		node.sprite.play(&"walk")
	await tw.finished
	if dir < 0:
		node.sprite.play(&"idle")


# ------------------------------------------------------------------ the end

func _victory() -> void:
	_order_label.text = ""
	_say("VICTORY!")
	Game.log_beat("battle: victory in round %d" % round_no)
	await _wait(1.2)
	await level.say_lines(data.get("win", []))
	for c in party:
		c["hp"] = c["max"]
	_hide_menu()
	await Game.fade_to(1.0, 0.5)
	visible = false
	finished.emit()
	Game.fade_to(0.0, 0.5)


func _defeat() -> void:
	_say("THE PARTY HAS FALLEN.   PRESS U TO TRY THE FIGHT AGAIN")
	Game.log_beat("battle: party wiped in round %d" % round_no)
	await _choose_option("", [{"name": "TRY AGAIN", "type": "pass", "desc": "Start the fight over."}])
	await Game.fade_to(1.0, 0.4)
	_setup()
	await Game.fade_to(0.0, 0.4)
	_run()


# ------------------------------------------------------------------ menus

func _choose_option(title: String, opts: Array) -> int:
	_options = opts
	_index = 0
	_menu_title.text = title
	_menu_panel.visible = true
	_choosing = "menu"
	_draw_menu()
	var i: int = await _picked
	_hide_menu()
	return i


func _hide_menu() -> void:
	_menu_panel.visible = false
	_choosing = ""


func _draw_menu() -> void:
	var first := clampi(_index - 3, 0, maxi(0, _options.size() - _menu_labels.size()))
	for i in _menu_labels.size():
		var oi := first + i
		var l := _menu_labels[i]
		if oi >= _options.size():
			l.text = ""
			continue
		var o: Dictionary = _options[oi]
		var tag := "  (bonus)" if o.get("bonus", false) else ""
		l.text = ("> " if oi == _index else "  ") + o["name"] + tag
		l.add_theme_color_override("font_color", Color(1, 0.85, 0.3) if oi == _index else Color(0.9, 0.9, 0.9))
	_menu_desc.text = _options[_index].get("desc", "")


## Returns the picked combatant, or null if the player backed out.
func _choose_target(pool: Array) -> Variant:
	if pool.is_empty():
		return null
	_targets.assign(pool)
	_index = 0
	_choosing = "target"
	_say("PICK A TARGET   (A / D,  U to confirm,  I to go back)")
	_place_arrow()
	var i: int = await _picked
	_arrow.visible = false
	_choosing = ""
	return null if i < 0 else _targets[i]


func _place_arrow() -> void:
	var t: Dictionary = _targets[_index]
	_arrow.position = Vector2(t["x"] - 20, t["top"] - 70)
	_arrow.visible = true
	_menu_desc.text = "%s   HP %d/%d   AC %d" % [t["name"], t["hp"], t["max"], t["ac"]]


func _process(_delta: float) -> void:
	if _choosing == "":
		return
	if _choosing == "menu":
		if _just(&"move_up") or _just(&"ui_up"):
			_index = wrapi(_index - 1, 0, _options.size())
			Game.play_select()
			_draw_menu()
		elif _just(&"crouch") or _just(&"ui_down"):
			_index = wrapi(_index + 1, 0, _options.size())
			Game.play_select()
			_draw_menu()
		elif _just(&"confirm") or _just(&"interact") or _just(&"ui_accept"):
			Game.play_select()
			_choosing = ""
			_picked.emit(_index)
	elif _choosing == "target":
		if _just(&"move_left") or _just(&"ui_left") or _just(&"move_up"):
			_index = wrapi(_index - 1, 0, _targets.size())
			Game.play_select()
			_place_arrow()
		elif _just(&"move_right") or _just(&"ui_right") or _just(&"crouch"):
			_index = wrapi(_index + 1, 0, _targets.size())
			Game.play_select()
			_place_arrow()
		elif _just(&"confirm") or _just(&"interact") or _just(&"ui_accept"):
			Game.play_select()
			_choosing = ""
			_picked.emit(_index)
		elif _just(&"special") or _just(&"ui_cancel"):
			_choosing = ""
			_picked.emit(-1)


func _just(action: StringName) -> bool:
	return Input.is_action_just_pressed(action)
