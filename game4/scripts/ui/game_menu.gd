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

const PORTRAIT_BOX := preload("res://scripts/ui/portrait_box.gd")
const STAT_CHART := preload("res://scripts/battle/stat_chart.gd")
const PARTY_COLOR := Color(0.35, 0.6, 1.0)
const GOLD := Color(1, 0.85, 0.3)
const TEXT := Color(0.9, 0.88, 0.8)
const DIM := Color(0.6, 0.58, 0.54)
const ITEM_ICONS := "res://assets/items/"

var _tab := 0                  # 0 party, 1 items
var _page := ""                # "" = the tab's list, else a party member's id
var _index := 0
var _stat_index := 0
var _pending: Dictionary = {}
var _root: Control
var _tab_labels: Array[Label] = []
var _body: Control
var _font: Font = preload("res://assets/fonts/PressStart2P-Regular.ttf")

## Walkthrough mode (Coach after the spar): the story says what the player may do. "move" W/S,
## "open" a member with points, "upgrade" U on the member page, "spend" the points. Nothing else,
## no backing out and no closing. Outside it the menu works as always.
var tutorial := false
var allow: Array = []
var _upgrade_on := true        # in the walkthrough the points only open after U
var _hl := ""                  # "levelup", "moves", "upgrade": a blinking frame around it
var _hl_rects: Dictionary = {}
var _mid_panel: Panel
var _right_panel: Panel


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.size = Vector2(1024, 600)
	_root.add_child(dim)
	var frame := Panel.new()
	frame.position = Vector2(20, 18)
	frame.size = Vector2(984, 564)
	frame.add_theme_stylebox_override("panel", _style(Color(0.85, 0.82, 0.72), Color(0.07, 0.05, 0.11, 0.97)))
	_root.add_child(frame)
	for i in 2:
		var l := _label(_root, Vector2(44 + i * 160, 30), Vector2(150, 24), 14)
		l.text = ["PARTY", "ITEMS"][i]
		_tab_labels.append(l)
	var hint := _label(_root, Vector2(380, 34), Vector2(610, 18), 9)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_color_override("font_color", DIM)
	hint.text = "A/D TAB   W/S MOVE   U OPEN   I/TAB CLOSE"
	hint.name = "Hint"
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_body)
	_redraw()


func _style(border: Color, bg := Color(0.1, 0.08, 0.15, 0.95)) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(4)
	return st


func _label(parent: Node, pos: Vector2, size: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", TEXT)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _panel(pos: Vector2, size: Vector2, border: Color) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.add_theme_stylebox_override("panel", _style(border))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(p)
	return p


func _xp_bar(parent: Control, pos: Vector2, w: float, id: String) -> void:
	var lo := RPG.xp_floor(id)
	var hi := RPG.xp_next(id)
	var xp := RPG.xp_of(id)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.85)
	back.position = pos
	back.size = Vector2(w, 10)
	parent.add_child(back)
	var fill := ColorRect.new()
	fill.color = Color(0.75, 0.55, 1.0)
	fill.position = pos + Vector2(1, 1)
	fill.size = Vector2((w - 2) * (clampf(float(xp - lo) / float(hi - lo), 0.0, 1.0) if hi > lo else 1.0), 8)
	parent.add_child(fill)
	var t := _label(parent, pos + Vector2(0, 14), Vector2(w, 12), 8)
	t.text = "XP %d / %d" % [xp, hi] if hi > 0 else "XP %d  (MAX LEVEL)" % xp
	t.add_theme_color_override("font_color", DIM)


func _stats_of(id: String, pending := {}) -> Dictionary:
	var out := {}
	for k: String in RPG.STATS:
		out[k] = RPG.stat(id, k, int(pending.get(k, 0)))
	return out


func _chart(parent: Node, at: Vector2, r: float, id: String, fs: int, preview := false) -> void:
	var ch: Node2D = STAT_CHART.new()
	ch.radius = r
	ch.font_size = fs
	ch.position = at
	parent.add_child(ch)
	var now := _stats_of(id)
	ch.show_for(now, PARTY_COLOR, _stats_of(id, _pending) if preview and not _pending.is_empty() else {})


# ------------------------------------------------------------------ drawing

func _redraw() -> void:
	for c in _body.get_children():
		c.queue_free()
	_hl_rects.clear()
	for i in _tab_labels.size():
		_tab_labels[i].add_theme_color_override("font_color", GOLD if i == _tab else DIM)
		_tab_labels[i].text = ("> " if i == _tab else "  ") + ["PARTY", "ITEMS"][i]
	if _page != "":
		_draw_member(_page)
	elif _tab == 0:
		_draw_party()
	else:
		_draw_items()
	if _hl != "" and _hl_rects.has(_hl):
		_glow_frame(_hl_rects[_hl])
	elif _page != "" and RPG.points_of(_page) > 0 and _hl_rects.has("upgrade"):
		# points to spend: the cursor lives in the upgrade block, so it pulses
		_glow_frame(_hl_rects["upgrade"])


