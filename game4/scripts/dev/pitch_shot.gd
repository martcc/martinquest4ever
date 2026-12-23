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
		await _screen("menu_3_member", _menu_member, true, "35_locker_room.png")
		await _screen("menu_4_levelup", _menu_levelup, true, "35_locker_room.png")
		await _screen("fight_5_victory", _victory, false)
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
	var rows := [["ACTIONS", "punch"], ["ITEMS", "items"], ["GUARD", "guard"]]
	for i in rows.size():
		var rr := Rect2(r.position.x + 12, r.position.y + 14 + i * 44, r.size.x - 24, 40)
		var selected := i == pick
		if selected:
			UI.select(ci, T, rr)
		_cmd_icon(ci, rows[i][1], rr.position.x + 10, rr.position.y + 4)
		var col: Color = T["sel_text"] if selected else T["text"]
		UI.head(ci, T, rr.position.x + 54, rr.position.y + (10 if T["head_font"] == "press" else 4), rows[i][0], col)


## A command's icon. ITEMS is a little pile, a potion tucked behind the banana, so it reads as "your stuff".
func _cmd_icon(ci: Control, name: String, x: float, y: float) -> void:
	if name == "items":
		UI.icon(ci, "potion", x + 12, y - 4, 16, 2.0)
		UI.icon(ci, "banana", x - 6, y + 5, 16, 2.0)
	else:
		UI.icon(ci, name, x, y, 16, 2.0)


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
	var rows := [["ACTIONS", "punch"], ["ITEMS", "items"], ["GUARD", "guard"]]
	for k in rows.size():
		var r2 := Rect2(cr.position.x + 46, cr.position.y + 16 + k * 44, cr.size.x - 58, 40)
		if k == pick:
			UI.select(ci, T, r2)
		_cmd_icon(ci, rows[k][1], r2.position.x + 6, r2.position.y + 4)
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
			_enemy_tag(ci, e, 2.0 if (aim and e == _coach()) else 0.0, aim and e == _coach())
	if not panels_only:
		_card(ci, jo, 14, true, false)
	# the move list
	var lr := Rect2(194, BAND_Y - 12 + slide_in, 300, CARD_H + 12)
	UI.panel(ci, T, lr)
	var inner: float = T["inner"]
	UI.text(ci, T, lr.position.x + inner + 8, lr.position.y + inner + 2, "ACTIONS  /", T["small_fs"], T["dim"])
	var crumb := UI.width(T, "ACTIONS  / ", T["small_fs"])
	UI.text(ci, T, lr.position.x + inner + 8 + crumb, lr.position.y + inner + 2, "PHYSICAL", T["small_fs"], T["label"])
	## Icons only for signature moves (PRAY, LONGBOW) and every spell. Plain moves stay text.
	var moves := [["PRAY", "pray", "FREE"], ["GLIZZY BASH", "", "2 STA"], ["PUNCH", "", "1 STA"]]
	for i in moves.size():
		var rr := Rect2(lr.position.x + 12, lr.position.y + 38 + i * 40, lr.size.x - 24, 36)
		var selected := i == 1
		if selected:
			UI.select(ci, T, rr)
		var col: Color = T["sel_text"] if selected else T["text"]
		if aim and not selected:
			col = T["dim"]
		if moves[i][1] != "":
			UI.icon(ci, moves[i][1], rr.position.x + 8, rr.position.y + 2, 16, 2.0, Color.WHITE if not aim or selected else Color(1, 1, 1, 0.45))
		UI.text(ci, T, rr.position.x + 50, rr.position.y + 6, moves[i][0], 0, col)
		var cc: Color = T["sel_text"] if selected else (T["label"] if moves[i][2] != "FREE" else T["good"])
		UI.text(ci, T, rr.position.x, rr.position.y + 6, moves[i][2], T["small_fs"], cc, HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 10)
	# what it will do
	var dr := Rect2(502, BAND_Y - 12 + slide_in, 508, CARD_H + 12)
	UI.panel(ci, T, dr)
	var x := dr.position.x + inner + 10
	var y := dr.position.y + inner + 4
	UI.head(ci, T, x, y + (6 if T["head_font"] == "press" else 0), "GLIZZY BASH")
	UI.text(ci, T, x, y + 26, "PHYSICAL  -  MELEE  -  2 STA", T["small_fs"], T["label"])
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
		# the target's side: DEFENSE 1 point blocks 4%, and he's guarding (half damage after DEFENSE)
		cx += _chip(ci, cx, row1, "DEF -4%", T["bad"]) + 8
		cx += _chip(ci, cx, row1, "GUARD x0.5", T["bad"]) + 8
	# the bottom line: everything multiplied together, then the number it lands on.
	# 3 x 1.2 x 1.1 = 3.96, rounded up = 4.  On the guarding coach: 3.96 x 0.96 = 3.8 -> 4, x 0.5 = 2.
	var row2 := ir.position.y + 48
	UI.text(ci, T, ir.position.x + 12, row2 + 6, "TOTAL", T["small_fs"], T["dim"])
	var tw := UI.width(T, "TOTAL ", T["small_fs"]) + 6
	UI.head(ci, T, ir.position.x + 12 + tw, row2 + (8 if T["head_font"] == "press" else 2), "x0.63" if aim else "x1.32", T["bad"] if aim else T["good"])
	var big := "2 DMG" if aim else "4 DMG"
	UI.head(ci, T, ir.position.x, row2 + (8 if T["head_font"] == "press" else 2), big, T["accent"], HORIZONTAL_ALIGNMENT_RIGHT, ir.size.x - 14)
	if aim:
		var co := _coach()
		UI.hand(ci, co["x"] - 34, co["top"] + 70, 2.0)
		UI.head(ci, T, co["x"] - 62 - UI.width(T, "-2", 0, "head_font"), co["top"] - 26, "-2", T["accent"])
		UI.icon(ci, "guard", co["x"] + 26, co["top"] + 2, 16, 1.5)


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
	UI.text(ci, T, r.position.x + 90, r.position.y + 62, "DODGEBALL", T["small_fs"], T["label"])
	# the forecast against the target, same three numbers you get on your own turn.
	# 3 power x ATTACK x1.0 x Joseph's DEFENSE (3 points, 8% blocked) = 2.76, rounded up = 3.
	var ir := Rect2(r.position.x + 10, r.position.y + 88, r.size.x - 20, 60)
	UI.inset(ci, T, ir)
	UI.text(ci, T, ir.position.x + 10, ir.position.y + 8, "BASE", T["small_fs"], T["dim"])
	UI.text(ci, T, ir.position.x + 10, ir.position.y + 26, "3", 0, T["text"])
	UI.text(ci, T, ir.position.x + 64, ir.position.y + 8, "TOTAL", T["small_fs"], T["dim"])
	UI.text(ci, T, ir.position.x + 64, ir.position.y + 26, "x0.92", 0, T["bad"])
	UI.text(ci, T, ir.position.x, ir.position.y + 8, "ON JOSEPH", T["small_fs"], T["dim"], HORIZONTAL_ALIGNMENT_RIGHT, ir.size.x - 10)
	UI.head(ci, T, ir.position.x, ir.position.y + (28 if T["head_font"] == "press" else 22), "3 DMG", T["accent"], HORIZONTAL_ALIGNMENT_RIGHT, ir.size.x - 10)
	# and the target's card is marked
	var tx := 14.0 + 2 * (CARD_W + 8)
	UI.ring(ci, Rect2(tx - 4, BAND_Y - 4, CARD_W + 8, CARD_H + 8), T["bad"])
	UI.tri(ci, tx + CARD_W / 2, BAND_Y - 10, 7, T["bad"])


