extends SceneTree
## Dev only: renders the three menu pitches (A NIGHT SHIFT, B ROYAL BLUE, C HALL PASS) over the real gym fight
## and over world screenshots, one PNG per screen per theme.
##   godot --path game4 -s res://scripts/dev/pitch_shot.gd -- --shots=DIR [--world=DIR_WITH_WORLD_PNGS] [--only=A]

const UI := preload("res://scripts/dev/pitch/pitch_ui.gd")

class Canvas extends Control:
	var fn: Callable
	func _draw() -> void:
		if fn.is_valid():
			fn.call(self)

var out := "/tmp"
var world := ""
var bt
var canvas: Canvas
var layer: CanvasLayer
var bg_rect: TextureRect
var T: Dictionary
var t_blink := 0
var anim := -1.0          # >= 0 while drawing the collapse animation
var slide_out := 0.0
var slide_in := 0.0
var card_x := -1.0
var card_dy := 0.0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		elif a.begins_with("--world="):
			world = a.get_slice("=", 1)
		elif a.begins_with("--only="):
			only = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true   # saves go to save_autopilot.cfg, never the real save
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	rpg.add_item("Banana", 2)
	rpg.add_item("Silver", 4)
	rpg.add_item("Power Cell", 1)
	rpg.add_item("Small Health Potion", 3)
	rpg.add_item("Shiny Silver Whistle", 1)
	rpg.add_item("Office Key", 1)
	await _start_battle()
	layer = CanvasLayer.new()
	layer.layer = 20
	root.add_child(layer)
	bg_rect = TextureRect.new()
	bg_rect.size = Vector2(1024, 600)
	bg_rect.stretch_mode = TextureRect.STRETCH_SCALE
	bg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg_rect.visible = false
	layer.add_child(bg_rect)
	canvas = Canvas.new()
	canvas.size = Vector2(1024, 600)
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.add_child(canvas)
	for th in [UI.theme_a(), UI.theme_b(), UI.theme_c()]:
		if only != "" and th["key"] != only:
			continue
		T = th
		await _screen("fight_1_root", _fight_root, false)
		await _screen("fight_2_moves", _fight_moves, false)
		await _screen("fight_3_aim", _fight_aim, false)
		await _screen("fight_4_enemy_turn", _fight_enemy, false)
		await _screen("menu_1_party", _menu_party, true, "35_locker_room.png")
		await _screen("menu_2_items", _menu_items, true, "35_locker_room.png")
		await _screen("talk_1_dialogue", _talk, true, "34_west_hall.png")
		for f in 13:
			anim = f / 12.0
			await _screen("anim_%02d" % f, _fight_collapse, false)
		anim = -1.0
		slide_out = 0.0
		slide_in = 0.0
		card_x = -1.0
	quit()


func _start_battle() -> void:
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"joseph\"\nvar player: Node\n"
	lv.reload()
	var level: Node = lv.new()
	level.player = lv.new()
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"]["gym"]\n\t_build()\n\t_setup()\n'
	sub.reload()
	bt = sub.new()
	bt.level = level
	root.add_child(bt)
	await create_timer(0.3).timeout
	var i := 0
	for c in bt.party:
		c["hp"] = int(c["max"] * [0.85, 0.6, 1.0][i])
		c["stamina"] = maxi(0, int(c["sta_max"]) - [0, 2, 2][i])
		i += 1
	# hide every piece of the current UI; keep the room, the floor and the people
	for ch in bt.get_children():
		if ch is Control and ch != bt._bg and ch != bt._dark_rect:
			ch.visible = false
	for ch in bt._stage.get_children():
		if ch is Label or ch is ColorRect or ch is Polygon2D or ch is Line2D:
			ch.visible = false


func _screen(name: String, fn: Callable, on_world: bool, bg := "") -> void:
	bt.visible = not on_world
	bg_rect.visible = on_world
	if on_world and world != "":
		var img := Image.load_from_file(world.path_join(bg))
		if img:
			bg_rect.texture = ImageTexture.create_from_image(img)
	canvas.fn = fn
	canvas.queue_redraw()
	await create_timer(0.25).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, T["key"], name])


