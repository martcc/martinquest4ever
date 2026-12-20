extends CanvasLayer
## Turn-based party battle, no dice. Numbers live in data/rpg_stats.json.
## - Damage = move power + attacker's ATK - target's DEF (at least 1).
## - Timed presses (like Paper Mario): when you attack, a ring shrinks onto the target. Press U as
##   it lines up with the circle: PERFECT x1.5, GOOD as is, MISS (late, early or no press) half.
##   When an enemy attacks you, the same ring closes on whoever is getting hit: GOOD halves the
##   damage, PERFECT halves it and hits back for 1. One press per ring, so mashing doesn't work.
## - Six stats (HP, ATTACK, DEFENSE, SPEED, MANA, STAMINA), drawn as a Stand-style chart graded A to
##   E (scripts/battle/stat_chart.gd). Spells cost MANA, physical specials cost STAMINA. GUARD halves
##   damage until your next turn and gives back 2 STAMINA and 1 MANA. Bananas heal 5 and get a
##   knocked-out ally back up.
## - Turn order: everyone is ranked by SPEED once at the start of the fight (ties decided at random)
##   and numbered 1 to n; each fighter has a little numbered triangle over their head, blue for the
##   party, red for enemies, green for whoever's turn it is.
## - Darkness (the gym): rings are tighter for everyone except Ben (From the Closet), and Ben's bow
##   hits harder. Sanjeev's LIGHT ends it.
## - Joseph's Rizz Bolt keeps zapping its target for 1 at the start of his turns until he gets hit.
##   Dropping an enemy with a Joseph move gives him a 2 HP shield (Rizz Absorption).
## - Sanjeev's monkey meter fills when he gets hit (+1) and when Ben provokes him (+2). Full: three
##   turns of Monkey Mode.
## - Everyone down = try again.
##
## Controls: W/S to pick, A/D to pick a target, U/E/Enter to confirm (and for the timed presses),
## I/Esc to go back.

signal finished
signal _picked(index: int)
signal _cmd_done

## 2.5D stage, like Paper Mario: party on the left, enemies on the right, each side staggered in
## depth (further back = higher up and smaller). [x, feet y, scale]
const PARTY_SPOTS := [[100.0, 372.0, 0.70], [255.0, 410.0, 0.78], [410.0, 452.0, 0.86]]
const ENEMY_SPOTS := [[650.0, 452.0, 2.7], [790.0, 410.0, 2.45], [915.0, 372.0, 2.2]]
## Where the back wall meets the floor, and the vanishing point of the floor boards.
const HORIZON_Y := 330.0
const VANISH := Vector2(512, 40)
## Timed press ring: starts this big, has to line up with the circle of TARGET_R.
const RING_START := 120.0
const TARGET_R := 28.0
const GOOD_BAND := 14.0
const PERFECT_BAND := 6.0
const RING_TIME := 1.1
const PARTY_COLOR := Color(0.35, 0.6, 1.0)
const ENEMY_COLOR := Color(0.95, 0.35, 0.3)
const TURN_COLOR := Color(0.35, 1.0, 0.45)

var battle_id := "gym"
## The GSSM level that started the battle (for its dialogue).
var level: Node

var data: Dictionary
var party: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
## Everyone, fastest first. Fixed for the whole fight.
var order: Array[Dictionary] = []
var _current: Dictionary = {}
var dark := false
var monkey_meter := 0
var monkey_turns := 0
var round_no := 0
## For the autopilot: 0 = no ring up, 1 = in the GOOD band, 2 = in the PERFECT band.
var cmd_zone := 0

