extends Control
## The battle's screen furniture in the NIGHT SHIFT look (menu option A), drawn every frame from the
## battle's own state (battle.gd), so the fight logic doesn't know it exists:
##  - top left: what's happening (the log line); top right: everyone's face in turn order
##  - over each enemy: a small tag with name, HP bar and HP number (a ghost chunk and "6 > 2" show
##    the damage you're aiming)
##  - bottom: the party's cards (room for four) and, on your turn, the command box; while an enemy
##    acts, that box shows what it's doing and the damage it expects to do
##  - inside ACTIONS / ITEMS: the band collapses to the acting member's card, the list of moves and
##    a panel with what the pick does: base power, what pushes it up or down, the total, the number.

const UI := preload("res://scripts/ui/night_ui.gd")
const BAND_Y := 430.0
const CARD_W := 172.0
const CARD_H := 160.0
const CMD := Rect2(774, BAND_Y, 236, CARD_H)
const LIST := Rect2(194, BAND_Y - 12, 300, CARD_H + 12)
const DETAIL := Rect2(502, BAND_Y - 12, 508, CARD_H + 12)
const ROWS := 4
## Icons in move lists: only the signature moves and every spell (plain moves stay text).
const MOVE_ICONS := {"ROCKET PUNCH": "punch", "PRAY": "pray", "LONGBOW": "bow", "RIZZ": "rizz", "FIREBOLT": "firebolt", "CRACKLE": "crackle", "GRAVITY WELL": "gravity_well"}
const CMD_ICONS := {"ACTIONS": "punch", "ITEMS": "items", "GUARD": "guard", "SPECIAL": "star"}

var bt: Node
var T: Dictionary = UI.PAL
## Lesson frames ask where things are: filled in while drawing. name -> Array[Rect2]
var spots: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1024, 600)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 900


func _process(_d: float) -> void:
	queue_redraw()


# ---------------------------------------------------------------- what's on screen

func _mode() -> String:
	if bt._choosing == "target":
		return "target"
	if bt._choosing == "menu" or (bt._menu_up and bt._choosing == ""):
		# (also while Coach talks between picks: the menu stays up under his lines)
		return "sub" if bt._can_back else "root"
	if bt._preview_on:
		return "preview"
	var cur: Dictionary = bt._current
	if not cur.is_empty() and cur.get("side", "") == "enemy":
		return "enemy"
	return "idle"


func _draw() -> void:
	spots.clear()
	if bt == null or not bt.visible or bt.get("_hud_hidden"):
		return
	var mode := _mode()
	_log_line()
	_turn_order()
	_tag_lift = _lay_out_tags()
	for e: Dictionary in bt.enemies:
		if not e["down"] and (e["node"] as Node2D).visible:
			_enemy_tag(e)
	# The party's HP sits over their heads too; the cards below keep STAMINA and MANA.
	for i in bt.party.size():
		var p: Dictionary = bt.party[i]
		if not p["down"] and (p["node"] as Node2D).visible:
			var r := _enemy_tag(p, 0.0, false, true)
			if i == 0:
				spots["hp_bar"] = [r.grow(3)]
	var cur: Dictionary = bt._current
	var now_id: String = cur.get("id", "") if cur.get("side", "") == "party" else ""
	match mode:
		"root":
			_band(now_id)
			_commands()
		"sub", "target", "preview":
			_collapsed(mode)
		"enemy":
			_band("")
			_enemy_box(cur)
		_:
			if bt._show_band:
				_band(now_id)
	if mode == "target":
		var a: Node2D = bt._arrow
		UI.hand(self, a.position.x, a.position.y)
	_frames()


## The lesson frames: a pulsing gold box around whatever Coach is talking about.
func _frames() -> void:
	var a := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 143.0)
	for name: String in bt._hud_frames:
		for r: Rect2 in spots.get(name, []):
			draw_rect(r.grow(3), Color(1, 0.85, 0.3, 0.08 * a))
			UI.ring(self, r.grow(4), Color(1, 0.85, 0.3, a), 3.0)


# ---------------------------------------------------------------- top

func _log_line() -> void:
	var s := String(bt._log.text)
	if s == "":
		return
	var fs: int = int(T["fs"]) + 2
	while fs > 16 and UI.width(T, s, fs) > 600.0:
		fs -= 2
	UI.text(self, T, 24, 20, s, fs)