# ================================================================ data helpers

func _member(i: int) -> Dictionary:
	return bt.party[i]


func _active() -> Dictionary:
	for c in bt.party:
		if c["id"] == "joseph":
			return c
	return bt.party[0]


func _coach() -> Dictionary:
	return bt.enemies[0]


# ================================================================ fight pieces

const BAND_Y := 430.0
const CARD_W := 172.0
const CARD_H := 160.0


## The line at the top: what just happened / whose turn. A and C: bare text like a caption. B: a window.
func _log(ci: Control, s: String) -> void:
	if T["log_box"]:
		UI.panel(ci, T, Rect2(14, 14, 640, 48))
		UI.text(ci, T, 30, 26, s)
	else:
		UI.text(ci, T, 24, 20, s, T["fs"] + 2)


## Faces in turn order, top right. The one acting is bigger and ringed in the accent colour.
func _turn_order(ci: Control, now := 0) -> void:
	var order := [["joseph", true], ["coach", false], ["sanjeev", true], ["mabel", false], ["ben", true], ["kevius", false]]
	var x := 1010.0
	var y := 16.0
	var label_w := UI.width(T, "TURN ORDER", T["small_fs"])
	for k in range(order.size() - 1, -1, -1):
		var big: bool = k == now
		var s := 44.0 if big else 32.0
		x -= s + 6
		var r := Rect2(x, y + (0.0 if big else 6.0), s, s)
		ci.draw_rect(r.grow(2), Color("000000"))
		UI.portrait(ci, T, order[k][0], r, k < now)
		var c: Color = T["accent"] if big else (T["label"] if order[k][1] else T["bad"])
		UI.ring(ci, r.grow(2), c)
		if big:
			UI.tri(ci, r.get_center().x, r.end.y + 10, 6, T["accent"], false)
	UI.text(ci, T, x - label_w - 10, y + 12, "TURN ORDER", T["small_fs"], T["dim"])


## One party card: face band, name, HP / STA / MANA. "now" raises it and rings it in the accent colour.
func _card(ci: Control, c: Dictionary, x: float, now: bool, dim: bool, effects := [], dy := 0.0) -> void:
	var y := BAND_Y - (12.0 if now else 0.0) + dy
	var r := Rect2(x, y, CARD_W, CARD_H + (12.0 if now else 0.0))
	UI.panel(ci, T, r)
	if now:
		UI.ring(ci, r.grow(-2), T["accent"])
	var inner: float = T["inner"]
	UI.portrait(ci, T, c["id"], Rect2(x + inner + 2, y + inner + 2, CARD_W - 2 * inner - 4, 62), dim, true)
	var ex := x + CARD_W - inner - 4 - 20
	for e in effects:
		ci.draw_rect(Rect2(ex - 2, y + inner + 4, 22, 22), Color(0, 0, 0, 0.75))
		UI.icon(ci, e, ex, y + inner + 6, 16, 1.125)
		ex -= 24
	var tx := x + inner + 6
	var ty := y + inner + 66
	UI.text(ci, T, tx, ty, c["name"], 0, T["accent"] if now else (T["dim"] if dim else T["text"]))
	if now:
		UI.text(ci, T, tx, ty, "NOW", T["small_fs"], T["accent"], HORIZONTAL_ALIGNMENT_RIGHT, CARD_W - 2 * inner - 12)
	var gw := CARD_W - 2 * inner - 12
	UI.gauge(ci, T, tx, ty + 26, gw, "HP", c["hp"], c["max"], T["hp"])
	UI.gauge(ci, T, tx, ty + 44, gw, "STA", c["stamina"], c["sta_max"], T["sta"])
	UI.gauge(ci, T, tx, ty + 62, gw, "MANA", c["mana"], maxi(1, c["mana_max"]), T["mana"])