# ================================================================ pause menu

func _veil(ci: Control) -> void:
	ci.draw_rect(Rect2(0, 0, 1024, 600), Color(0.01, 0.01, 0.03, 0.86))


func _side(ci: Control, pick: int) -> void:
	var r := Rect2(774, 16, 236, 154)
	UI.panel(ci, T, r)
	var rows := ["PARTY", "ITEMS", "OPTIONS"]
	for i in rows.size():
		var rr := Rect2(r.position.x + 12, r.position.y + 14 + i * 42, r.size.x - 24, 38)
		var selected := i == pick
		if selected:
			UI.select(ci, T, rr)
		var col: Color = T["sel_text"] if selected else (T["text"] if i < 2 else T["dim"])
		UI.head(ci, T, rr.position.x + 16, rr.position.y + (10 if T["head_font"] == "press" else 3), rows[i], col)
	var b := Rect2(774, 180, 236, 108)
	UI.panel(ci, T, b)
	var y := b.position.y + 16
	for row in [["silver", "SILVER", "4"], ["arrow", "ARROWS", "3"]]:
		UI.icon(ci, row[0], b.position.x + 16, y, 16, 2.0)
		UI.text(ci, T, b.position.x + 58, y + 4, row[1], 0, T["label"])
		UI.text(ci, T, b.position.x, y + 4, row[2], 0, T["text"], HORIZONTAL_ALIGNMENT_RIGHT, b.size.x - 18)
		y += 40
	var p := Rect2(774, 298, 236, 286)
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
	var classes := {"joseph": "WARLOCK, THE RIZZ GOD", "sanjeev": "WIZARD", "ben": "RANGER"}
	var lv := {"joseph": 3, "sanjeev": 3, "ben": 2}
	var rh := 132.0
	# four rows: a full party is four, an empty slot shows where the fourth one goes
	for i in 4:
		var rr := Rect2(r.position.x + 12, r.position.y + 12 + i * (rh + 6), r.size.x - 24, rh)
		if i >= bt.party.size():
			UI.inset(ci, T, rr)
			UI.text(ci, T, rr.position.x, rr.position.y + rh / 2 - 8, "- EMPTY -", T["small_fs"], T["dim"], HORIZONTAL_ALIGNMENT_CENTER, rr.size.x)
			continue
		var c: Dictionary = bt.party[i]
		var sel := i == 0
		if sel:
			UI.select(ci, T, rr)
		UI.portrait(ci, T, c["id"], Rect2(rr.position.x + 10, rr.position.y + 10, rh - 20, rh - 20))
		var x := rr.position.x + rh + 8
		var y := rr.position.y + 10
		var nc: Color = T["sel_text"] if sel and T["cursor"] == "invert" else (T["accent"] if sel else T["text"])
		var lc: Color = T["sel_text"] if sel and T["cursor"] == "invert" else T["label"]
		UI.head(ci, T, x, y + (4 if T["head_font"] == "press" else 0), c["name"], nc)
		UI.text(ci, T, x + 250, y + 2, "LV", T["small_fs"], lc)
		UI.head(ci, T, x + 276, y + (4 if T["head_font"] == "press" else 0), str(lv.get(c["id"], 1)), nc)
		UI.text(ci, T, x, y + 28, classes.get(c["id"], ""), T["small_fs"], lc)
		var gy := y + 52
		_gauge_on(ci, x, gy, 300, "HP", c["hp"], c["max"], T["hp"], sel)
		_gauge_on(ci, x, gy + 22, 300, "STA", c["stamina"], c["sta_max"], T["sta"], sel)
		_gauge_on(ci, x, gy + 44, 300, "MANA", c["mana"], maxi(1, c["mana_max"]), T["mana"], sel)
		if sel:
			UI.text(ci, T, x + 250, y + 28, "+3 POINTS", T["small_fs"], T["sel_text"] if T["cursor"] == "invert" else T["good"])
		_mini_chart(ci, Vector2(rr.end.x - 96, rr.position.y + rh / 2 + 2), 46.0, c["id"], sel)
	_side(ci, 0)