var _bg: TextureRect
var _dark_rect: ColorRect
var _stage: Node2D
var _log: Label
var _turn_label: Label
var _party_panel: Label
var _chart: StatChart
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
# timed press
var _ring: Node2D
var _cmd_on := false
var _cmd_t := 0.0
var _cmd_len := 1.0
var _cmd_band := 1.0
var _cmd_result := ""
var _cmd_center := Vector2.ZERO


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
	_ring = Node2D.new()
	_ring.z_index = 900
	_ring.draw.connect(_draw_ring)
	add_child(_ring)

	_log = _label(Vector2(40, 64), Vector2(944, 30), 15)
	_turn_label = _label(Vector2(40, 18), Vector2(944, 24), 12)
	_turn_label.add_theme_color_override("font_color", Color(0.85, 0.82, 0.72))

	var bottom := Panel.new()
	bottom.position = Vector2(0, 478)
	bottom.size = Vector2(1024, 122)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.05, 0.11, 0.92)
	st.border_color = Color(0.85, 0.82, 0.72)
	st.border_width_top = 3
	bottom.add_theme_stylebox_override("panel", st)
	add_child(bottom)
	_party_panel = _label(Vector2(18, 490), Vector2(340, 104), 10)
	_party_panel.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_party_panel.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_party_panel.add_theme_constant_override("line_spacing", 6)

	_chart = StatChart.new()
	_chart.position = Vector2(454, 541)
	_chart.radius = 36.0
	_chart.visible = false
	add_child(_chart)

	_menu_panel = Panel.new()
	_menu_panel.position = Vector2(536, 484)
	_menu_panel.size = Vector2(480, 110)
	var ms := StyleBoxFlat.new()
	ms.bg_color = Color(0, 0, 0, 0)
	_menu_panel.add_theme_stylebox_override("panel", ms)
	add_child(_menu_panel)
	_menu_title = _label(Vector2(0, 0), Vector2(230, 20), 12, _menu_panel)
	_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_menu_desc = _label(Vector2(236, 0), Vector2(244, 108), 11, _menu_panel)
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
			"atk": int(s["atk"]), "def": int(s["def"]), "spd": int(s["spd"]),
			"mana": int(s["mana"]), "mana_max": int(s["mana"]), "stamina": int(s["stamina"]), "sta_max": int(s["stamina"]),
			"node": m, "down": false, "guard": false, "shield": 0, "zap": null,
			"x": spot[0], "y": spot[1], "s": spot[2], "top": spot[1] - 240.0 * spot[2]}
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
			"atk": int(e["atk"]), "def": int(e["def"]), "spd": int(e["spd"]), "attacks": e["attacks"],
			"mana": int(e.get("mana", 0)), "mana_max": int(e.get("mana", 0)),
			"stamina": int(e.get("stamina", 0)), "sta_max": int(e.get("stamina", 0)),
			"node": t, "down": false, "stun": false, "weak": false, "guard": false, "shield": 0,
			"x": spot[0], "y": spot[1], "s": spot[2], "top": spot[1] - t.texture.get_height() * spot[2] - 8.0}
		c["bar"] = _hp_bar(Vector2(spot[0], c["top"]))
		enemies.append(c)
	_rank()
	_refresh()


## Fastest first; a tie is a coin flip (shuffle first, then a stable sort on speed).
func _rank() -> void:
	var all: Array[Dictionary] = []
	all.append_array(party)
	all.append_array(enemies)
	all.shuffle()
	var tagged: Array = []
	for i in all.size():
		tagged.append([all[i], i])
	tagged.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0]["spd"] > b[0]["spd"] or (a[0]["spd"] == b[0]["spd"] and a[1] < b[1]))
	order.clear()
	for i in tagged.size():
		var c: Dictionary = tagged[i][0]
		c["num"] = i + 1
		order.append(c)
		c["badge"] = _badge(c)
	Game.log_beat("battle: order " + ", ".join(order.map(func(c: Dictionary) -> String: return "%d %s (spd %d)" % [c["num"], c["name"], c["spd"]])))


## The little numbered triangle over a fighter's head.
func _badge(c: Dictionary) -> Dictionary:
	var at := Vector2(c["x"], c["top"] - 62.0)
	var tri := Polygon2D.new()
	tri.polygon = PackedVector2Array([Vector2(-13, -12), Vector2(13, -12), Vector2(0, 8)])
	tri.position = at
	tri.z_index = 502
	_stage.add_child(tri)
	var edge := Line2D.new()
	edge.points = PackedVector2Array([Vector2(-13, -12), Vector2(13, -12), Vector2(0, 8), Vector2(-13, -12)])
	edge.width = 2.0
	edge.default_color = Color(0, 0, 0, 0.85)
	edge.position = at
	edge.z_index = 503
	_stage.add_child(edge)
	var n := _label(at + Vector2(-12, -14), Vector2(24, 16), 11, _stage)
	n.z_index = 504
	n.text = str(c["num"])
	return {"tri": tri, "num": n}