func _party_band(ci: Control, now_id: String) -> void:
	var x := 14.0
	for c in bt.party:
		var fx := []
		if c["id"] == "ben":
			fx = ["pray"]
		if c["id"] == "sanjeev":
			fx = ["guard"]
		var is_now: bool = c["id"] == now_id
		if is_now and anim >= 0.0:
			_card(ci, c, lerpf(x, 14.0, card_x), true, false, fx)
		else:
			_card(ci, c, x, is_now, now_id != "" and not is_now, fx, 0.0 if is_now else slide_out)
		x += CARD_W + 8


func _command_box(ci: Control, pick: int) -> void:
	var r := Rect2(774, BAND_Y + slide_out, 236, CARD_H)
	UI.panel(ci, T, r)
	var rows := [["ACTIONS", "punch"], ["ITEMS", "banana"], ["GUARD", "guard"]]
	for i in rows.size():
		var rr := Rect2(r.position.x + 12, r.position.y + 14 + i * 44, r.size.x - 24, 40)
		var selected := i == pick
		if selected:
			UI.select(ci, T, rr)
		UI.icon(ci, rows[i][1], rr.position.x + 10, rr.position.y + 4, 16, 2.0)
		var col: Color = T["sel_text"] if selected else T["text"]
		UI.head(ci, T, rr.position.x + 54, rr.position.y + (10 if T["head_font"] == "press" else 4), rows[i][0], col)


## The enemy tag that sits over a fighter: name and a slim HP bar, optional ghost = the damage you'd do.
func _enemy_tag(ci: Control, e: Dictionary, ghost := 0.0, target := false) -> void:
	var cx: float = e["x"]
	var top: float = e["top"]
	var w := 124.0
	var r := Rect2(cx - w / 2, top - 30, w, 40)
	UI.panel(ci, T, r, 0.92)
	if target:
		UI.ring(ci, r.grow(-2), T["accent"])
	UI.text(ci, T, r.position.x + 10, r.position.y + 4, e["name"], T["small_fs"], T["bad"] if not target else T["accent"])
	UI.bar(ci, T, Rect2(r.position.x + 10, r.position.y + 24, w - 20, 10), e["hp"], e["max"], T["hp"], ghost, true)


# ================================================================ fight screens

func _fight_root(ci: Control) -> void:
	_log(ci, "JOSEPH: WHAT WILL YOU DO?")
	_turn_order(ci, 0)
	for e in bt.enemies:
		_enemy_tag(ci, e)
	if T["key"] == "B":
		_ff_rows(ci, "joseph", 0)
		return
	_party_band(ci, "joseph")
	_command_box(ci, 0)