## The game's stat shape (same six spokes and three coloured wedges as StatChart), small.
const CHART_AXES := [["hp", "HP"], ["def", "DEF"], ["atk", "ATK"], ["stamina", "STA"], ["int", "INT"], ["mana", "MANA"]]
const CHART_GROUPS := [Color(1.0, 0.3, 0.3), Color(0.35, 0.95, 0.4), Color(0.35, 0.55, 1.0)]
const PC := {"joseph": Color(0.93, 0.33, 0.27), "sanjeev": Color(0.36, 0.56, 1.0), "ben": Color(0.5, 0.76, 0.28)}


func _mini_chart(ci: Control, o: Vector2, rad: float, id: String, sel: bool) -> void:
	var rpg: Node = root.get_node("RPG")
	var edge: Dictionary = rpg.stats["leveling"]["chart_max"]
	var n := CHART_AXES.size()
	var pt := func(i: int, rr: float) -> Vector2:
		var a := -PI / 2.0 + TAU * i / n
		return o + Vector2(cos(a), sin(a)) * rr
	var step := TAU / n
	for g in 3:
		var a0 := -PI / 2.0 + step * (2 * g) - step / 2.0
		var wedge := PackedVector2Array([o])
		for j in 13:
			var a := a0 + 2.0 * step * j / 12.0
			wedge.append(o + Vector2(cos(a), sin(a)) * rad)
		ci.draw_colored_polygon(wedge, Color(CHART_GROUPS[g], 0.12))
	var guide := Color(0, 0, 0, 0.55) if sel and T["cursor"] == "invert" else Color(0.85, 0.82, 0.72, 0.18)
	for g in [2, 4]:
		var ring := PackedVector2Array()
		for i in n + 1:
			ring.append(pt.call(i % n, rad * g / 4.0))
		ci.draw_polyline(ring, Color(guide, guide.a * (2.2 if g == 4 else 1.0)), 1.0)
	for i in n:
		ci.draw_line(o, pt.call(i, rad), guide, 1.0)
	var shape := PackedVector2Array()
	for i in n:
		var v := float(rpg.stat(id, CHART_AXES[i][0]))
		shape.append(pt.call(i, rad * clampf(v / maxf(1.0, float(edge[CHART_AXES[i][0]])), 0.06, 1.0)))
	var col: Color = PC.get(id, Color.WHITE)
	ci.draw_colored_polygon(shape, Color(col, 0.5))
	var outline := shape.duplicate()
	outline.append(shape[0])
	ci.draw_polyline(outline, col.lightened(0.35), 2.0)
	var lc: Color = T["sel_text"] if sel and T["cursor"] == "invert" else T["label"]
	var f := UI.font("press")
	for i in n:
		var txt: String = CHART_AXES[i][1]
		var p: Vector2 = pt.call(i, rad + 9.0)
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var at := Vector2(p.x - w / 2.0, p.y + 4)
		if absf(p.x - o.x) > 4.0:
			at.x = p.x - (w + 1.0 if p.x < o.x else -1.0)
		ci.draw_string(f, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, lc)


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
	UI.icon(ci, "potion", ir.get_center().x - 64, ir.get_center().y - 64, 64, 2.0)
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
	# the current game's layout, measure for measure (talk_box.gd): box at the top 952x158,
	# a 240px portrait hanging off its left edge, name tag and text starting 250 in. Only the look is A's.
	var r := Rect2(36, 18, 952, 158)
	UI.panel(ci, T, r)
	var pr := Rect2(22, 2, 240, 240)
	UI.portrait(ci, T, "coach", pr.grow(-6))
	ci.draw_rect(pr.grow(-3), T["accent"], false, 6.0)
	ci.draw_rect(pr, Color("0b0a12"), false, 1.0)
	var nm := "COACH O'CONNOR"
	var nr := Rect2(r.position.x + 250, r.position.y + 16, maxf(110.0, UI.width(T, nm, 0) + 22), 26)
	ci.draw_rect(nr, T["accent"])
	UI.text(ci, T, nr.position.x + 11, nr.position.y + 4, nm, 0, Color("0b0a12"))
	var x := r.position.x + 250
	var y := r.position.y + 54
	var w0 := UI.text(ci, T, x, y, "Alright. Let's start with the basics. ", T["fs"] + 2)
	UI.text(ci, T, x + w0, y, "EVERYONE LISTEN UP!", T["fs"] + 2, T["accent"])
	UI.text(ci, T, x, y + 32, "Most of this applies to everyone in the party!", T["fs"] + 2)
	UI.tri(ci, r.end.x - 26, r.end.y - 18, 7, T["text"])
	# a choice: its own box under the talk box, on the right
	var c := Rect2(738, 186, 250, 140)
	UI.panel(ci, T, c)
	var opts := ["YES", "NO", "MAYBE LATER"]
	for k in opts.size():
		var rr := Rect2(c.position.x + 12, c.position.y + 14 + k * 38, c.size.x - 24, 34)
		if k == 0:
			UI.select(ci, T, rr)
		UI.text(ci, T, rr.position.x + 14, rr.position.y + 5, opts[k], 0, T["sel_text"] if k == 0 else T["text"])