func _color_of(c: Dictionary) -> Color:
	return PARTY_COLOR if c["side"] == "party" else ENEMY_COLOR


func _chart_for(c: Dictionary) -> void:
	_chart.show_for({"hp": c["max"], "atk": c["atk"], "def": c["def"], "spd": c["spd"],
		"mana": c["mana_max"], "stamina": c["sta_max"]}, _color_of(c))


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
		var tags := ""
		if c["shield"] > 0:
			tags += "  [%d]" % c["shield"]
		if c["guard"]:
			tags += "  GUARD"
		if c.get("stun", false):
			tags += "  GROVEL"
		b["num"].text = ("DOWN" if c["down"] else "%d / %d" % [c["hp"], c["max"]]) + tags
		b["name"].add_theme_color_override("font_color", _color_of(c).lightened(0.45))
		if c.has("badge"):
			var col := TURN_COLOR if is_same(c, _current) else _color_of(c)
			if c["down"]:
				col = Color(0.4, 0.4, 0.42)
			c["badge"]["tri"].color = col
			c["badge"]["tri"].scale = Vector2.ONE * (1.25 if is_same(c, _current) else 1.0)
	var lines: Array[String] = []
	for c in party:
		var extra := ""
		if c["zap"] != null and not c["zap"]["down"]:
			extra += "  ZAP"
		lines.append("%-8s HP %d/%d  MP %d/%d  STA %d/%d%s" % [c["name"], c["hp"], c["max"], c["mana"], c["mana_max"], c["stamina"], c["sta_max"], extra])
	lines.append("BANANAS %d   MONKEY %s   %s" % [int(RPG.items.get("Banana", 0)),
		"MODE!" if monkey_turns > 0 else "%d/%d" % [monkey_meter, _monkey()["meter"]], "DARK" if dark else "LIT"])
	_party_panel.text = "\n".join(lines)


func _monkey() -> Dictionary:
	return RPG.member("sanjeev")["monkey"]


# ------------------------------------------------------------------ flow

func _run() -> void:
	await level.say_lines(data.get("intro", []))
	while true:
		round_no += 1
		Game.log_beat("battle: round %d" % round_no)
		for c in order:
			if c["down"] or _alive(party).is_empty() or _alive(enemies).is_empty():
				continue
			_current = c
			_refresh()
			if c["side"] == "party":
				await _party_turn(c)
			else:
				_chart_for(c)
				await _enemy_turn(c)
		_current = {}
		if _alive(party).is_empty():
			await _defeat()
			return
		if _alive(enemies).is_empty():
			await _victory()
			return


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
	_turn_label.text = "ROUND %d  -  #%d %s'S TURN" % [round_no, c["num"], c["name"]]
	c["guard"] = false
	if c["id"] == "joseph":
		await _joseph_start(c)
		if c["down"]:
			return
	if c["id"] == "sanjeev" and monkey_turns == 0 and monkey_meter >= int(_monkey()["meter"]):
		monkey_turns = int(_monkey()["turns"])
		monkey_meter = 0
		(c["node"] as Node2D).modulate = Color(1.0, 0.75, 0.5)
		_say("SANJEEV GOES FULL MONKEY!")
		Game.log_beat("battle: monkey mode")
		await _shake(c["node"])
		await _wait(0.8)
	_refresh()
	var node: Node2D = c["node"]
	var bob := create_tween().set_loops()
	bob.tween_property(node, "position:y", c["y"] - 6.0, 0.25)
	bob.tween_property(node, "position:y", c["y"], 0.25)
	while true:
		_chart_for(c)
		var opts := _party_options(c)
		_say("%s: WHAT WILL YOU DO?" % c["name"])
		var i: int = await _choose_option(c["name"], opts)
		var act: Dictionary = opts[i]
		if act.has("blocked"):
			_say(act["blocked"])
			Game.play_select()
			await _wait(0.7)
			continue
		var target: Variant = null
		if act.get("kind", "") == "item":
			target = await _choose_target(party)
		elif act.get("ally", false):
			target = await _choose_target(_alive(party))
		elif act.get("all", false) or act.has("provoke") or act.has("light") or act.get("kind", "") == "guard":
			target = {}
		else:
			target = await _choose_target(_alive(enemies))
		if target == null:
			continue
		bob.kill()
		node.position.y = c["y"]
		await _do_party_action(c, act, target)
		break
	if c["id"] == "sanjeev" and monkey_turns > 0:
		monkey_turns -= 1
		if monkey_turns == 0:
			(c["node"] as Node2D).modulate = Color.WHITE
			_say("Sanjeev calms down. He's a boy again.")
			await _wait(0.8)
	_refresh()