## B's root: the FF layout. Commands on the left, one wide window with a row per member.
func _ff_rows(ci: Control, now_id: String, pick: int) -> void:
	var cr := Rect2(14, BAND_Y + slide_out, 210, CARD_H)
	var rr := Rect2(232, BAND_Y + slide_out, 778, CARD_H)
	UI.panel(ci, T, rr)
	var heads := ["NAME", "HP", "STA", "MANA"]
	var cols := [300.0, 470.0, 640.0, 810.0]
	for k in heads.size():
		UI.text(ci, T, cols[k] - (0.0 if k == 0 else 0.0), rr.position.y + 10, heads[k], T["small_fs"], T["dim"])
	var i := 0
	for c in bt.party:
		var y := rr.position.y + 36 + i * 40
		var now: bool = c["id"] == now_id
		if now:
			var t2 := T.duplicate()
			t2["cursor"] = "bar"
			t2["sel"] = Color(1, 1, 1, 0.12)
			t2["sel_hi"] = T["accent"]
			UI.select(ci, t2, Rect2(rr.position.x + 14, y - 2, rr.size.x - 28, 38))
		UI.portrait(ci, T, c["id"], Rect2(rr.position.x + 18, y, 34, 34), not now and now_id != "")
		var fx := ["pray"] if c["id"] == "ben" else (["guard"] if c["id"] == "sanjeev" else [])
		var nw := UI.text(ci, T, cols[0], y + 6, c["name"], 0, T["accent"] if now else T["text"])
		for e in fx:
			UI.icon(ci, e, cols[0] + nw + 10, y + 6, 16, 1.25)
		_row_gauge(ci, cols[1], y + 6, 150, c["hp"], c["max"], T["hp"])
		_row_gauge(ci, cols[2], y + 6, 150, c["stamina"], c["sta_max"], T["sta"])
		_row_gauge(ci, cols[3], y + 6, 150, c["mana"], maxi(1, c["mana_max"]), T["mana"])
		i += 1
	UI.panel(ci, T, cr)
	var rows := [["ACTIONS", "punch"], ["ITEMS", "banana"], ["GUARD", "guard"]]
	for k in rows.size():
		var r2 := Rect2(cr.position.x + 46, cr.position.y + 16 + k * 44, cr.size.x - 58, 40)
		if k == pick:
			UI.select(ci, T, r2)
		UI.icon(ci, rows[k][1], r2.position.x + 6, r2.position.y + 4, 16, 2.0)
		UI.head(ci, T, r2.position.x + 48, r2.position.y + 4, rows[k][0], T["text"])


func _row_gauge(ci: Control, x: float, y: float, w: float, v: float, m: float, pair: Array) -> void:
	UI.text(ci, T, x, y - 6, "%d/%d" % [v, m], T["small_fs"], T["text"], HORIZONTAL_ALIGNMENT_RIGHT, w)
	UI.bar(ci, T, Rect2(x, y + 14, w, 10), v, m, pair)