# ================================================================ member, level up, victory

## LO's skill screen, grown into a character sheet: a header card, the stats with what they do, the moves.
const STAT_ROWS := [["hp", "HP", "heart"], ["atk", "ATTACK", "sword"], ["def", "DEFENSE", "helmet"],
	["stamina", "STAMINA", "sneaker"], ["mana", "MANA", "crystal"], ["int", "INTELLECT", "brain"]]


func _stat_effect(key: String, pts: int) -> String:
	match key:
		"hp", "stamina", "mana":
			return "%d MAX" % (2 + 2 * pts)
		"atk", "int":
			return "x%.1f DMG" % (1.0 + 0.1 * pts)
		"def":
			return "-%d%% DMG" % (2 + 2 * pts)
	return ""


func _points(id: String) -> Dictionary:
	var rpg: Node = root.get_node("RPG")
	var out := {}
	for row in STAT_ROWS:
		out[row[0]] = int(rpg.stat(id, row[0]))
	return out


func _header(ci: Control, c: Dictionary, r: Rect2, lv: int, cls: String, note := "") -> void:
	UI.panel(ci, T, r)
	UI.portrait(ci, T, c["id"], Rect2(r.position.x + 16, r.position.y + 16, r.size.y - 32, r.size.y - 32))
	var x := r.position.x + r.size.y
	var y := r.position.y + 16
	UI.head(ci, T, x, y + (4 if T["head_font"] == "press" else 0), c["name"], T["accent"])
	UI.text(ci, T, x, y + 30, cls, T["small_fs"], T["label"])
	UI.text(ci, T, x + 250, y + 2, "LV", T["small_fs"], T["label"])
	UI.head(ci, T, x + 276, y + (4 if T["head_font"] == "press" else 0), str(lv))
	var gx := x + 330
	UI.gauge(ci, T, gx, y + 6, 260, "HP", c["hp"], c["max"], T["hp"])
	UI.gauge(ci, T, gx, y + 30, 260, "STA", c["stamina"], c["sta_max"], T["sta"])
	UI.gauge(ci, T, gx, y + 54, 260, "MANA", c["mana"], maxi(1, c["mana_max"]), T["mana"])
	# no XP: levels come from story moments
	if note != "":
		UI.text(ci, T, x, y + 88, note, T["small_fs"], T["good"])


