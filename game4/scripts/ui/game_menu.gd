extends CanvasLayer
## The game menu, opened with TAB (or M / Esc) while walking around the GSSM (not in a fight or a
## scene). Two tabs:
## - PARTY: everyone in the party with their stat shape, level and XP bar, and a LEVEL UP note when
##   they have points to spend. U opens their page: big portrait, a bio that changes with the story
##   (RPG.bio), their moves, and the stat shape. With points to spend, W/S picks a stat, D puts a
##   point in, A takes it back out; the shape shows where it's going. U confirms, I backs out.
## - ITEMS: what's in the bag, with its icon, what it does and how many you have.
## A/D switches tabs, W/S moves, U opens, I/Esc/TAB goes back or closes.

signal closed
## Coach's walkthrough (sac_story.gd) listens to these.
signal picked(id: String)
signal upgrade_opened
signal leveled(id: String)

const STAT_CHART := preload("res://scripts/battle/stat_chart.gd")
const PARTY_COLOR := Color(0.35, 0.6, 1.0)
const ITEM_ICONS := "res://assets/items/"

var _tab := 0                  # 0 party, 1 items
var _page := ""                # "" = the tab's list, else a party member's id
var _index := 0
var _stat_index := 0
var _pending: Dictionary = {}
var _root: Control
var _body: Control

## Walkthrough mode (Coach after the spar): the story says what the player may do. "move" W/S,
## "open" a member with points, "upgrade" U on the member page, "spend" the points. Nothing else,
## no backing out and no closing. Outside it the menu works as always.
var tutorial := false
var allow: Array = []
var _upgrade_on := true        # in the walkthrough the points only open after U
var _hl := ""                  # "levelup", "moves", "upgrade": a blinking frame around it
var _hl_rects: Dictionary = {}


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.88)
	dim.size = Vector2(1024, 600)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_body)
	_redraw()


## A window in the menu body; its contents are drawn by fn(canvas, rect) when given.
func _win(r: Rect2, fn := Callable(), kind := Blue.WIN) -> Control:
	var w := Blue.window(_body, r, kind)
	if fn.is_valid():
		Blue.painter(w, fn.bind(r), Rect2(Vector2.ZERO, r.size))
	return w


## Text that pulses (by the name "Blink", see _process).
func _blink_text(parent: Node, x: float, y: float, s: String, col: Color, al := 0, w := 0.0) -> void:
	var p := Blue.painter(parent, func(ci: CanvasItem) -> void: Blue.text(ci, x, y, s, 20, col, al, w))
	p.name = "Blink"


func _stats_of(id: String, pending := {}) -> Dictionary:
	var out := {}
	for k: String in RPG.STATS:
		out[k] = RPG.stat(id, k, int(pending.get(k, 0)))
	return out


func _chart(parent: Node, at: Vector2, r: float, id: String, preview := false) -> void:
	var ch: Node2D = STAT_CHART.new()
	ch.blue = true
	ch.radius = r
	ch.position = at
	parent.add_child(ch)
	ch.show_for(_stats_of(id), Blue.PC.get(id, PARTY_COLOR), _stats_of(id, _pending) if preview and not _pending.is_empty() else {})


func _xp(ci: CanvasItem, x: float, y: float, w: float, id: String) -> void:
	var lo := RPG.xp_floor(id)
	var hi := RPG.xp_next(id)
	var xp := RPG.xp_of(id)
	Blue.text(ci, x, y, "XP", 20, Color(0.82, 0.7, 1))
	Blue.text(ci, x, y, "%d/%d" % [xp, hi] if hi > 0 else "MAX", 20, Blue.WHITE, 2, w)
	Blue.bar(ci, x, y + 19, w, clampf(float(xp - lo) / float(hi - lo), 0.0, 1.0) if hi > lo else 1.0, Blue.XP)