## Start of Joseph's turn: his shields wear off and the Rizz Bolt zaps again.
func _joseph_start(c: Dictionary) -> void:
	for p in party:
		if p.get("shield_from_joseph", false):
			p["shield"] = 0
			p["shield_from_joseph"] = false
	_refresh()
	var z: Variant = c["zap"]
	if z != null and not z["down"]:
		_say("The Rizz Bolt is still crackling on %s." % z["name"])
		await _wait(0.5)
		await _hurt(z, 1, c)
		await _wait(0.4)


func _party_options(c: Dictionary) -> Array:
	var s: Dictionary = RPG.member(c["id"])
	var moves: Array = s["moves"]
	if c["id"] == "sanjeev" and monkey_turns > 0:
		moves = _monkey()["moves"]
	var opts: Array = []
	for m: Dictionary in moves:
		var o := m.duplicate()
		var mana := int(m.get("mana", 0))
		var sta := int(m.get("stamina", 0))
		o["name"] = m["name"] + ("   %d MP" % mana if mana > 0 else "") + ("   %d STA" % sta if sta > 0 else "")
		if mana > c["mana"]:
			o["blocked"] = "Not enough MANA for that."
		elif sta > c["stamina"]:
			o["blocked"] = "Not enough STAMINA for that."
		elif m.get("dark_only", false) and not dark:
			o["blocked"] = "Only works in the dark."
		elif m.get("light", false) and not dark:
			o["blocked"] = "It's already lit."
		opts.append(o)
	var bananas := int(RPG.items.get("Banana", 0))
	if bananas > 0:
		opts.append({"name": "BANANA  x%d" % bananas, "kind": "item", "desc": RPG.stats["items"]["Banana"]["desc"]})
	opts.append({"name": "GUARD", "kind": "guard", "desc": "Take half damage until your next turn, and get back 2 STAMINA and 1 MANA."})
	return opts