## The collapse: the other cards are gone, JOSEPH holds the left, the moves and what they'll do get the rest.
func _fight_moves(ci: Control, aim := false, panels_only := false) -> void:
	var jo := _active()
	if not panels_only:
		_log(ci, "JOSEPH: WHAT WILL YOU DO?" if not aim else "GLIZZY BASH: PICK A TARGET")
		_turn_order(ci, 0)
		for e in bt.enemies:
			_enemy_tag(ci, e, 4.0 if (aim and e == _coach()) else 0.0, aim and e == _coach())
	if not panels_only:
		_card(ci, jo, 14, true, false)
	# the move list
	var lr := Rect2(194, BAND_Y - 12 + slide_in, 300, CARD_H + 12)
	UI.panel(ci, T, lr)
	var inner: float = T["inner"]
	UI.text(ci, T, lr.position.x + inner + 8, lr.position.y + inner + 2, "ACTIONS  /", T["small_fs"], T["dim"])
	var crumb := UI.width(T, "ACTIONS  / ", T["small_fs"])
	UI.text(ci, T, lr.position.x + inner + 8 + crumb, lr.position.y + inner + 2, "PHYSICAL", T["small_fs"], T["label"])
	var moves := [["PRAY", "pray", "FREE"], ["GLIZZY BASH", "bash", "2 STA"], ["PUNCH", "punch", "1 STA"]]
	for i in moves.size():
		var rr := Rect2(lr.position.x + 12, lr.position.y + 38 + i * 40, lr.size.x - 24, 36)
		var selected := i == 1
		if selected:
			UI.select(ci, T, rr)
		var col: Color = T["sel_text"] if selected else T["text"]
		if aim and not selected:
			col = T["dim"]
		UI.icon(ci, moves[i][1], rr.position.x + 8, rr.position.y + 2, 16, 2.0, Color.WHITE if not aim or selected else Color(1, 1, 1, 0.45))
		UI.text(ci, T, rr.position.x + 50, rr.position.y + 6, moves[i][0], 0, col)
		var cc: Color = T["sel_text"] if selected else (T["label"] if moves[i][2] != "FREE" else T["good"])
		UI.text(ci, T, rr.position.x, rr.position.y + 6, moves[i][2], T["small_fs"], cc, HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 10)
	# what it will do
	var dr := Rect2(502, BAND_Y - 12 + slide_in, 508, CARD_H + 12)
	UI.panel(ci, T, dr)
	var x := dr.position.x + inner + 10
	var y := dr.position.y + inner + 4
	UI.icon(ci, "bash", x, y, 24, 2.0)
	UI.head(ci, T, x + 58, y + (6 if T["head_font"] == "press" else 0), "GLIZZY BASH")
	UI.text(ci, T, x + 58, y + 26, "PHYSICAL  -  MELEE  -  2 STA", T["small_fs"], T["label"])
	UI.para(ci, T, x + 210 + 58, y + 2, "Bashes them over the head with the glizzy.", 200, T["small_fs"], T["text"], 20)
	# the forecast: base, what pushes it up or down, the number
	var fy := dr.position.y + 72
	var ir := Rect2(x - 4, fy, dr.size.x - 2 * inner - 12, 92)
	UI.inset(ci, T, ir)
	var cx := ir.position.x + 12
	var row1 := ir.position.y + 8
	cx += UI.text(ci, T, cx, row1, "3", 0, T["text"]) + 6
	cx += UI.text(ci, T, cx, row1 + 2, "BASE", T["small_fs"], T["dim"]) + 14
	cx += _chip(ci, cx, row1, "ATTACK x1.2", T["good"]) + 8
	cx += _chip(ci, cx, row1, "BLESSING +10%", T["good"]) + 8
	if aim:
		cx += _chip(ci, cx, row1, "DEF -2%", T["bad"]) + 8
	var row2 := ir.position.y + 48
	UI.text(ci, T, ir.position.x + 12, row2 + 6, "EXPECTED" if aim else "BEFORE DEFENSE", T["small_fs"], T["dim"])
	if aim:
		UI.text(ci, T, ir.position.x + 110, row2 + 6, "ON COACH O'CONNOR  (14 HP LEFT)", T["small_fs"], T["label"])
	var big := "4 DMG"
	UI.head(ci, T, ir.position.x, row2 + (8 if T["head_font"] == "press" else 2), big, T["accent"], HORIZONTAL_ALIGNMENT_RIGHT, ir.size.x - 14)
	if aim:
		var co := _coach()
		UI.hand(ci, co["x"] - 34, co["top"] + 70, 2.0)
		UI.head(ci, T, co["x"] - 62 - UI.width(T, "-4", 0, "head_font"), co["top"] - 26, "-4", T["accent"])


## One frame of the collapse: the root slides away, JOSEPH's card glides left, the move panels rise.
func _fight_collapse(ci: Control) -> void:
	var e1 := ease(clampf(anim * 1.6, 0.0, 1.0), -2.2)          # out: first 60%
	var e2 := ease(clampf((anim - 0.25) / 0.75, 0.0, 1.0), -2.2) # in: last 75%
	slide_out = 220.0 * e1
	card_x = ease(clampf(anim * 1.3, 0.0, 1.0), -2.4)
	slide_in = 220.0 * (1.0 - e2)
	if T["key"] == "B":
		_log(ci, "JOSEPH: WHAT WILL YOU DO?")
		_turn_order(ci, 0)
		for e in bt.enemies:
			_enemy_tag(ci, e)
		_ff_rows(ci, "joseph", 0)
		_card(ci, _active(), 14, true, false, [], 220.0 * (1.0 - e2))
		var keep := anim
		anim = 0.0
		_fight_moves_panels(ci)
		anim = keep
		return
	_fight_root_cards(ci)
	_fight_moves_panels(ci)


func _fight_root_cards(ci: Control) -> void:
	_log(ci, "JOSEPH: WHAT WILL YOU DO?")
	_turn_order(ci, 0)
	for e in bt.enemies:
		_enemy_tag(ci, e)
	_party_band(ci, "joseph")
	_command_box(ci, 0)