## HP, STAMINA and MANA, full / full (MANA as it is now: it only comes back with a rest).
func _pools(ci: CanvasItem, x: float, y: float, w: float, id: String, lh := 22) -> void:
	var rows := [["hp", "HP", Color(1, 0.5, 0.45)], ["stamina", "STA", Color(0.5, 0.95, 0.55)], ["mana", "MANA", Color(0.55, 0.7, 1)]]
	for i in rows.size():
		var k: String = rows[i][0]
		Blue.text(ci, x, y + i * lh, rows[i][1], 20, rows[i][2])
		var full := RPG.pool_of(id, k)
		var now := RPG.mana_now(id) if k == "mana" else full
		if RPG.locked(id, k):
			Blue.text(ci, x, y + i * lh, "LOCKED", 20, Blue.DIM, 2, w)
		else:
			Blue.text(ci, x, y + i * lh, "%d/%d" % [now, full], 20, Blue.WHITE, 2, w)


# ------------------------------------------------------------------ drawing

func _redraw() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_hl_rects.clear()
	if _page != "":
		_draw_member(_page)
	else:
		if _tab == 0:
			_draw_party()
		else:
			_draw_items()
		_draw_side()
	if _hl != "" and _hl_rects.has(_hl):
		_glow_frame(_hl_rects[_hl])
	elif _page != "" and RPG.points_of(_page) > 0 and _hl_rects.has("upgrade"):
		# points to spend: the cursor lives in the upgrade block, so it pulses
		_glow_frame(_hl_rects["upgrade"])


## The right-hand column of the lists: the tabs, what's in your pockets, the keys.
func _draw_side() -> void:
	_win(Rect2(792, 12, 218, 124), func(ci: CanvasItem, _r: Rect2) -> void:
		for i in 2:
			Blue.text(ci, 58, 20 + i * 40, ["PARTY", "ITEMS"][i], 30, Blue.GOLD if i == _tab else Blue.WHITE)
		Blue.hand(ci, 50, 32 + _tab * 40))
	_win(Rect2(792, 390, 218, 100), func(ci: CanvasItem, _r: Rect2) -> void:
		var rows := [["silver", "SILVER", RPG.silver], ["arrow", "ARROWS", int(RPG.items.get("Arrow", 0))],
			["banana", "BANANAS", int(RPG.items.get("Banana", 0))]]
		for k in rows.size():
			var t := Blue.tex(ITEM_ICONS + rows[k][0] + ".png")
			if t:
				ci.draw_texture_rect(t, Rect2(20, 14 + k * 24, 22, 22), false)
			Blue.text(ci, 50, 14 + k * 24, rows[k][1])
			Blue.text(ci, 0, 14 + k * 24, str(rows[k][2]), 20, Blue.WHITE, 2, 196))
	_win(Rect2(792, 482, 218, 110), func(ci: CanvasItem, _r: Rect2) -> void:
		var keys := ["W/S  MOVE", "U  OPEN", "A/D  TAB", "I / TAB  CLOSE"] if _tab == 0 else ["W/S  MOVE", "A/D  TAB", "I / TAB  CLOSE"]
		for k in keys.size():
			Blue.text(ci, 24, 12 + k * 21, keys[k], 20, Blue.DIM))


## A pulsing gold outline (its alpha is driven in _process, by the name "Glow").
func _glow_frame(r: Rect2) -> void:
	var f := Panel.new()
	f.position = r.position
	f.size = r.size
	var st := StyleBoxFlat.new()
	st.draw_center = false
	st.border_color = Blue.GOLD
	st.set_border_width_all(4)
	st.set_corner_radius_all(8)
	f.add_theme_stylebox_override("panel", st)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.name = "Glow"
	_body.add_child(f)


## The walkthrough's frame around part of the menu ("" for none).
func highlight(what: String) -> void:
	_hl = what
	_redraw()


## Walkthrough: the points screen opens only when the story lets it (after U).
func lock_upgrade() -> void:
	_upgrade_on = false
	_redraw()


func _party_ids() -> Array:
	return Game.PARTY.duplicate()