func _do_party_action(c: Dictionary, act: Dictionary, target) -> void:
	_menu_desc.text = ""
	c["mana"] -= int(act.get("mana", 0))
	c["stamina"] -= int(act.get("stamina", 0))
	_refresh()
	var kind: String = act.get("kind", "")
	if kind == "guard":
		c["guard"] = true
		c["stamina"] = mini(c["sta_max"], c["stamina"] + 2)
		c["mana"] = mini(c["mana_max"], c["mana"] + 1)
		_say("%s braces." % c["name"])
		_refresh()
		await _wait(0.7)
		return
	if kind == "item":
		RPG.use_item("Banana")
		_say("%s gives %s a banana." % [c["name"], target["name"]])
		await _heal(target, int(RPG.stats["items"]["Banana"]["heal"]))
		await _wait(0.6)
		return
	if act.has("shield"):
		target["shield"] = int(act["shield"])
		target["shield_from_joseph"] = true
		_say("RIZZ SHIELD! %s glows. (%d HP shield)" % [target["name"], act["shield"]])
		_float_number(target, "+%d SHIELD" % act["shield"], Color(0.6, 0.8, 1))
		_refresh()
		await _wait(0.8)
		return
	if act.has("light"):
		dark = false
		var tw := create_tween()
		tw.tween_property(_dark_rect, "modulate:a", 0.0, 0.6)
		_say("LIGHT! The gym lights up.")
		_refresh()
		await _wait(0.9)
		return
	if act.has("provoke"):
		var sj: Variant = _member("sanjeev")
		_say("Ben: \"Take 10 or give 10, Sanjeev.\"")
		if sj != null and not sj["down"] and monkey_turns == 0:
			monkey_meter = mini(int(_monkey()["meter"]), monkey_meter + int(act["provoke"]))
			_say("Ben: \"Take 10 or give 10, Sanjeev.\"  Sanjeev is getting angry.")
		_refresh()
		await _wait(1.0)
		return
	# An attack.
	var targets: Array[Dictionary] = []
	if act.get("all", false):
		targets = _alive(enemies)
	else:
		targets.append(target)
	var focus: Dictionary = targets[0] if targets.size() == 1 else enemies[1] if not enemies[1]["down"] else targets[0]
	_say(act["name"].split("   ")[0] + "!")
	await _step_in(c, focus)
	var band := 1.0 if (not dark or c["id"] == "ben") else 0.6
	var result: String = await _timed(Vector2(focus["x"], focus["top"] + 50.0 * focus["s"] / 2.4 + 40.0), float(act.get("speed", 1.0)), band)
	var atk: int = c["atk"]
	if c["id"] == "sanjeev" and monkey_turns > 0:
		atk = int(_monkey()["atk"])
	for t in targets:
		if act.get("stun", false):
			if result != "MISS":
				t["stun"] = true
				_say("%s gets on the floor and grovels." % t["name"])
			else:
				_say("%s ignores the command." % t["name"])
			_refresh()
			continue
		var power := int(act.get("power", 0)) + atk
		if dark and act.has("dark_bonus"):
			power += int(act["dark_bonus"])
		var base := maxi(1, power - (0 if act.get("pierce", false) else int(t["def"])))
		var dmg := _scale(base, result)
		if act.has("execute") and result == "PERFECT" and t["hp"] - dmg <= int(act["execute"]) and t["hp"] > 0:
			dmg = t["hp"]
			_say("SHADOW BACKSHOT! Right in the back.")
		await _hurt(t, dmg, c)
		if act.get("weaken", false) and not t["down"]:
			t["weak"] = true
		if act.has("charge") and not t["down"]:
			c["zap"] = t
	await _step_back(c)
	_refresh()
	await _wait(0.3)


func _scale(base: int, result: String) -> int:
	match result:
		"PERFECT":
			return ceili(base * 1.5)
		"GOOD":
			return base
	return base / 2


func _member(id: String) -> Variant:
	for c in party:
		if c["id"] == id:
			return c
	return null


func _step_in(c: Dictionary, t: Dictionary) -> void:
	var node: Node2D = c["node"]
	if node is PartyMember:
		(node as PartyMember).sprite.play(&"walk")
	var tw := create_tween().set_parallel()
	tw.tween_property(node, "position", Vector2(t["x"] - 120.0, t["y"]), 0.3)
	node.z_index = int(t["y"]) - 299
	await tw.finished
	if node is PartyMember:
		(node as PartyMember).sprite.play(&"idle")


func _step_back(c: Dictionary) -> void:
	var node: Node2D = c["node"]
	var tw := create_tween()
	tw.tween_property(node, "position", Vector2(c["x"], c["y"]), 0.3)
	await tw.finished
	node.z_index = int(c["y"]) - 300


# ------------------------------------------------------------------ enemy turns