func _fight_moves_panels(ci: Control) -> void:
	_fight_moves(ci, false, true)


func _fight_aim(ci: Control) -> void:
	_fight_moves(ci, true)


func _chip(ci: Control, x: float, y: float, s: String, c: Color) -> float:
	var w := UI.width(T, s, T["small_fs"]) + 16
	var r := Rect2(x, y + 2, w, 26)
	ci.draw_rect(r.grow(-2), Color(c.r, c.g, c.b, 0.16))
	UI.ring(ci, r, Color(c.r, c.g, c.b, 0.7))
	UI.tri(ci, x + 8, y + 15, 4, c, s.contains("-"))
	UI.text(ci, T, x + 14, y + 4, s, T["small_fs"], c)
	return w + 2


func _fight_enemy(ci: Control) -> void:
	_log(ci, "COACH O'CONNOR WINDS UP A DODGEBALL!")
	_turn_order(ci, 1)
	for e in bt.enemies:
		_enemy_tag(ci, e, 0.0, e == _coach())
	_party_band(ci, "")
	# what the enemy is doing, where the command box sits on your turn
	var r := Rect2(774, BAND_Y, 236, CARD_H)
	UI.panel(ci, T, r)
	UI.portrait(ci, T, "coach", Rect2(r.position.x + 14, r.position.y + 14, 64, 64))
	UI.text(ci, T, r.position.x + 90, r.position.y + 16, "COACH", 0, T["bad"])
	UI.text(ci, T, r.position.x + 90, r.position.y + 40, "O'CONNOR", 0, T["bad"])
	UI.text(ci, T, r.position.x + 14, r.position.y + 92, "DODGEBALL", 0, T["text"])
	UI.text(ci, T, r.position.x + 14, r.position.y + 118, "3 BASE POWER", T["small_fs"], T["label"])


# ================================================================ pause menu

func _veil(ci: Control) -> void:
	ci.draw_rect(Rect2(0, 0, 1024, 600), Color(0.01, 0.01, 0.03, 0.86))


func _side(ci: Control, pick: int) -> void:
	var r := Rect2(774, 16, 236, 196)
	UI.panel(ci, T, r)
	var rows := ["PARTY", "ITEMS", "JOURNAL", "OPTIONS"]
	for i in rows.size():
		var rr := Rect2(r.position.x + 12, r.position.y + 14 + i * 42, r.size.x - 24, 38)
		var selected := i == pick
		if selected:
			UI.select(ci, T, rr)
		var col: Color = T["sel_text"] if selected else (T["text"] if i < 2 else T["dim"])
		UI.head(ci, T, rr.position.x + 16, rr.position.y + (10 if T["head_font"] == "press" else 3), rows[i], col)
	var b := Rect2(774, 222, 236, 150)
	UI.panel(ci, T, b)
	var y := b.position.y + 16
	for row in [["silver", "SILVER", "4"], ["arrow", "ARROWS", "3"], ["banana", "BANANAS", "2"]]:
		UI.icon(ci, row[0], b.position.x + 16, y, 16, 2.0)
		UI.text(ci, T, b.position.x + 58, y + 4, row[1], 0, T["label"])
		UI.text(ci, T, b.position.x, y + 4, row[2], 0, T["text"], HORIZONTAL_ALIGNMENT_RIGHT, b.size.x - 18)
		y += 40
	var p := Rect2(774, 382, 236, 202)
	UI.panel(ci, T, p)
	UI.text(ci, T, p.position.x + 16, p.position.y + 16, "LOCATION", T["small_fs"], T["dim"])
	UI.head(ci, T, p.position.x + 16, p.position.y + 38, "LOCKER ROOM")
	UI.text(ci, T, p.position.x + 16, p.position.y + 80, "CHAPTER", T["small_fs"], T["dim"])
	UI.text(ci, T, p.position.x + 16, p.position.y + 100, "1  -  GSSM", 0, T["text"])
	UI.text(ci, T, p.position.x + 16, p.position.y + 140, "TIME", T["small_fs"], T["dim"])
	UI.text(ci, T, p.position.x + 16, p.position.y + 160, "01:24", 0, T["text"])