func _draw_party() -> void:
	var ids := _party_ids()
	var main := _win(Rect2(16, 24, 800, 556))
	for i in 4:
		var y := 18.0 + i * 132.0          # inside the window
		if i == _index:
			Blue.window(main, Rect2(12, y - 4, 776, 124), Blue.SEL)
		var id: String = ids[i] if i < ids.size() else ""
		var sel := i == _index
		Blue.painter(main, func(ci: CanvasItem) -> void:
			Blue.portrait(ci, id, 60, y + 6, 104)
			if id == "":
				Blue.text(ci, 188, y + 44, "EMPTY", 20, Color(1, 1, 1, 0.35))
				return
			var m: Dictionary = RPG.member(id)
			Blue.text(ci, 188, y, m["name"], 30, Blue.GOLD if sel else Blue.WHITE)
			Blue.text(ci, 188, y + 28, m.get("class", ""), 20, Blue.DIM)
			Blue.text(ci, 188, y + 50, "LV %d" % RPG.level_of(id), 20, Color(0.5, 0.9, 1))
			_xp(ci, 188, y + 74, 170, id)
			_pools(ci, 388, y + 14, 120, id)
			if sel:
				Blue.hand(ci, 54, y + 48),
			Rect2(Vector2.ZERO, Vector2(800, 556)))
		if id == "":
			continue
		if RPG.points_of(id) > 0:
			_blink_text(main, 388, y + 84, "LEVEL UP!  %d POINTS" % RPG.points_of(id), Blue.UP)
			if not _hl_rects.has("levelup"):
				_hl_rects["levelup"] = Rect2(main.position + Vector2(378, y + 78), Vector2(200, 34))
		_chart(main, Vector2(674, y + 58), 40.0, id)


func _move_cost(mv: Dictionary) -> Array:
	if int(mv.get("mana", 0)) > 0:
		return ["%d MANA" % int(mv["mana"]), Color(0.55, 0.7, 1)]
	if int(mv.get("stamina", 0)) > 0:
		return ["%d STA" % int(mv["stamina"]), Color(0.55, 0.95, 0.6)]
	if mv.get("arrows", false):
		return ["1 ARROW", Color(1, 0.8, 0.5)]
	return ["FREE", Blue.DIM]