func _pips(ci: Control, x: float, y: float, pts: int, add := 0, on := Color(), maxp := 20) -> void:
	for i in maxp:
		var c: Color = T["track"]
		if i < pts:
			c = T["text"] if on.a == 0.0 else on
		elif i < pts + add:
			c = T["good"]
		ci.draw_rect(Rect2(x + i * 9, y, 7, 12), Color("000000"))
		ci.draw_rect(Rect2(x + i * 9 + 1, y + 1, 5, 10), c)


func _menu_member(ci: Control, levelup := false) -> void:
	_veil(ci)
	var jo := _active()
	_header(ci, jo, Rect2(14, 16, 752, 150), 3, "WARLOCK, THE RIZZ GOD", "")
	# stats
	var sr := Rect2(14, 174, 432, 410)
	UI.panel(ci, T, sr)
	var inner: float = T["inner"]
	UI.head(ci, T, sr.position.x + inner + 10, sr.position.y + inner + 6, "STATS", T["label"])
	var right_txt := "3 POINTS TO SPEND" if not levelup else "1 POINT LEFT"
	UI.text(ci, T, sr.position.x, sr.position.y + inner + 8, right_txt, T["small_fs"], T["good"], HORIZONTAL_ALIGNMENT_RIGHT, sr.size.x - inner - 12)
	var pts := _points("joseph")
	var adds := {"atk": 1, "def": 1} if levelup else {}
	var sel_key := "atk" if levelup else "hp"
	_big_chart(ci, Vector2(sr.position.x + sr.size.x / 2, sr.position.y + 196), 92.0, "joseph", pts, adds, sel_key)
	# the picked stat, spelled out
	var info := Rect2(sr.position.x + 12, sr.end.y - 74, sr.size.x - 24, 62)
	UI.select(ci, T, info)
	var row: Array = STAT_ROWS[0]
	for rw in STAT_ROWS:
		if rw[0] == sel_key:
			row = rw
	var p: int = pts.get(sel_key, 0)
	var a: int = adds.get(sel_key, 0)
	var tc: Color = T["sel_text"]
	UI.icon(ci, row[2], info.position.x + 10, info.position.y + 14, 16, 2.0)
	UI.text(ci, T, info.position.x + 54, info.position.y + 8, row[1], 0, tc)
	UI.text(ci, T, info.position.x + 54, info.position.y + 34, ("%d POINTS" % p) if a == 0 else ("%d  >  %d POINTS" % [p, p + a]), T["small_fs"], T["good"] if a > 0 else (Color("000000") if T["cursor"] == "invert" else T["label"]))
	var eff := _stat_effect(sel_key, p) if a == 0 else "%s  >  %s" % [_stat_effect(sel_key, p), _stat_effect(sel_key, p + a)]
	UI.text(ci, T, info.position.x, info.position.y + 20, eff, 0, T["good"] if a > 0 else tc, HORIZONTAL_ALIGNMENT_RIGHT, info.size.x - 14)
	if levelup:
		_levelup_side(ci, jo)
		return
	# moves, LO style: two columns with costs, the description underneath
	var mr := Rect2(454, 174, 312, 300)
	UI.panel(ci, T, mr)
	UI.head(ci, T, mr.position.x + inner + 10, mr.position.y + inner + 6, "MOVES", T["label"])
	var moves := [["PRAY", "pray", "FREE"], ["GLIZZY BASH", "", "2 STA"], ["PUNCH", "", "1 STA"], ["RIZZ", "rizz", "3 MANA"]]
	for i in moves.size():
		var rr := Rect2(mr.position.x + 12, mr.position.y + 50 + i * 44, mr.size.x - 24, 40)
		var sel := i == 3
		if sel:
			UI.select(ci, T, rr)
		if moves[i][1] != "":
			UI.icon(ci, moves[i][1], rr.position.x + 8, rr.position.y + 4, 16, 2.0)
		var col: Color = T["sel_text"] if sel else T["text"]
		UI.text(ci, T, rr.position.x + 50, rr.position.y + 8, moves[i][0], 0, col)
		var cc: Color = T["sel_text"] if sel else (T["good"] if moves[i][2] == "FREE" else (T["mana"][1] if moves[i][2].ends_with("MANA") else T["label"]))
		UI.text(ci, T, rr.position.x, rr.position.y + 10, moves[i][2], T["small_fs"], cc, HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 10)
	var dr := Rect2(454, 482, 312, 102)
	UI.panel(ci, T, dr)
	UI.para(ci, T, dr.position.x + 18, dr.position.y + 14, "Walks up and rizzes an enemy: it can't attack Joseph for its next 3 turns.", dr.size.x - 36, T["small_fs"], T["text"], 22)
	_side(ci, 0)