## A pulsing gold outline (its alpha is driven in _process, by the name "Glow").
func _glow_frame(r: Rect2) -> void:
	var f := Panel.new()
	f.position = r.position
	f.size = r.size
	var st := StyleBoxFlat.new()
	st.draw_center = false
	st.border_color = GOLD
	st.set_border_width_all(4)
	st.set_corner_radius_all(6)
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
	for i in 4:
		var y := 64.0 + i * 126.0
		var selected := i == _index
		var p := _panel(Vector2(36, y), Vector2(952, 118), GOLD if selected else Color(0.35, 0.35, 0.42))
		var pb: Control = PORTRAIT_BOX.new()
		pb.position = Vector2(8, 8)
		pb.size = Vector2(102, 102)
		p.add_child(pb)
		if i >= ids.size():
			pb.set_who("")
			var e := _label(p, Vector2(126, 46), Vector2(300, 20), 12)
			e.text = "EMPTY"
			e.add_theme_color_override("font_color", DIM)
			continue
		var id: String = ids[i]
		pb.set_who(id)
		var m: Dictionary = RPG.member(id)
		var nm := _label(p, Vector2(126, 12), Vector2(400, 20), 14)
		nm.text = "%s    LV %d" % [m["name"], RPG.level_of(id)]
		nm.add_theme_color_override("font_color", GOLD if selected else TEXT)
		var cl := _label(p, Vector2(126, 36), Vector2(400, 14), 9)
		cl.text = m.get("class", "").to_upper()
		cl.add_theme_color_override("font_color", DIM)
		_xp_bar(p, Vector2(126, 60), 320, id)
		if RPG.points_of(id) > 0:
			var lu := _label(p, Vector2(126, 92), Vector2(420, 16), 10)
			lu.text = "LEVEL UP!  %d POINTS TO SPEND  (U)" % RPG.points_of(id)
			lu.add_theme_color_override("font_color", Color(0.4, 1, 0.5))
			lu.name = "Blink"
			if not _hl_rects.has("levelup"):
				_hl_rects["levelup"] = Rect2(p.position + lu.position - Vector2(8, 6), Vector2(400, 28))
		_chart(p, Vector2(800, 59), 38.0, id, 7)


func _draw_member(id: String) -> void:
	var m: Dictionary = RPG.member(id)
	var left := _panel(Vector2(36, 64), Vector2(300, 504), PARTY_COLOR)
	var pb: Control = PORTRAIT_BOX.new()
	pb.position = Vector2(20, 14)
	pb.size = Vector2(260, 260)
	pb.set_who(id)
	left.add_child(pb)
	var nm := _label(left, Vector2(20, 282), Vector2(260, 20), 15)
	nm.text = m["name"]
	nm.add_theme_color_override("font_color", GOLD)
	var cl := _label(left, Vector2(20, 306), Vector2(260, 14), 9)
	cl.text = "%s    LV %d" % [m.get("class", "").to_upper(), RPG.level_of(id)]
	cl.add_theme_color_override("font_color", DIM)
	_xp_bar(left, Vector2(20, 326), 260, id)
	var bio := _label(left, Vector2(20, 362), Vector2(260, 136), 9)
	bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bio.add_theme_constant_override("line_spacing", 4)
	bio.text = RPG.bio(id)

	var mid := _panel(Vector2(344, 64), Vector2(300, 504), Color(0.85, 0.82, 0.72))
	_hl_rects["moves"] = Rect2(mid.position - Vector2(6, 6), mid.size + Vector2(12, 12))
	var y := 14.0
	for kind in ["physical", "magic"]:
		var h := _label(mid, Vector2(16, y), Vector2(270, 16), 11)
		h.text = kind.to_upper()
		h.add_theme_color_override("font_color", GOLD)
		y += 22.0
		for mv: Dictionary in m["moves"]:
			if mv.get("kind", "physical") != kind:
				continue
			var cost := ""
			if int(mv.get("mana", 0)) > 0:
				cost = "%d MP" % int(mv["mana"])
			elif int(mv.get("stamina", 0)) > 0:
				cost = "%d STA" % int(mv["stamina"])
			elif mv.get("arrows", false):
				cost = "1 ARROW"
			# Each move gets its own outlined box.
			var lines := ceilf(float(mv.get("desc", "").length()) / 36.0)
			var bh := 26.0 + 11.0 * lines
			var box := Panel.new()
			box.position = Vector2(10, y)
			box.size = Vector2(280, bh)
			box.add_theme_stylebox_override("panel", _style(Color(0.55, 0.52, 0.45), Color(0.15, 0.13, 0.21, 1.0)))
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mid.add_child(box)
			var n := _label(box, Vector2(8, 5), Vector2(264, 14), 9)
			n.text = mv["name"] + ("   " + cost if cost != "" else "")
			var d := _label(box, Vector2(10, 20), Vector2(262, bh - 22), 7)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			d.text = mv.get("desc", "")
			d.add_theme_color_override("font_color", DIM)
			y += bh + 6.0
		y += 10.0

	var right := _panel(Vector2(652, 64), Vector2(336, 504), PARTY_COLOR)
	_hl_rects["upgrade"] = Rect2(right.position - Vector2(6, 6), right.size + Vector2(12, 12))
	_chart(right, Vector2(168, 150), 92.0, id, 9, true)
	var pts := RPG.points_of(id)
	var used := 0
	for k in _pending:
		used += int(_pending[k])
	for i in RPG.STATS.size():
		var k: String = RPG.STATS[i]
		var row := _label(right, Vector2(14, 284 + i * 22), Vector2(316, 16), 9)
		var add := int(_pending.get(k, 0))
		var now := RPG.stat(id, k)
		# points, then what they come to (8 HP, x1.3, 8%)
		var cur := pts > 0 and _upgrade_on and i == _stat_index
		row.text = ("> " if cur else "  ") + "%-9s%3d %-6s" % [RPG.STAT_NAMES[k], now, RPG.stat_text(k, now)]
		if RPG.locked(id, k):
			row.text = ("> " if cur else "  ") + "%-9s  - LOCKED" % RPG.STAT_NAMES[k]
		elif add > 0:
			row.text += " >%d %s" % [RPG.stat(id, k, add), RPG.stat_text(k, RPG.stat(id, k, add))]
		elif now >= RPG.MAX_POINTS:
			row.text += " MAX"
		row.add_theme_color_override("font_color", GOLD if cur else (Color(0.4, 1, 0.5) if add > 0 else TEXT))
	var foot := _label(right, Vector2(20, 422), Vector2(300, 70), 9)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if pts > 0 and not _upgrade_on:
		foot.text = "LEVEL UP!  %d POINTS\nU  UPGRADE" % pts
		foot.add_theme_color_override("font_color", Color(0.4, 1, 0.5))
		foot.name = "Blink"
	elif pts > 0:
		foot.text = "POINTS LEFT: %d\nW/S STAT   D ADD   A REMOVE\nU LEVEL UP" % (pts - used) + ("" if tutorial else "   I BACK OUT")
		foot.add_theme_color_override("font_color", Color(0.4, 1, 0.5))
	else:
		foot.text = "No points to spend.\nLevel up to get more.\nI: BACK"
		foot.add_theme_color_override("font_color", DIM)