func _draw_member(id: String) -> void:
	var m: Dictionary = RPG.member(id)
	var L := Rect2(16, 44, 300, 540)
	var M := Rect2(306, 24, 372, 560)
	var Z := Rect2(668, 44, 340, 540)
	# left: who they are
	_win(L, func(ci: CanvasItem, r: Rect2) -> void:
		Blue.portrait(ci, id, 34, 34, r.size.x - 68)
		var y := r.size.x - 22
		Blue.text(ci, 0, y, m["name"], 30, Blue.GOLD, 1, r.size.x)
		y += 34
		Blue.text(ci, 0, y, "LV %d   %s" % [RPG.level_of(id), m.get("class", "")], 20, Blue.DIM, 1, r.size.x)
		_xp(ci, 28, y + 24, r.size.x - 56, id)
		Blue.para(ci, 28, y + 62, RPG.bio(id), r.size.x - 50, 20, Blue.WHITE, 19, 8))
	# right: the stat shape and the points
	var pts := RPG.points_of(id)
	var used := 0
	for k in _pending:
		used += int(_pending[k])
	var can := pts > 0 and _upgrade_on
	var z := _win(Z)
	_hl_rects["upgrade"] = Rect2(Z.position - Vector2(6, 6), Z.size + Vector2(12, 12))
	_chart(z, Vector2(Z.size.x / 2.0, 132), 80.0, id, true)
	if can:
		Blue.window(z, Rect2(14, 252 + _stat_index * 27 - 1, Z.size.x - 28, 26), Blue.SEL)
	Blue.window(z, Rect2(20, 424, Z.size.x - 40, 92), Blue.INSET)
	Blue.painter(z, func(ci: CanvasItem) -> void:
		for i: int in RPG.STATS.size():
			var k: String = RPG.STATS[i]
			var yy := 252 + i * 27
			var on := can and i == _stat_index
			var add := int(_pending.get(k, 0))
			var now := RPG.stat(id, k)
			Blue.text(ci, 44, yy, RPG.STAT_NAMES[k], 20, Blue.GOLD if on else Blue.WHITE)
			if RPG.locked(id, k):
				Blue.text(ci, 44, yy, "LOCKED", 20, Blue.DIM, 2, Z.size.x - 72)
				continue
			if add > 0:
				Blue.text(ci, 44, yy, "%d > %d" % [now, now + add], 20, Blue.UP, 2, Z.size.x - 160)
				Blue.text(ci, 44, yy, RPG.stat_text(k, now + add), 20, Blue.UP, 2, Z.size.x - 72)
			else:
				Blue.text(ci, 44, yy, "%d" % now, 20, Blue.WHITE, 2, Z.size.x - 160)
				Blue.text(ci, 44, yy, "MAX" if now >= RPG.MAX_POINTS else RPG.stat_text(k, now), 20, Blue.DIM, 2, Z.size.x - 72)
			if on:
				Blue.hand(ci, 38, yy + 8)
		if pts > 0 and not _upgrade_on:
			Blue.text(ci, 0, 492, "U  UPGRADE", 20, Blue.DIM, 1, Z.size.x)
		elif pts > 0:
			Blue.text(ci, 0, 432, "POINTS LEFT: %d" % (pts - used), 20, Blue.UP, 1, Z.size.x)
			Blue.text(ci, 0, 458, "W/S STAT   D ADD   A REMOVE", 20, Blue.DIM, 1, Z.size.x)
			Blue.text(ci, 0, 482, "U LEVEL UP" + ("" if tutorial else "    I BACK OUT"), 20, Blue.DIM, 1, Z.size.x)
		else:
			Blue.text(ci, 0, 436, "NO POINTS TO SPEND", 20, Blue.WHITE, 1, Z.size.x)
			Blue.text(ci, 0, 460, "LEVEL UP TO GET MORE", 20, Blue.DIM, 1, Z.size.x)
			Blue.text(ci, 0, 484, "I: BACK", 20, Blue.DIM, 1, Z.size.x),
		Rect2(Vector2.ZERO, Z.size))
	if pts > 0 and not _upgrade_on:
		_blink_text(z, 0, 446, "LEVEL UP!  %d POINTS" % pts, Blue.UP, 1, Z.size.x)
	var st := Blue.window(z, Rect2(20, -14, Blue.width("STATS") + 28, 30), Blue.TAB)
	Blue.painter(st, func(ci: CanvasItem) -> void: Blue.text(ci, 14, 4, "STATS", 20, Blue.GOLD))
	# middle, on top: the moves
	var mid := _win(M)
	_hl_rects["moves"] = Rect2(M.position - Vector2(6, 6), M.size + Vector2(12, 12))
	var y := 34.0
	for kind in ["physical", "magic"]:
		var list: Array = []
		for mv: Dictionary in m["moves"]:
			if mv.get("kind", "physical") == kind:
				list.append(mv)
		if list.is_empty():
			continue
		var hy := y
		Blue.painter(mid, func(ci: CanvasItem) -> void: Blue.text(ci, 28, hy - 2, kind.to_upper(), 20, Blue.GOLD))
		y += 24
		for mv: Dictionary in list:
			var ds: String = String(mv.get("desc", "")).replace(" Power %d." % int(mv.get("power", 0)), "").replace(" %d BASE POWER." % int(mv.get("power", 0)), "")
			var lines := Blue.wrap_lines(ds, M.size.x - 72)
			var h := 32 + lines.size() * 18 + (22 if mv.has("power") else 0) + 6
			var by := y
			Blue.window(mid, Rect2(20, by, M.size.x - 40, h), Blue.INSET)
			var cost := _move_cost(mv)
			Blue.painter(mid, func(ci: CanvasItem) -> void:
				Blue.text(ci, 32, by + 6, mv["name"], 20, Blue.GOLD)
				Blue.text(ci, 20, by + 6, cost[0], 20, cost[1], 2, M.size.x - 52)
				var yy := by + 28
				if mv.has("power"):
					Blue.text(ci, 32, yy, "%d BASE POWER" % int(mv["power"]), 20)
					yy += 20
				Blue.para(ci, 32, yy, ds, M.size.x - 72, 20, Color(0.82, 0.84, 0.92), 18),
				Rect2(Vector2.ZERO, M.size))
			y += h + 6
		y += 8
	var mt := Blue.window(mid, Rect2(20, -10, Blue.width("MOVES") + 28, 30), Blue.TAB)
	Blue.painter(mt, func(ci: CanvasItem) -> void: Blue.text(ci, 14, 4, "MOVES", 20, Blue.GOLD))