func _menu_levelup(ci: Control) -> void:
	_menu_member(ci, true)


func _levelup_side(ci: Control, c: Dictionary) -> void:
	var r := Rect2(454, 174, 312, 410)
	UI.panel(ci, T, r)
	var inner: float = T["inner"]
	UI.head(ci, T, r.position.x + inner + 10, r.position.y + inner + 6, "LEVEL UP!", T["accent"])
	UI.text(ci, T, r.position.x + inner + 10, r.position.y + 48, "LV 3  >  LV 4", 0, T["text"])
	var y := r.position.y + 90
	UI.text(ci, T, r.position.x + 20, y, "WHAT CHANGES", T["small_fs"], T["dim"])
	y += 28
	for line in [["ATTACK", "x1.2  >  x1.3"], ["DEFENSE", "8%  >  10%"], ["DAMAGE TAKEN", "-8%  >  -10%"]]:
		UI.text(ci, T, r.position.x + 20, y, line[0], 0, T["label"])
		UI.text(ci, T, r.position.x, y, line[1], 0, T["good"], HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 22)
		y += 30
	var ir := Rect2(r.position.x + 14, r.end.y - 120, r.size.x - 28, 104)
	UI.inset(ci, T, ir)
	UI.text(ci, T, ir.position.x + 14, ir.position.y + 12, "LEFT / RIGHT  ADD OR TAKE A POINT", T["small_fs"], T["dim"])
	UI.text(ci, T, ir.position.x + 14, ir.position.y + 40, "E  CONFIRM", T["small_fs"], T["dim"])
	UI.text(ci, T, ir.position.x + 14, ir.position.y + 68, "I  UNDO ALL", T["small_fs"], T["dim"])
	_side(ci, 0)


## After the fight: no XP (levels come from story moments). The party celebrates in a little square
## with fireworks over them; what dropped sits beside it.
const DANCERS := {
	"sanjeev": ["res://assets/party/sanjeev_anims.png", 96, 100, 8],
	"joseph": ["res://assets/party/joseph_anims.png", 96, 120, 4],
	"ben": ["res://assets/party/ben_anims.png", 96, 100, 6],
}