func _enemy_turn(e: Dictionary) -> void:
	_turn_label.text = "ROUND %d  -  #%d %s" % [round_no, e["num"], e["name"]]
	e["guard"] = false
	if e["stun"]:
		e["stun"] = false
		_say("%s is still grovelling." % e["name"])
		_refresh()
		await _wait(0.9)
		return
	var atk: Dictionary = e["attacks"][randi() % e["attacks"].size()]
	var pool := _alive(party)
	var targets: Array[Dictionary] = []
	if atk.get("all", false):
		targets = pool
	else:
		targets.append(_pick_victim(pool))
	_say("%s uses %s!" % [e["name"], atk["name"]])
	var node: Node2D = e["node"]
	var focus: Dictionary = targets[0] if targets.size() == 1 else party[1]
	# Wind up, then the ring closes on whoever is about to get hit: press to block.
	var tw := create_tween()
	tw.tween_property(node, "position", Vector2(focus["x"] + 150.0, focus["y"]), 0.35)
	node.z_index = int(focus["y"]) - 299
	await tw.finished
	var band := 0.7 if dark else 1.0
	var result: String = await _timed(Vector2(focus["x"], focus["top"] + 70.0), float(atk.get("speed", 1.0)), band, "BLOCK!")
	for t in targets:
		var dmg := maxi(1, int(atk.get("power", 0)) + int(e["atk"]) - int(t["def"]))
		if e["weak"]:
			dmg = maxi(0, dmg - 1)
		if t["guard"]:
			dmg /= 2
		if result != "MISS":
			dmg /= 2
		await _hurt(t, dmg, e)
	if result == "PERFECT" and not e["down"]:
		_say("PERFECT BLOCK! %s gets hit back." % e["name"])
		await _hurt(e, 1, focus)
	e["weak"] = false
	tw = create_tween()
	tw.tween_property(node, "position", Vector2(e["x"], e["y"]), 0.3)
	await tw.finished
	node.z_index = int(e["y"]) - 300
	_refresh()


## Enemies go for whoever is weakest: lowest HP, half the time; anyone otherwise.
func _pick_victim(pool: Array[Dictionary]) -> Dictionary:
	if randf() < 0.5:
		var best: Dictionary = pool[0]
		for c in pool:
			if c["hp"] < best["hp"]:
				best = c
		return best
	return pool[randi() % pool.size()]


# ------------------------------------------------------------------ timed press

## Shows the shrinking ring at pos and waits for one press. speed > 1 = faster ring,
## band < 1 = tighter timing. Returns "PERFECT", "GOOD" or "MISS".
func _timed(pos: Vector2, speed: float, band: float, prompt := "PRESS U!") -> String:
	_cmd_center = pos
	_cmd_len = RING_TIME / maxf(0.2, speed)
	_cmd_band = band
	_cmd_t = 0.0
	_cmd_result = ""
	_cmd_on = true
	cmd_zone = 0
	_menu_desc.text = prompt
	_ring.visible = true
	await _cmd_done
	_ring.visible = false
	cmd_zone = 0
	var col: Color = {"PERFECT": Color(1, 0.9, 0.3), "GOOD": Color(0.6, 1, 0.6), "MISS": Color(0.8, 0.8, 0.85)}[_cmd_result]
	var l := _label(pos + Vector2(-90, -70), Vector2(180, 30), 22 if _cmd_result == "PERFECT" else 18)
	l.text = _cmd_result + ("!" if _cmd_result != "MISS" else "")
	l.add_theme_color_override("font_color", col)
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 30, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)
	_menu_desc.text = ""
	return _cmd_result


func _ring_r() -> float:
	return lerpf(RING_START, 0.0, _cmd_t / _cmd_len)


func _cmd_tick(delta: float) -> void:
	_cmd_t += delta
	var off := absf(_ring_r() - TARGET_R)
	cmd_zone = 2 if off <= PERFECT_BAND * _cmd_band else (1 if off <= GOOD_BAND * _cmd_band else 0)
	var pressed := _just(&"confirm") or _just(&"interact") or _just(&"ui_accept")
	if pressed:
		_cmd_result = "PERFECT" if cmd_zone == 2 else ("GOOD" if cmd_zone == 1 else "MISS")
	elif _ring_r() < TARGET_R - GOOD_BAND * _cmd_band - 2.0:
		_cmd_result = "MISS"   # too late
	_ring.queue_redraw()
	if _cmd_result != "":
		_cmd_on = false
		_cmd_done.emit()