func _item_list() -> Array:
	var out: Array = []
	for item: String in RPG.items:
		out.append(item)
	return out


const ITEM_ROWS := 12

func _draw_items() -> void:
	var items := _item_list()
	var main := _win(Rect2(16, 24, 800, 556))
	if items.is_empty():
		Blue.painter(main, func(ci: CanvasItem) -> void:
			Blue.text(ci, 60, 30, "THE BAG IS EMPTY.", 20, Blue.DIM))
		return
	var cur := clampi(_index, 0, items.size() - 1)
	var first := clampi(cur - ITEM_ROWS / 2, 0, maxi(0, items.size() - ITEM_ROWS))
	Blue.window(main, Rect2(18, 24 + (cur - first) * 42 - 4, 336, 40), Blue.SEL)
	Blue.window(main, Rect2(372, 18, 404, 520), Blue.INSET)
	var item: String = items[cur]
	var info: Dictionary = RPG.stats["items"].get(item, {})
	Blue.painter(main, func(ci: CanvasItem) -> void:
		for row in mini(ITEM_ROWS, items.size() - first):
			var i := first + row
			var it: String = items[i]
			var y := 24 + row * 42
			var ic := _icon(RPG.stats["items"].get(it, {}))
			if ic:
				ci.draw_texture_rect(ic, Rect2(64, y, 32, 32), false)
			var nm := it.to_upper()
			while Blue.width(nm) > 210 and nm.length() > 4:
				nm = nm.left(nm.length() - 2) + "."
			Blue.text(ci, 106, y + 6, nm, 20, Blue.GOLD if i == cur else Blue.WHITE)
			Blue.text(ci, 0, y + 6, "x%d" % int(RPG.items[it]), 20, Blue.WHITE, 2, 340)
			if i == cur:
				Blue.hand(ci, 58, y + 16)
		if first > 0:
			Blue.tri(ci, 180, 8, true, Blue.DIM)
		if first + ITEM_ROWS < items.size():
			Blue.tri(ci, 180, 534, false, Blue.DIM)
		# the picked item, big
		var x := 372.0
		ci.draw_rect(Rect2(x + 20, 38, 136, 136), Color(0, 0, 0, 0.35))
		var big := _icon(info)
		if big:
			ci.draw_texture_rect(big, Rect2(x + 24, 42, 128, 128), false)
		var y := Blue.para(ci, x + 172, 44, item.to_upper(), 220, 30, Blue.GOLD, 26, 3) + 6
		var tag := "NOT FOR FIGHTS"
		var tc := Blue.DIM
		match info.get("battle", ""):
			"support":
				tag = "BATTLE ITEM: SUPPORT"
				tc = Blue.UP
			"damage":
				tag = "BATTLE ITEM: DAMAGE"
				tc = Blue.DOWN
			_:
				if info.get("key", false):
					tag = "KEY ITEM"
					tc = Blue.GOLD
				elif info.get("arrow", false):
					tag = "AMMO: BEN'S LONGBOW"
					tc = Color(1, 0.8, 0.5)
		Blue.text(ci, x + 172, y, tag, 20, tc)
		Blue.text(ci, x + 172, y + 22, "YOU HAVE %d" % int(RPG.items[item]), 20, Blue.WHITE)
		ci.draw_rect(Rect2(x + 20, 192, 370, 2), Color(Blue.FRAME, 0.35))
		Blue.para(ci, x + 22, 206, info.get("desc", ""), 366, 20, Blue.WHITE, 20, 15),
		Rect2(Vector2.ZERO, Vector2(800, 556)))