## Faces in turn order, top right. The one acting is bigger and ringed in gold; who already went
## this round is greyed, the downed are crossed out.
func _turn_order() -> void:
	var order: Array = bt.order
	if order.size() < 2 or (bt.party.size() == 1 and bt.enemies.size() == 1):
		return
	var now: int = order.find(bt._current)
	var x := 1010.0
	var y := 16.0
	var right := x
	for k in range(order.size() - 1, -1, -1):
		var c: Dictionary = order[k]
		var big: bool = k == now
		var s := 44.0 if big else 32.0
		x -= s + 6
		var r := Rect2(x, y + (0.0 if big else 6.0), s, s)
		draw_rect(r.grow(2), Color("000000"))
		UI.portrait(self, T, c["id"], r, c["down"] or (now >= 0 and k < now))
		var col: Color = T["accent"] if big else (T["label"] if c["side"] == "party" else T["bad"])
		UI.ring(self, r.grow(2), col)
		if c["down"]:
			draw_line(r.position + Vector2(4, 4), r.end - Vector2(4, 4), T["bad"], 2.0)
			draw_line(Vector2(r.end.x - 4, r.position.y + 4), Vector2(r.position.x + 4, r.end.y - 4), T["bad"], 2.0)
		if big:
			UI.tri(self, r.get_center().x, r.end.y + 10, 6, T["accent"], false)
	var lw := UI.width(T, "TURN ORDER", T["small_fs"])
	UI.text(self, T, x - lw - 10, y + 12, "TURN ORDER", T["small_fs"], T["dim"])
	spots["badges"] = [Rect2(x - lw - 18, y - 6, right + 6 - (x - lw - 18), 66)]


# ---------------------------------------------------------------- enemies

## Also used for the party (party = true): their name in the party colour, and the red ring when an
## enemy is aiming at them. Returns the tag's rect.
## How far each tag is lifted (fighter dict -> px) so tags of fighters standing close together don't
## cover each other's name or HP number: each side is laid out on its own, front row first, and a tag
## that would overlap one already placed goes up until it clears it.
var _tag_lift := {}


func _tag_rect(e: Dictionary) -> Rect2:
	var node: Node2D = e["node"]
	var cx: float = node.position.x + bt._stage.position.x
	var top: float = e["top"] + (node.position.y - float(e["y"]))
	var num := "%d/%d" % [int(e["hp"]), int(e["max"])]
	var w := maxf(124.0, UI.width(T, String(e["name"]), T["small_fs"]) + UI.width(T, num + "  ", T["small_fs"]) + 34.0)
	return Rect2(cx - w / 2, top - 30, w, 40)


func _lay_out_tags() -> Dictionary:
	var lift := {}
	for side: Array in [bt.enemies, bt.party]:
		var shown := side.filter(func(f: Dictionary) -> bool: return not f["down"] and (f["node"] as Node2D).visible)
		shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _tag_rect(a).position.y > _tag_rect(b).position.y)
		var placed: Array[Rect2] = []
		for f: Dictionary in shown:
			var r := _tag_rect(f)
			var up := 0.0
			var moved := true
			while moved:
				moved = false
				for q: Rect2 in placed:
					var rr := Rect2(r.position - Vector2(0, up), r.size)
					if rr.grow(-1).intersects(q):
						up += rr.end.y - q.position.y + 4.0
						moved = true
			lift[f] = up
			placed.append(Rect2(r.position - Vector2(0, up), r.size))
	return lift


func _enemy_tag(e: Dictionary, ghost := 0.0, target := false, party := false) -> Rect2:
	var node: Node2D = e["node"]
	var cx: float = node.position.x + bt._stage.position.x   # follows the camera pans (the stage slides)
	var top: float = e["top"] + (node.position.y - float(e["y"])) - float(_tag_lift.get(e, 0.0))
	var aim := _aim_target()
	if is_same(aim, e):
		target = true
		ghost = float(_forecast(bt._aiming, e).get("dmg", 0)) if not bt._aiming.is_empty() else 0.0
	# HP as a number on the name row, right side: "6/8", or "6 > 2" in red while it's being aimed at
	var hp := int(e["hp"])
	var mx := int(e["max"])
	var num := "%d/%d" % [hp, mx]
	var num_col: Color = T["text"]
	if ghost > 0.0:
		num = "%d > %d" % [hp, maxi(0, hp - int(ghost))]
		num_col = Color(1, 0.42, 0.36)
	elif hp * 4 <= mx:
		num_col = Color(1, 0.42, 0.36)   # a quarter or less: the number goes red too
	elif hp * 2 <= mx:
		num_col = Color(1, 0.78, 0.35)
	var nw := UI.width(T, "%d/%d  " % [hp, mx], T["small_fs"])   # (room for "6 > 2" too, so aiming doesn't resize it)
	var w := maxf(124.0, UI.width(T, String(e["name"]), T["small_fs"]) + nw + 34.0)
	var r := Rect2(cx - w / 2, top - 30, w, 40)
	UI.panel(self, T, r, 0.92)
	if target:
		UI.ring(self, r.grow(-2), T["accent"])
	var ea: Dictionary = bt._enemy_aim
	if party and not ea.is_empty() and is_same(ea.get("t"), e):
		UI.ring(self, r.grow(-2), T["bad"])
	var name_col: Color = T["accent"] if target else (T["text"] if party else T["bad"])
	UI.text(self, T, r.position.x + 10, r.position.y + 4, e["name"], T["small_fs"], name_col)
	UI.text(self, T, r.position.x, r.position.y + 4, num, T["small_fs"], num_col, HORIZONTAL_ALIGNMENT_RIGHT, w - 10)
	UI.bar(self, T, Rect2(r.position.x + 10, r.position.y + 24, w - 20, 10), e["hp"], e["max"], T["hp"], ghost, true)
	var fx := _effect_icons(e)
	var ix := r.end.x - 4
	for f in fx:
		ix -= 22
		UI.icon(self, f, ix, r.position.y - 20, 16, 1.125)
	return r