func _victory(ci: Control) -> void:
	ci.draw_rect(Rect2(0, 0, 1024, 600), Color(0.0, 0.0, 0.02, 0.55))
	var r := Rect2(132, 60, 760, 480)
	UI.panel(ci, T, r)
	var inner: float = T["inner"]
	UI.head(ci, T, r.position.x, r.position.y + inner + 10, "VICTORY", T["accent"], HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	UI.text(ci, T, r.position.x, r.position.y + 50, "COACH O'CONNOR, MABEL AND KEVIUS ARE DOWN", T["small_fs"], T["dim"], HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var sq := Rect2(r.position.x + 18, r.position.y + 80, 380, 380)
	_dance_square(ci, sq)
	var lr := Rect2(sq.end.x + 14, sq.position.y, r.end.x - sq.end.x - 32, sq.size.y)
	UI.inset(ci, T, lr)
	UI.text(ci, T, lr.position.x + 16, lr.position.y + 14, "FOUND", T["small_fs"], T["dim"])
	var y := lr.position.y + 44
	for it in [["silver", "SILVER", "x2"], ["banana", "BANANA", "x1"], ["whistle", "SHINY SILVER WHISTLE", "x1"]]:
		UI.icon(ci, it[0], lr.position.x + 16, y, 16, 2.0)
		UI.text(ci, T, lr.position.x + 58, y + 6, it[1], 0, T["text"])
		UI.text(ci, T, lr.position.x, y + 8, it[2], T["small_fs"], T["label"], HORIZONTAL_ALIGNMENT_RIGHT, lr.size.x - 16)
		y += 46
	UI.tri(ci, r.end.x - 26, r.end.y - 18, 7, T["text"])


func _dance_square(ci: Control, sq: Rect2) -> void:
	var steps := 24
	for i in steps:
		var t := float(i) / steps
		ci.draw_rect(Rect2(sq.position.x, sq.position.y + sq.size.y * t, sq.size.x, ceilf(sq.size.y / steps) + 1),
			Color("0b0a1a").lerp(Color("231a35"), t))
	var floor_y := sq.position.y + sq.size.y * 0.88
	ci.draw_rect(Rect2(sq.position.x, floor_y, sq.size.x, sq.end.y - floor_y), Color("17121f"))
	ci.draw_rect(Rect2(sq.position.x, floor_y, sq.size.x, 2), Color("3a2e4c"))
	# fireworks: bursts of square sparks with short fading trails, two more still rising
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bursts := [[0.22, 0.20, 46.0, Color("f2c15a")], [0.70, 0.15, 56.0, Color("e0627a")], [0.50, 0.34, 34.0, Color("7fb0f4")], [0.86, 0.40, 26.0, Color("a7e07a")]]
	for b in bursts:
		var cx: float = sq.position.x + sq.size.x * b[0]
		var cy: float = sq.position.y + sq.size.y * b[1]
		var rad: float = b[2]
		var col: Color = b[3]
		for k in 18:
			var ang := TAU * k / 18.0 + rng.randf_range(-0.08, 0.08)
			var d := rad * rng.randf_range(0.82, 1.0)
			for tr in 4:
				var f := 1.0 - tr * 0.2
				var tx := cx + cos(ang) * d * (1.0 - tr * 0.13)
				var ty := cy + sin(ang) * d * (1.0 - tr * 0.13) + d * 0.12 * f
				ci.draw_rect(Rect2(floorf(tx / 2) * 2, floorf(ty / 2) * 2, 2, 2), Color(col.r, col.g, col.b, 0.85 * f * f))
			var px := cx + cos(ang) * d
			var py := cy + sin(ang) * d + d * 0.12
			ci.draw_rect(Rect2(floorf(px / 2) * 2 - 1, floorf(py / 2) * 2 - 1, 4, 4), col.lightened(0.35))
		ci.draw_rect(Rect2(cx - 3, cy - 3, 6, 6), Color(1, 1, 1, 0.9))
	for rx in [0.34, 0.62]:
		var x0: float = sq.position.x + sq.size.x * rx
		for k in 7:
			ci.draw_rect(Rect2(x0, floor_y - 120 - k * 12, 2, 6), Color(1, 0.85, 0.5, 0.9 - k * 0.12))
	# spotlights, and the dancers (their idle frame until the dance strips land)
	var order := ["sanjeev", "joseph", "ben"]
	for i in order.size():
		var fx := sq.position.x + sq.size.x * (0.2 + 0.3 * i)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(fx - 10, sq.position.y + 150), Vector2(fx + 10, sq.position.y + 150),
			Vector2(fx + 52, floor_y + 6), Vector2(fx - 52, floor_y + 6)]), Color(1, 0.95, 0.8, 0.07))
		ci.draw_rect(Rect2(fx - 46, floor_y + 2, 92, 8), Color(1, 0.95, 0.8, 0.10))
		var d: Array = DANCERS[order[i]]
		var tex := UI.tex(d[0])
		var sc := 1.9
		var fw: float = d[1]
		var fh: float = d[2]
		ci.draw_texture_rect_region(tex, Rect2(fx - fw * sc / 2, floor_y + 8 - fh * sc + 2 * sc, fw * sc, fh * sc), Rect2(fw * d[3], 0, fw, fh))
	UI.ring(ci, sq, Color("050409"))
	UI.ring(ci, sq.grow(-2), Color("2c2539"))