func _icon(info: Dictionary) -> Texture2D:
	return Blue.tex(ITEM_ICONS + str(info.get("icon", "")) + ".png")


# ------------------------------------------------------------------ input

func _process(_delta: float) -> void:
	var a := 0.55 + 0.45 * sin(Time.get_ticks_msec() / 150.0)
	for n in _body.find_children("Blink", "", true, false) + _body.find_children("Glow", "", true, false):
		(n as CanvasItem).modulate.a = a
	if tutorial and allow.is_empty():
		return
	if _just(&"move_up") or _just(&"ui_up"):
		_move(-1)
	elif _just(&"crouch") or _just(&"ui_down"):
		_move(1)
	elif _just(&"move_left") or _just(&"ui_left"):
		_side(-1)
	elif _just(&"move_right") or _just(&"ui_right"):
		_side(1)
	elif _just(&"confirm") or _just(&"interact") or _just(&"ui_accept"):
		_ok()
	elif _just(&"special") or _just(&"ui_cancel"):
		_back()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_TAB, KEY_M]:
		get_viewport().set_input_as_handled()
		if not tutorial:
			_back(true)


func _move(d: int) -> void:
	if tutorial and not ("move" in allow or ("spend" in allow and _page != "")):
		return
	Game.play_select()
	if _page != "":
		_stat_index = wrapi(_stat_index + d, 0, RPG.STATS.size())
	elif _tab == 0:
		_index = wrapi(_index + d, 0, _party_ids().size())
	else:
		_index = wrapi(_index + d, 0, maxi(1, _item_list().size()))
	_redraw()


func _side(d: int) -> void:
	if _page != "":
		if RPG.points_of(_page) <= 0 or not _upgrade_on:
			return
		var k: String = RPG.STATS[_stat_index]
		var used := 0
		for s in _pending:
			used += int(_pending[s])
		if d > 0 and used < RPG.points_of(_page) and RPG.stat(_page, k) + int(_pending.get(k, 0)) < RPG.MAX_POINTS and not RPG.locked(_page, k):
			_pending[k] = int(_pending.get(k, 0)) + 1
		elif d < 0 and int(_pending.get(k, 0)) > 0:
			_pending[k] = int(_pending[k]) - 1
			if _pending[k] == 0:
				_pending.erase(k)
		Game.play_select()
		_redraw()
		return
	if tutorial:
		return
	_tab = wrapi(_tab + d, 0, 2)
	_index = 0
	Game.play_select()
	_redraw()


func _ok() -> void:
	if _page != "":
		if not _upgrade_on:
			if "upgrade" in allow:
				_upgrade_on = true
				_stat_index = 0
				Game.play_select()
				_redraw()
				upgrade_opened.emit()
			return
		if not _pending.is_empty():
			RPG.spend(_page, _pending)
			Game.log_beat("menu: %s spent %s" % [_page, _pending])
			_pending = {}
			Game.play_select()
			_redraw()
			leveled.emit(_page)
		return
	if tutorial and not ("open" in allow and _index < _party_ids().size() and RPG.points_of(_party_ids()[_index]) > 0):
		return
	if _tab == 0 and _index < _party_ids().size():
		_page = _party_ids()[_index]
		_pending = {}
		_stat_index = 0
		Game.play_select()
		_redraw()
		picked.emit(_page)


func _back(close_all := false) -> void:
	if tutorial:
		return
	Game.play_select()
	if _page != "" and not close_all:
		_page = ""
		_pending = {}            # backing out drops points that weren't confirmed
		_redraw()
		return
	closed.emit()
	queue_free()


func _just(action: StringName) -> bool:
	return Input.is_action_just_pressed(action)