# ---------------------------------------------------------------- the party band

func _band(now_id: String) -> void:
	var x := 14.0
	for i in 4:
		if i < bt.party.size():
			var c: Dictionary = bt.party[i]
			var now: bool = c["id"] == now_id
			_card(c, x, now, c["down"])
		elif i == bt.party.size() and _kirti_here():
			_kirti_card(x)
		else:
			_empty_card(x)
		x += CARD_W + 8


func _kirti_here() -> bool:
	return RPG.kirti_on() and bt.party.any(func(c: Dictionary) -> bool: return c["id"] == "joseph")


## KIRTINATOR's card (Joseph's cyborg, kirti_moves.gd): his portrait, ENERGY (what his moves spend) and his
## POWER battery, four rounded yellow blocks (one is burned to fill the ENERGY back up).
func _kirti_card(x: float) -> void:
	var y := BAND_Y
	var r := Rect2(x, y, CARD_W, CARD_H)
	UI.panel(self, T, r)
	var inner: float = T["inner"]
	UI.portrait(self, T, "kirtinator", Rect2(x + inner + 2, y + inner + 2, CARD_W - 2 * inner - 4, 62), false, true)
	var tx := x + inner + 6
	var ty := y + inner + 66
	UI.text(self, T, tx, ty, "KIRTINATOR", 0, Color(1.0, 0.62, 0.3))
	var gw := CARD_W - 2 * inner - 12
	UI.gauge(self, T, tx, ty + 30, gw, "EN", RPG.kirti_energy(), RPG.kirti_energy_max(), [Color("b4501e"), Color("ffb040")])
	spots["energy"] = [Rect2(tx - 4, ty + 24, gw + 8, 24)]
	UI.text(self, T, tx, ty + 48, "PWR", T["small_fs"], T["label"])
	var bx := tx + 46
	var bw := gw - 46 - 10
	var n := RPG.KIRTI_POWER
	var cw := floorf((bw - (n - 1) * 3) / n)
	for i in n:
		var cr := Rect2(bx + i * (cw + 3), ty + 54, cw, 14)
		var on := i < RPG.kirti_power()
		var fill := Color("f4d03f") if on else Color(0.16, 0.15, 0.2)
		# a rounded block: the corners cut by a pixel, a darker rim and a light top
		draw_rect(Rect2(cr.position.x + 2, cr.position.y, cr.size.x - 4, cr.size.y), Color("000000"))
		draw_rect(Rect2(cr.position.x, cr.position.y + 2, cr.size.x, cr.size.y - 4), Color("000000"))
		draw_rect(Rect2(cr.position.x + 2, cr.position.y + 2, cr.size.x - 4, cr.size.y - 4), fill)
		draw_rect(Rect2(cr.position.x + 1, cr.position.y + 3, cr.size.x - 2, cr.size.y - 6), fill)
		if on:
			draw_rect(Rect2(cr.position.x + 3, cr.position.y + 3, cr.size.x - 6, 2), Color(1, 1, 0.8, 0.7))
			draw_rect(Rect2(cr.position.x + 2, cr.end.y - 4, cr.size.x - 4, 2), Color("b8901a"))
	# the battery's cap
	draw_rect(Rect2(bx + n * (cw + 3) - 1, ty + 58, 4, 6), Color(0.55, 0.55, 0.6))
	spots["power"] = [Rect2(bx - 4, ty + 50, n * (cw + 3) + 8, 22)]


func _card(c: Dictionary, x: float, now: bool, dim: bool) -> void:
	var y := BAND_Y - (12.0 if now else 0.0)
	var r := Rect2(x, y, CARD_W, CARD_H + (12.0 if now else 0.0))
	UI.panel(self, T, r)
	if now:
		UI.ring(self, r.grow(-2), T["accent"])
	var aim := _aim_target()
	if not aim.is_empty() and is_same(aim, c):
		UI.ring(self, r.grow(4), T["accent"])
	var ea: Dictionary = bt._enemy_aim
	if not ea.is_empty() and is_same(ea.get("t"), c):
		UI.ring(self, r.grow(4), T["bad"])
		UI.tri(self, r.get_center().x, r.position.y - 10, 7, T["bad"])
	var inner: float = T["inner"]
	UI.portrait(self, T, c["id"], Rect2(x + inner + 2, y + inner + 2, CARD_W - 2 * inner - 4, 62), dim, true)
	var ex := x + CARD_W - inner - 4 - 20
	for e in _effect_icons(c):
		draw_rect(Rect2(ex - 2, y + inner + 4, 22, 22), Color(0, 0, 0, 0.75))
		UI.icon(self, e, ex, y + inner + 6, 16, 1.125)
		ex -= 24
	var tx := x + inner + 6
	var ty := y + inner + 66
	UI.text(self, T, tx, ty, c["name"], 0, T["accent"] if now else (T["dim"] if dim else T["text"]))
	var tag := "NOW" if now else ("DOWN" if c["down"] else "")
	if tag != "":
		UI.text(self, T, tx, ty, tag, T["small_fs"], T["accent"] if now else T["bad"], HORIZONTAL_ALIGNMENT_RIGHT, CARD_W - 2 * inner - 12)
	var gw := CARD_W - 2 * inner - 12
	# HP lives over their head now (_enemy_tag); the card keeps STAMINA and MANA.
	UI.gauge(self, T, tx, ty + 30, gw, "STA", c["stamina"], c["sta_max"], T["sta"])
	UI.gauge(self, T, tx, ty + 52, gw, "MANA", c["mana"], c["mana_max"], T["mana"])