func _item_list() -> Array:
	var out: Array = []
	for item: String in RPG.items:
		out.append(item)
	return out


func _draw_items() -> void:
	var items := _item_list()
	var left := _panel(Vector2(36, 64), Vector2(420, 504), Color(0.85, 0.82, 0.72))
	if items.is_empty():
		var e := _label(left, Vector2(20, 20), Vector2(380, 20), 11)
		e.text = "THE BAG IS EMPTY."
		e.add_theme_color_override("font_color", DIM)
	for i in items.size():
		var item: String = items[i]
		var info: Dictionary = RPG.stats["items"].get(item, {})
		var y := 14.0 + i * 44.0
		var ic := TextureRect.new()
		ic.texture = _icon(info)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.position = Vector2(16, y)
		ic.size = Vector2(32, 32)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		left.add_child(ic)
		var n := _label(left, Vector2(60, y + 8), Vector2(340, 18), 11)
		n.text = ("> " if i == _index else "") + "%s   x%d" % [item.to_upper(), int(RPG.items[item])]
		n.add_theme_color_override("font_color", GOLD if i == _index else TEXT)
	var right := _panel(Vector2(464, 64), Vector2(524, 504), Color(0.85, 0.82, 0.72))
	if items.is_empty():
		return
	var item: String = items[clampi(_index, 0, items.size() - 1)]
	var info: Dictionary = RPG.stats["items"].get(item, {})
	var big := TextureRect.new()
	big.texture = _icon(info)
	big.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	big.position = Vector2(24, 24)
	big.size = Vector2(128, 128)
	big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	right.add_child(big)
	var n := _label(right, Vector2(172, 30), Vector2(330, 22), 15)
	n.text = item.to_upper()
	n.add_theme_color_override("font_color", GOLD)
	var tag := _label(right, Vector2(172, 64), Vector2(330, 16), 10)
	match info.get("battle", ""):
		"support":
			tag.text = "BATTLE ITEM: SUPPORT"
			tag.add_theme_color_override("font_color", Color(0.4, 1, 0.5))
		"damage":
			tag.text = "BATTLE ITEM: DAMAGE"
			tag.add_theme_color_override("font_color", Color(1, 0.45, 0.4))
		_:
			tag.text = "KEY ITEM" if info.get("key", false) else ("AMMO: BEN'S LONGBOW" if info.get("arrow", false) else "NOT FOR FIGHTS")
			tag.add_theme_color_override("font_color", DIM)
	var have := _label(right, Vector2(172, 92), Vector2(330, 16), 10)
	have.text = "YOU HAVE %d" % int(RPG.items[item])
	var d := _label(right, Vector2(24, 176), Vector2(476, 300), 11)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_constant_override("line_spacing", 6)
	d.text = info.get("desc", "")


func _icon(info: Dictionary) -> Texture2D:
	var p := ITEM_ICONS + str(info.get("icon", "")) + ".png"
	return load(p) if ResourceLoader.exists(p) else null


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