func _menu_party(ci: Control) -> void:
	_veil(ci)
	var r := Rect2(14, 16, 752, 568)
	UI.panel(ci, T, r)
	var inner: float = T["inner"]
	var classes := {"joseph": "WARLOCK, THE RIZZ GOD", "sanjeev": "WIZARD", "ben": "RANGER"}
	var lv := {"joseph": 3, "sanjeev": 3, "ben": 2}
	var i := 0
	for c in bt.party:
		var rr := Rect2(r.position.x + 12, r.position.y + 14 + i * 182, r.size.x - 24, 172)
		if i == 0:
			UI.select(ci, T, rr)
		var sel := i == 0
		UI.portrait(ci, T, c["id"], Rect2(rr.position.x + 12, rr.position.y + 12, 148, 148))
		var x := rr.position.x + 180
		var y := rr.position.y + 14
		var nc: Color = T["sel_text"] if sel and T["cursor"] == "invert" else (T["accent"] if sel else T["text"])
		UI.head(ci, T, x, y + (4 if T["head_font"] == "press" else 0), c["name"], nc)
		var lc: Color = T["sel_text"] if sel and T["cursor"] == "invert" else T["label"]
		UI.text(ci, T, x, y + 30, classes.get(c["id"], ""), T["small_fs"], lc)
		UI.text(ci, T, x + 300, y + 2, "LV", T["small_fs"], lc)
		UI.head(ci, T, x + 326, y + (4 if T["head_font"] == "press" else 0), str(lv.get(c["id"], 1)), nc)
		var gy := y + 62
		var gw := 300.0
		_gauge_on(ci, x, gy, gw, "HP", c["hp"], c["max"], T["hp"], sel)
		_gauge_on(ci, x, gy + 24, gw, "STA", c["stamina"], c["sta_max"], T["sta"], sel)
		_gauge_on(ci, x, gy + 48, gw, "MANA", c["mana"], maxi(1, c["mana_max"]), T["mana"], sel)
		_gauge_on(ci, x, gy + 72, gw, "XP", [18, 18, 6][i], 25, T["xp"], sel)
		# stat block, two columns
		var sx := x + 330
		var stats := [["ATK", c["atk"]], ["DEF", c["def"]], ["INT", c["int"]], ["STA", c["spd"]]]
		for k in stats.size():
			var col := k % 2
			var row := k / 2
			UI.text(ci, T, sx + col * 100, gy + row * 28, stats[k][0], T["small_fs"], lc)
			UI.text(ci, T, sx + col * 100 + 40, gy + row * 28 - 2, str(stats[k][1]), 0, nc if sel else T["text"])
		if i == 0:
			UI.text(ci, T, sx, gy + 72, "+3 POINTS TO SPEND", T["small_fs"], T["sel_text"] if T["cursor"] == "invert" else T["good"])
		i += 1
	_side(ci, 0)


func _gauge_on(ci: Control, x: float, y: float, w: float, tag: String, v: float, m: float, pair: Array, sel: bool) -> void:
	if sel and T["cursor"] == "invert":
		# on the white selection, labels go black and the bar keeps its colour
		var t2 := T.duplicate()
		t2["label"] = Color("000000")
		t2["text"] = Color("000000")
		UI.gauge(ci, t2, x, y, w, tag, v, m, pair)
	else:
		UI.gauge(ci, T, x, y, w, tag, v, m, pair)