func _draw_ring() -> void:
	if not _cmd_on:
		return
	var c := _cmd_center
	_ring.draw_arc(c, TARGET_R + GOOD_BAND * _cmd_band, 0, TAU, 40, Color(0.3, 0.9, 0.4, 0.35), GOOD_BAND * _cmd_band * 2.0)
	_ring.draw_arc(c, TARGET_R, 0, TAU, 40, Color(1, 1, 1, 0.95), 3.0)
	var r := _ring_r()
	var near := absf(r - TARGET_R) <= GOOD_BAND * _cmd_band
	_ring.draw_arc(c, maxf(1.0, r), 0, TAU, 48, Color(1, 0.85, 0.3) if near else Color(1, 0.55, 0.2), 4.0)


# ------------------------------------------------------------------ damage

func _hurt(t: Dictionary, amount: int, source: Dictionary) -> void:
	var dmg := amount
	if t["shield"] > 0 and dmg > 0:
		var soak := mini(t["shield"], dmg)
		t["shield"] -= soak
		dmg -= soak
	t["hp"] = maxi(0, t["hp"] - dmg)
	_float_number(t, "-%d" % dmg if dmg > 0 else "0", Color(1, 0.35, 0.3) if dmg > 0 else Color(0.8, 0.8, 0.85))
	if dmg > 0:
		_hit_sfx.pitch_scale = 0.5
		_hit_sfx.play()
		await _shake(t["node"])
	else:
		await _wait(0.25)
	_refresh()
	if t["side"] == "party" and dmg > 0:
		if t["id"] == "sanjeev" and monkey_turns == 0:
			monkey_meter = mini(int(_monkey()["meter"]), monkey_meter + 1)
		if t["id"] == "joseph" and t["zap"] != null:
			t["zap"] = null
			_say("Joseph gets hit and loses focus. The Rizz Bolt fizzles.")
			await _wait(0.7)
	if t["hp"] <= 0 and not t["down"]:
		t["down"] = true
		t["shield"] = 0
		if t["side"] == "party":
			(t["node"] as PartyMember).lie_down()
			t["zap"] = null
			if t["id"] == "sanjeev" and monkey_turns > 0:
				monkey_turns = 0
				(t["node"] as Node2D).modulate = Color.WHITE
			_say("%s is knocked out!" % t["name"])
		else:
			var tw := create_tween().set_parallel()
			tw.tween_property(t["node"], "rotation", PI / 2.2, 0.35)
			tw.tween_property(t["node"], "modulate", Color(0.45, 0.45, 0.5, 0.8), 0.35)
			_say("%s goes down!" % t["name"])
			if source.get("id", "") == "joseph":
				source["shield"] = maxi(source["shield"], 2)
				_say("%s goes down!  RIZZ ABSORPTION: Joseph gets a 2 HP shield." % t["name"])
		Game.log_beat("battle: %s down" % t["name"])
		_refresh()
		await _wait(0.9)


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


# ------------------------------------------------------------------ the end

func _victory() -> void:
	_turn_label.text = ""
	_say("VICTORY!")
	Game.log_beat("battle: victory in round %d" % round_no)
	await _wait(1.2)
	await level.say_lines(data.get("win", []))
	_hide_menu()
	await Game.fade_to(1.0, 0.5)
	visible = false
	finished.emit()
	Game.fade_to(0.0, 0.5)


func _defeat() -> void:
	_say("THE PARTY HAS FALLEN.   PRESS U TO TRY THE FIGHT AGAIN")
	Game.log_beat("battle: party wiped in round %d" % round_no)
	await _choose_option("", [{"name": "TRY AGAIN", "desc": "Start the fight over."}])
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
		l.text = ("> " if oi == _index else "  ") + o["name"]
		l.add_theme_color_override("font_color", (Color(1, 0.85, 0.3) if oi == _index else Color(0.9, 0.9, 0.9)) * (Color(1, 1, 1, 0.45) if o.has("blocked") else Color.WHITE))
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
	_menu_desc.text = "%s   HP %d/%d   ATK %d  DEF %d  SPD %d" % [t["name"], t["hp"], t["max"], t["atk"], t["def"], t["spd"]]
	_chart_for(t)


func _process(delta: float) -> void:
	if _cmd_on:
		_cmd_tick(delta)
		return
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