func _empty_card(x: float) -> void:
	var r := Rect2(x, BAND_Y, CARD_W, CARD_H)
	UI.panel(self, T, r, 0.55)
	UI.text(self, T, r.position.x, r.get_center().y - 10, "- EMPTY -", T["small_fs"], T["dim"], HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


## Little icons for what's on someone: guarding, blessed, rizzed, pinned, -DEFENSE, SICK,
## Stunned, attack down (CRACKLE's rattle).
func _effect_icons(c: Dictionary) -> Array:
	var out := []
	if c.get("guard", false):
		out.append("guard")
	for e: Dictionary in c.get("effects", []):
		var k := String(e.get("kind", ""))
		if k == "prayer" and not out.has("halo"):
			out.append("halo")
		elif k == "rizz" and not out.has("rizz"):
			out.append("rizz")
		elif k == "pin" and not out.has("pin"):
			out.append("pin")
		elif k == "def_down" and not out.has("def_down"):
			out.append("def_down")
		elif k == "sick" and not out.has("sick"):
			out.append("sick")
	if c.get("stun", false) and not c.get("down", false):
		out.append("stun")
	if c.get("weak", false) and not c.get("down", false):
		out.append("atk_down")
	return out


# ---------------------------------------------------------------- your turn

func _commands() -> void:
	UI.panel(self, T, CMD)
	var opts: Array = bt._options
	var rects: Array = []
	# three rows, or four packed a little closer (SPECIAL under GUARD)
	var pitch := 44.0 if opts.size() <= 3 else 35.0
	for i in mini(opts.size(), 4):
		var o: Dictionary = opts[i]
		var rr := Rect2(CMD.position.x + 12, CMD.position.y + 12 + i * pitch, CMD.size.x - 24, pitch - 3.0)
		var selected: bool = i == bt._index
		if selected:
			UI.select(self, T, rr)
		var name := String(o["name"])
		var dy := (rr.size.y - 32.0) / 2.0
		_cmd_icon(String(CMD_ICONS.get(name, "")), rr.position.x + 10, rr.position.y + dy, o.has("blocked"))
		var col: Color = T["sel_text"] if selected else (T["dim"] if o.has("blocked") else T["text"])
		UI.head(self, T, rr.position.x + 54, rr.position.y + dy, name, col)
		spots["option:" + name] = [rr]
		rects.append(rr)
	# the hint under the box: what the hovered command does
	var cur: Dictionary = opts[bt._index] if bt._index < opts.size() else {}
	var hint := String(cur.get("blocked", ""))
	if hint != "":
		# wrapped to the box's width, on a dark plate just above it, so a long one stays on screen
		var hl := UI.lines(T, hint, CMD.size.x - 24, T["small_fs"])
		var plate := Rect2(CMD.position.x, CMD.position.y - 8 - (hl.size() * 20 + 20), CMD.size.x, hl.size() * 20 + 20)
		UI.panel(self, T, plate, 0.92)
		for i in hl.size():
			UI.text(self, T, plate.position.x + 12, plate.position.y + 9 + i * 20, hl[i], T["small_fs"], T["bad"])


## ITEMS is a little pile, a potion behind the banana, so it reads as "your stuff".
func _cmd_icon(name: String, x: float, y: float, dim := false) -> void:
	var m := Color(1, 1, 1, 0.45) if dim else Color.WHITE
	if name == "star":
		# SPECIAL: a gold five-point star, pixel-stepped
		var c := Vector2(x + 16, y + 17)
		var pts := PackedVector2Array()
		for k in 10:
			var r := 15.0 if k % 2 == 0 else 6.5
			var ang := -PI / 2.0 + k * PI / 5.0
			pts.append((c + Vector2(cos(ang), sin(ang)) * r).round())
		var outline := PackedVector2Array()
		for k in 10:
			var r := 17.0 if k % 2 == 0 else 8.0
			var ang := -PI / 2.0 + k * PI / 5.0
			outline.append((c + Vector2(cos(ang), sin(ang)) * r).round())
		draw_colored_polygon(outline, Color(0.12, 0.08, 0.02, m.a))
		draw_colored_polygon(pts, Color(1.0, 0.82, 0.25, m.a))
		return
	if name == "items":
		UI.icon(self, "potion", x + 12, y - 4, 16, 2.0, m)
		UI.icon(self, "banana", x - 6, y + 5, 16, 2.0, m)
	elif name != "":
		UI.icon(self, name, x, y, 16, 2.0, m)


## Inside a submenu (or picking a target): the acting member's card, the list, what the pick does.
func _collapsed(mode: String) -> void:
	var cur: Dictionary = bt._current
	if cur.get("side", "") == "party":
		_card(cur, 14, true, false)
	elif mode == "preview":
		var jo: Variant = bt._member("joseph")
		if jo != null:
			_card(jo, 14, true, false)
	var title := ""
	var opts: Array = []
	var index := 0
	var trail: Array = bt._menu_trail
	if mode == "target" and not trail.is_empty():
		var last: Dictionary = trail[-1]
		title = String(last["title"])
		opts = last["opts"]
		index = int(last["index"])
		trail = trail.slice(0, trail.size() - 1)
	elif mode == "preview":
		title = "ACTIONS"
		opts = [{"name": "PHYSICAL", "desc": "Hits, pokes, arrows. They cost STAMINA."},
			{"name": "MAGIC", "desc": "Spells. They cost MANA."}]
		index = 0 if bt._preview_kind == "physical" else 1
		trail = []
	else:
		title = String(bt._menu_title.text)
		opts = bt._options
		index = bt._index
	_list(trail, title, opts, index, mode)
	var o: Dictionary = opts[index] if index < opts.size() else {}
	_detail(o, mode)


func _list(trail: Array, title: String, opts: Array, index: int, mode: String) -> void:
	UI.panel(self, T, LIST)
	var inner: float = T["inner"]
	# the crumb: the menus that led here (the root, named after the member, is left out)
	var crumb := []
	for t: Dictionary in trail:
		if bool(t.get("root", false)) or String(t["title"]) == String(bt._current.get("name", "")):
			continue
		crumb.append(String(t["title"]))
	var x := LIST.position.x + inner + 8
	var y := LIST.position.y + inner + 2
	for t in crumb:
		x += UI.text(self, T, x, y, t + "  /  ", T["small_fs"], T["dim"])
	UI.text(self, T, x, y, title, T["small_fs"], T["label"])
	var first := clampi(index - (ROWS - 1), 0, maxi(0, opts.size() - ROWS))
	for i in range(first, mini(opts.size(), first + ROWS)):
		var o: Dictionary = opts[i]
		var rr := Rect2(LIST.position.x + 12, LIST.position.y + 34 + (i - first) * 33, LIST.size.x - 24, 31)
		var selected := i == index and mode != "preview"
		if selected:
			UI.select(self, T, rr)
		var blocked := o.has("blocked")
		var col: Color = T["sel_text"] if selected else (T["dim"] if blocked or mode == "target" else T["text"])
		var ic := _row_icon(o)
		if ic != "":
			UI.icon(self, ic, rr.position.x + 6, rr.position.y + 0, 16, 1.875, Color(1, 1, 1, 0.45) if blocked else Color.WHITE)
		UI.text(self, T, rr.position.x + 46, rr.position.y + 3, _short_name(String(o["name"])), 0, col)
		var cost := _cost(o)
		if cost != "":
			var cc: Color = T["sel_text"] if selected else (T["good"] if cost == "FREE" else T["label"])
			UI.text(self, T, rr.position.x, rr.position.y + 5, cost, T["small_fs"], cc, HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 8)
		spots["option:" + String(o["name"])] = [rr]
		if mode == "preview":
			spots[String(o["name"]).to_lower()] = [rr]
	if first > 0:
		UI.tri(self, LIST.end.x - 20, LIST.position.y + 22, 5, T["dim"], false)
	if first + ROWS < opts.size():
		UI.tri(self, LIST.end.x - 20, LIST.end.y - 10, 5, T["dim"])
	if bt._can_back or mode == "target":
		var bw := UI.width(T, "Q  BACK", T["small_fs"])
		var bx := LIST.end.x - inner - 10 - bw
		UI.text(self, T, bx, LIST.position.y + inner + 2, "Q  BACK", T["small_fs"], T["dim"])
		spots["back"] = [Rect2(bx - 6, LIST.position.y + inner, bw + 12, 24)]


## "SMALL HEALTH POTION  x3" -> the name; the count goes on the right.
func _short_name(n: String) -> String:
	var k := n.find("  x")
	return n.left(k) if k > 0 else n


func _row_icon(o: Dictionary) -> String:
	if o.has("item"):
		return String(RPG.stats["items"].get(o["item"], {}).get("icon", ""))
	var n := String(o.get("name", ""))
	if n.begins_with("PRAY FOR"):
		return "pray"
	if MOVE_ICONS.has(n):
		return String(MOVE_ICONS[n])
	if n == "PUNCH":
		return ""   # plain PUNCH stays blank (Martin); ROCKET PUNCH keeps its icon via MOVE_ICONS
	# a spell or Kirtinator move names its own icon (rpg_stats.json "icon", else its "id"):
	# SPRING BREAK, RISE FROM BONES, BLOOD PACT, VISOR LASER... (Martin: Spring Break had none)
	for k: String in ["icon", "id"]:
		var ic := String(o.get(k, ""))
		if ic != "" and ResourceLoader.exists("res://assets/icons/%s_16.png" % ic):
			return ic
	return ""


func _cost(o: Dictionary) -> String:
	var n := String(o.get("name", ""))
	var k := n.find("  x")
	if k > 0:
		return n.substr(k + 2).strip_edges()
	return bt._short_cost(o)


func _detail(o: Dictionary, mode: String) -> void:
	UI.panel(self, T, DETAIL)
	if o.is_empty():
		return
	var inner: float = T["inner"]
	var x := DETAIL.position.x + inner + 10
	var y := DETAIL.position.y + inner + 4
	var t := _aim_target()
	UI.head(self, T, x, y, _short_name(String(o["name"])))
	var sub := String(o.get("blocked", ""))
	var sub_col: Color = T["bad"]
	if sub == "":
		sub_col = T["label"]
		sub = _subtitle(o)
	if mode == "target" and not t.is_empty():
		sub = "ON " + String(t["name"])
		sub_col = T["accent"]
	UI.text(self, T, x, y + 28, sub, T["small_fs"], sub_col)
	spots["move_info"] = [Rect2(x - 6, y + 24, UI.width(T, sub, T["small_fs"]) + 12, 26)]
	var act: Dictionary = o.get("preview", {})
	if o.has("prayer") or (mode == "target" and bt._aiming.is_empty() and not act.has("power")):
		act = {}
	if mode == "target" and not bt._aiming.is_empty():
		act = bt._aiming
	var desc := String(o.get("desc", ""))
	if act.has("power") and bt._current.get("side", "") == "party":
		var pw := int(act["power"])
		desc = desc.replace(" %d BASE POWER." % pw, "").replace(" Power %d." % pw, "")
		# the description sits right of the name, as close as the name and the line under it allow
		# (so a long one gets the width it needs); a 4th line pushes the forecast down a little
		var col := _name_col(o)
		var dw := DETAIL.end.x - x - col - 12
		var dl := Array(UI.lines(T, desc, dw, T["small_fs"]))
		var four := dl.size() > 3
		UI.scroll_text(self, T, Rect2(x + col, y + 2, dw, 76 if four else 60), dl,
			T["small_fs"], T["text"], 19.0 if four else 20.0, _desc_age(o))
		_forecast_box(act, t if (not t.is_empty() and t["side"] == "enemy") else {}, four)
	else:
		# the biggest size it all fits in (a long one, like LECTURE, goes down to the small size)
		var dr := Rect2(x, y + 58, DETAIL.size.x - 2 * inner - 24, DETAIL.end.y - y - 66)
		var f := UI.fit(T, desc, dr.size.x, dr.size.y, [[0, 24.0], [T["small_fs"], 21.0], [16, 18.0]])
		UI.scroll_text(self, T, dr, Array(f["lines"]), int(f["fs"]), T["text"], float(f["lh"]), _desc_age(o))


## Where the description starts (from the name's x): past the move's name and whatever can show under
## it (its kind and cost, why it's blocked, "ON <the widest enemy>"), so it doesn't shift while aiming.
func _name_col(o: Dictionary) -> float:
	var w := UI.width(T, _short_name(String(o["name"])), 0, "head_font")
	w = maxf(w, UI.width(T, _subtitle(o), T["small_fs"]))
	w = maxf(w, UI.width(T, String(o.get("blocked", "")), T["small_fs"]))
	for f: Dictionary in bt.enemies:
		w = maxf(w, UI.width(T, "ON " + String(f["name"]), T["small_fs"]))
	return clampf(w + 24.0, 150.0, 250.0)


## Seconds the detail panel has shown this pick (its description scrolls when it's long).
var _desc_key := ""
var _desc_since := 0


func _desc_age(o: Dictionary) -> float:
	var k := String(o.get("name", ""))
	if k != _desc_key:
		_desc_key = k
		_desc_since = Time.get_ticks_msec()
	return (Time.get_ticks_msec() - _desc_since) / 1000.0


func _subtitle(o: Dictionary) -> String:
	var parts := []
	var kind := String(o.get("kind", ""))
	if kind in ["physical", "magic"]:
		parts.append(kind.to_upper())
		var c := bt._short_cost(o) as String
		if c != "":
			parts.append(c)
	elif o.has("item"):
		var b := String(RPG.stats["items"].get(o["item"], {}).get("battle", ""))
		parts.append("SUPPORT" if b == "support" else ("DAMAGE" if b == "damage" else "ITEM"))
	elif o.has("cost"):
		parts.append(String(o["cost"]))
	return "  -  ".join(parts)


## The forecast: base power, what pushes it up or down, everything multiplied, the number.
## compact: a 4-line description above it, so the box starts lower and its two rows sit closer.
func _forecast_box(act: Dictionary, t: Dictionary, compact := false) -> void:
	var inner: float = T["inner"]
	var x := DETAIL.position.x + inner + 6
	var ir := Rect2(x, DETAIL.position.y + 72, DETAIL.size.x - 2 * inner - 12, 92)
	if compact:
		ir = Rect2(x, DETAIL.position.y + 92, ir.size.x, 72)
	UI.inset(self, T, ir)
	spots["move_info"] = spots.get("move_info", []) + [ir]
	var f := _forecast(act, t)
	var cx := ir.position.x + 12
	var row1 := ir.position.y + (5.0 if compact else 8.0)
	cx += UI.text(self, T, cx, row1, str(int(act.get("power", 0))), 0, T["text"]) + 6
	cx += UI.text(self, T, cx, row1 + 2, "BASE", T["small_fs"], T["dim"]) + 14
	var row2 := ir.position.y + (36.0 if compact else 48.0)
	UI.text(self, T, ir.position.x + 12, row2 + 6, "TOTAL", T["small_fs"], T["dim"])
	var tw := UI.width(T, "TOTAL ", T["small_fs"]) + 6
	var m := float(f["mult"])
	var mx := ir.position.x + 12 + tw
	mx += UI.head(self, T, mx, row2 + 2, "x%.2f" % m, T["good"] if m >= 1.0 else T["bad"])
	var dmg_s := "%d DMG" % int(f["dmg"])
	UI.head(self, T, ir.position.x, row2 + 2, dmg_s, T["accent"], HORIZONTAL_ALIGNMENT_RIGHT, ir.size.x - 14)
	# the chips: along the top row, and what doesn't fit there carries on between TOTAL and the damage
	var row2_end := ir.end.x - 14 - UI.width(T, dmg_s, 0, "head_font") - 12
	var row := row1
	var end := ir.end.x - 8
	for ch: Array in f["chips"]:
		var w := _chip_w(ch)
		if cx + w > end and row == row1:
			row = row2
			cx = mx + 16
			end = row2_end
		if cx + w > end:
			break
		cx += _chip(cx, row, ch) + 6


## What the move would do: the chips, the total multiplier and the damage (on t, or before DEFENSE).
## A chip is [text, good, arrow, icon]. Colour says who it helps: green helps your hit, red hurts it.
## The arrow and the sign say which way it moves the damage (up = more). icon: the status effect
## behind it (the same icon the fighter wears: LECTURE's -DEFENSE, GUARD, a blessing...), or "";
## a chip with an icon drops the arrow (room for all four in the box; colour and sign still say it).
func _forecast(act: Dictionary, t: Dictionary) -> Dictionary:
	var c: Dictionary = bt._current
	if c.is_empty() or c.get("side", "") != "party" or not act.has("power"):
		return {}
	var n: Dictionary = bt._attack_numbers(c, act, t)
	var chips := []
	for line: String in n["lines"]:
		var l := line.strip_edges()
		if l.begins_with("+") or l.begins_with("-"):
			var sp := l.find(" ")
			var num := l.left(sp)
			var what := l.substr(sp + 1)
			what = what.get_slice(" (", 0)
			if what == "ATTACK" or what == "INTELLECT":
				var m := 1.0 + float(num.trim_suffix("%").to_int()) / 100.0
				chips.append(["%s x%.1f" % [what, m], true, "up" if m > 1.0 else "", ""])
			elif what == "THEIR DEFENSE":
				# "-8% THEIR DEFENSE" takes 8% off the hit. A cut below zero (LECTURE on a low-DEFENSE
				# enemy: 8% - 30% = -22%) means they take MORE: a green "DEF +22%", never "--22%".
				var cut := num.substr(1).trim_suffix("%").to_int()
				var ic := _fx_icon(t, "def_bonus")
				if cut < 0:
					chips.append(["DEF +%d%%" % -cut, true, "up", ic])
				else:
					chips.append(["DEF -%d%%" % cut, cut == 0, "down" if cut > 0 else "", ic])
			else:
				var up := l.begins_with("+")
				# a blessing's chip: its icon says it's a prayer, so just "STRENGTH +25%"
				chips.append(["%s %s" % [what.trim_prefix("PRAYER: "), num], up, "up" if up else "down", _fx_icon(c, "mult_bonus", what)])
		elif l.begins_with("x") and l.ends_with("SPRING BREAK"):
			chips.append(["SPRING BREAK %s" % l.get_slice(" ", 0), true, "up", "spring_break"])
		else:
			chips.append([l, true, "", ""])
	var dmg := int(n["dmg"])
	if not t.is_empty() and t.get("guard", false):
		chips.append(["GUARD x0.5", false, "down", "guard"])
		dmg = int(ceil(dmg * bt._guard_mult(t)))
	var power := maxf(1.0, float(act.get("power", 1)))
	return {"chips": chips, "dmg": dmg, "mult": dmg / power}


## The icon (as _effect_icons draws it on the fighter) of the effect on f that carries key, or "".
## label: only the effect with that label (a blessing's chip names it).
func _fx_icon(f: Dictionary, key: String, label := "") -> String:
	const ICONS := {"prayer": "halo", "rizz": "rizz", "pin": "pin", "def_down": "def_down", "sick": "sick",
		"spring_break": "spring_break"}
	for e: Dictionary in f.get("effects", []):
		if e.has(key) and (label == "" or String(e.get("label", "")) == label):
			var ic := String(ICONS.get(String(e.get("kind", "")), ""))
			if ic != "" and ResourceLoader.exists("res://assets/icons/%s_16.png" % ic):
				return ic
	return ""


const CHIP_ICON := 20.0


func _chip_w(ch: Array) -> float:
	return _chip_text_w(String(ch[0])) + 28 + (CHIP_ICON if String(ch[3]) != "" else 0.0) - (8.0 if not _chip_arrow(ch) else 0.0)


func _chip_arrow(ch: Array) -> bool:
	return String(ch[2]) != "" and String(ch[3]) == ""


func _chip(x: float, y: float, ch: Array) -> float:
	var c: Color = T["good"] if ch[1] else T["bad"]
	var w := _chip_w(ch) - 2
	var r := Rect2(x, y + 2, w, 26)
	draw_rect(r.grow(-2), Color(c.r, c.g, c.b, 0.16))
	UI.ring(self, r, Color(c.r, c.g, c.b, 0.7))
	var tx := x + 9
	if _chip_arrow(ch):
		UI.tri(self, x + 9, y + 15, 4, c, ch[2] == "down")
		tx = x + 17
	if String(ch[3]) != "":
		UI.icon(self, String(ch[3]), tx - 1, y + 6, 16, 1.125)
		tx += CHIP_ICON
	_chip_text(tx, y + 4, String(ch[0]), c)
	return w + 2


## The pixel font's "." vanishes at the chip size ("x1.4" read as "x14"), so chips draw their own:
## a 2x2 dot on the baseline, with the text's drop shadow.
const CHIP_DOT := 6.0


func _chip_text_w(s: String) -> float:
	var w := 0.0
	var parts := s.split(".")
	for p in parts:
		w += UI.width(T, p, T["small_fs"])
	return w + CHIP_DOT * (parts.size() - 1)


func _chip_text(x: float, y: float, s: String, c: Color) -> void:
	var fs: int = T["small_fs"]
	var base := y + UI.font(String(T["font"])).get_ascent(fs)
	var parts := s.split(".")
	for i in parts.size():
		x += UI.text(self, T, x, y, parts[i], fs, c)
		if i < parts.size() - 1:
			var dot := Rect2(x + 2, base - 2, 2, 2)
			var sh: Color = T["shadow"]
			if sh.a > 0.0:
				draw_rect(Rect2(dot.position + Vector2(2, 2), dot.size), sh)
			draw_rect(dot, c)
			x += CHIP_DOT


## Who the hand is on while picking a target, or {}.
func _aim_target() -> Dictionary:
	if bt._choosing != "target" or bt._targets.is_empty():
		return {}
	return bt._targets[clampi(bt._index, 0, bt._targets.size() - 1)]


# ---------------------------------------------------------------- enemy turn

## Where the command box sits on your turn: who's acting, the move, and what it should do.
func _enemy_box(e: Dictionary) -> void:
	UI.panel(self, T, CMD)
	var r := CMD
	UI.portrait(self, T, e["id"], Rect2(r.position.x + 14, r.position.y + 14, 64, 64))
	var words := String(e["name"]).split(" ", false, 1)
	UI.text(self, T, r.position.x + 90, r.position.y + 16, words[0], 0, T["bad"])
	if words.size() > 1:
		UI.text(self, T, r.position.x + 90, r.position.y + 40, words[1], 0, T["bad"])
	var ea: Dictionary = bt._enemy_aim
	if ea.is_empty():
		return
	var atk: Dictionary = ea["atk"]
	UI.text(self, T, r.position.x + 90, r.position.y + 62, String(atk["name"]), T["small_fs"], T["label"])
	var t: Dictionary = ea["t"]
	var ir := Rect2(r.position.x + 10, r.position.y + 88, r.size.x - 20, 60)
	UI.inset(self, T, ir)
	var power := maxf(1.0, float(atk.get("power", 1)))
	var m := float(ea["dmg"]) / power
	UI.text(self, T, ir.position.x + 10, ir.position.y + 8, "BASE", T["small_fs"], T["dim"])
	UI.text(self, T, ir.position.x + 10, ir.position.y + 26, str(int(atk.get("power", 0))), 0, T["text"])
	UI.text(self, T, ir.position.x + 64, ir.position.y + 8, "TOTAL", T["small_fs"], T["dim"])
	UI.text(self, T, ir.position.x + 64, ir.position.y + 26, "x%.2f" % m, 0, T["good"] if m >= 1.0 else T["bad"])
	UI.text(self, T, ir.position.x, ir.position.y + 8, "ON " + String(t["name"]), T["small_fs"], T["dim"], HORIZONTAL_ALIGNMENT_RIGHT, ir.size.x - 10)
	UI.head(self, T, ir.position.x, ir.position.y + 22, "%d DMG" % int(ea["dmg"]), T["accent"], HORIZONTAL_ALIGNMENT_RIGHT, ir.size.x - 10)