## The stat shape, big: icons at the spoke tips, the picked spoke lit, a level-up preview outlined in gold.
func _big_chart(ci: Control, o: Vector2, rad: float, id: String, pts: Dictionary, adds: Dictionary, sel_key: String) -> void:
	var rpg: Node = root.get_node("RPG")
	var edge: Dictionary = rpg.stats["leveling"]["chart_max"]
	var n := CHART_AXES.size()
	var icons := {"hp": "heart", "def": "helmet", "atk": "sword", "stamina": "sneaker", "int": "brain", "mana": "crystal"}
	var pt := func(i: int, rr: float) -> Vector2:
		var ang := -PI / 2.0 + TAU * i / n
		return o + Vector2(cos(ang), sin(ang)) * rr
	var step := TAU / n
	for g in 3:
		var a0 := -PI / 2.0 + step * (2 * g) - step / 2.0
		var wedge := PackedVector2Array([o])
		for j in 17:
			var ang := a0 + 2.0 * step * j / 16.0
			wedge.append(o + Vector2(cos(ang), sin(ang)) * rad)
		ci.draw_colored_polygon(wedge, Color(CHART_GROUPS[g], 0.12))
	for g in range(1, 5):
		var ring := PackedVector2Array()
		for i in n + 1:
			ring.append(pt.call(i % n, rad * g / 4.0))
		ci.draw_polyline(ring, Color(0.85, 0.82, 0.72, 0.45 if g == 4 else 0.14), 1.0)
	for i in n:
		var lit: bool = CHART_AXES[i][0] == sel_key
		ci.draw_line(o, pt.call(i, rad), Color(T["accent"], 0.9) if lit else Color(0.85, 0.82, 0.72, 0.25), 3.0 if lit else 1.0)
	var shape := PackedVector2Array()
	var after := PackedVector2Array()
	for i in n:
		var k: String = CHART_AXES[i][0]
		var m := maxf(1.0, float(edge[k]))
		shape.append(pt.call(i, rad * clampf(float(pts.get(k, 0)) / m, 0.05, 1.0)))
		after.append(pt.call(i, rad * clampf(float(pts.get(k, 0) + adds.get(k, 0)) / m, 0.05, 1.0)))
	var col: Color = PC.get(id, Color.WHITE)
	ci.draw_colored_polygon(shape, Color(col, 0.5))
	var ol := shape.duplicate()
	ol.append(shape[0])
	ci.draw_polyline(ol, col.lightened(0.35), 2.0)
	if not adds.is_empty():
		var al := after.duplicate()
		al.append(after[0])
		ci.draw_polyline(al, Color(1, 0.9, 0.4), 2.0)
	# icon and number at every tip
	for i in n:
		var k: String = CHART_AXES[i][0]
		var tip: Vector2 = pt.call(i, rad + 30.0)
		var lit: bool = k == sel_key
		if lit:
			UI.ring(ci, Rect2(tip.x - 22, tip.y - 22, 44, 44), T["accent"])
		UI.icon(ci, icons[k], tip.x - 16, tip.y - 16, 16, 2.0)
		var v: int = pts.get(k, 0) + adds.get(k, 0)
		var txt := "%s %d" % [CHART_AXES[i][1], v]
		var w := UI.width(T, txt, T["small_fs"])
		var tx := tip.x - w / 2.0
		var ty := tip.y + 22
		if i == 0:
			ty = tip.y - 6
			tx = tip.x + 26
		elif i == 3:
			tx = tip.x + 26
			ty = tip.y - 8
		var changed: bool = adds.get(k, 0) > 0
		UI.text(ci, T, tx, ty, txt, T["small_fs"], T["good"] if changed else (T["accent"] if lit else T["label"]))