func _menu_items(ci: Control) -> void:
	_veil(ci)
	var r := Rect2(14, 16, 360, 568)
	UI.panel(ci, T, r)
	var inner: float = T["inner"]
	UI.head(ci, T, r.position.x + inner + 10, r.position.y + inner + 6, "ITEMS", T["label"])
	var items := [["banana", "BANANA", 2], ["potion", "SMALL HEALTH POTION", 3], ["power_cell", "POWER CELL", 1],
		["arrow", "ARROW", 3], ["whistle", "SHINY SILVER WHISTLE", 1], ["key", "OFFICE KEY", 1], ["note", "GREYSON'S NOTE", 1]]
	for i in items.size():
		var rr := Rect2(r.position.x + 12, r.position.y + 50 + i * 44, r.size.x - 24, 40)
		var sel := i == 1
		if sel:
			UI.select(ci, T, rr)
		UI.icon(ci, items[i][0], rr.position.x + 8, rr.position.y + 4, 16, 2.0)
		var col: Color = T["sel_text"] if sel else (T["text"] if i < 4 else T["label"])
		UI.text(ci, T, rr.position.x + 50, rr.position.y + 8, items[i][1], 0, col)
		UI.text(ci, T, rr.position.x, rr.position.y + 8, "x%d" % items[i][2], T["small_fs"], col, HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 10)
	# detail
	var d := Rect2(382, 16, 384, 568)
	UI.panel(ci, T, d)
	var ir := Rect2(d.position.x + 16, d.position.y + 16, d.size.x - 32, 220)
	UI.inset(ci, T, ir)
	UI.icon(ci, "potion", ir.get_center().x - 64, ir.get_center().y - 64, 32, 4.0)
	var x := d.position.x + 22
	var y := ir.end.y + 16
	UI.head(ci, T, x, y, "SMALL HEALTH POTION")
	UI.text(ci, T, x, y + 30, "CONSUMABLE  -  x3", T["small_fs"], T["label"])
	y = UI.para(ci, T, x, y + 62, "Heals 2 HP. Works in a fight or out of one.", d.size.x - 44, 0, T["text"], 24)
	UI.text(ci, T, x, y + 18, "USE ON", T["small_fs"], T["dim"])
	var px := x
	var k := 0
	for c in bt.party:
		var pr := Rect2(px, y + 44, 64, 64)
		UI.portrait(ci, T, c["id"], pr, k != 1)
		if k == 1:
			UI.ring(ci, pr.grow(2), T["accent"])
		UI.bar(ci, T, Rect2(px, y + 114, 64, 10), c["hp"], c["max"], T["hp"], 0.0)
		px += 80
		k += 1
	_side(ci, 1)


# ================================================================ dialogue

func _talk(ci: Control) -> void:
	var r := Rect2(14, 430, 996, 156)
	var nr := Rect2(30, 394, 250, 42)
	UI.panel(ci, T, nr)
	UI.head(ci, T, nr.position.x + 14, nr.position.y + (12 if T["head_font"] == "press" else 6), "COACH O'CONNOR", T["accent"])
	UI.panel(ci, T, r)
	UI.portrait(ci, T, "coach", Rect2(r.position.x + 16, r.position.y + 16, 124, 124))
	var x := r.position.x + 160
	var y := r.position.y + 18
	var w0 := UI.text(ci, T, x, y, "Alright. Let's start with the basics. ", T["fs"] + 2)
	UI.text(ci, T, x + w0, y, "EVERYONE LISTEN UP!", T["fs"] + 2, T["accent"])
	UI.text(ci, T, x, y + 30, "Most of this applies to everyone in the party!", T["fs"] + 2)
	UI.tri(ci, r.end.x - 26, r.end.y - 18, 7, T["text"])
	# a choice, LO style: its own box, right side, above the talk box
	var c := Rect2(760, 246, 250, 140)
	UI.panel(ci, T, c)
	var opts := ["YES", "NO", "MAYBE LATER"]
	for i in opts.size():
		var rr := Rect2(c.position.x + 12, c.position.y + 14 + i * 38, c.size.x - 24, 34)
		if i == 0:
			UI.select(ci, T, rr)
		UI.text(ci, T, rr.position.x + 14, rr.position.y + 5, opts[i], 0, T["sel_text"] if i == 0 else T["text"])
