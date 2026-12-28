extends CanvasLayer
## The game menu, opened with TAB (or M / Esc) while walking around the GSSM (not in a fight or a
## scene), in the NIGHT SHIFT look (menu option A). There's no XP: levels come from story moments.
## - PARTY: four rows (an empty one shows where the fourth member goes), each with portrait, level,
##   HP / STA / MANA and a small stat shape; a pulsing note when they have points to spend.
##   E opens their page: two panels, STATS (the big stat shape with icons at the tips) and MOVES.
##   A/D hovers one (gold frame, the other dims), E goes into it, Q or Esc comes back out.
##   In STATS, A/D (or W/S) walks around the shape and the picked stat is spelled out underneath.
##   With points to spend, going into STATS opens the LEVEL UP panel: A/D walks the stats, W puts a
##   point in, S takes it back out; the shape outlines where it's going in gold. E confirms.
##   In MOVES, W/S walks the list.
## - ITEMS: what's in the bag; the picked one big, with what it does and how many you have.
##   E on a healing item (HP, MANA or STAMINA back) opens USE ON WHO?: E uses one on them, right
##   there between fights. Someone already full gets nothing and the item isn't used up.
## Down the right: the tabs, silver and arrows, where you are and the keys.
## Two places the cursor can be (Martin, 2026-12-28): the tab's list (it opens there, on PARTY) and
## the tabs down the right. D from the list goes over to the tabs, W/S there picks PARTY or ITEMS
## (the list behind changes as you go), A or E goes back into the list. W/S moves, E opens,
## Q/Esc/TAB goes back or closes.
## Once Martin has joined (RPG.martin_leads) the PARTY list is the active party: Martin on top,
## marked LEADER, always there; under him whoever's in with him, then empty rows. U on someone opens
## SWAP: anyone on the bench, or BENCH (they leave and the row empties). E or U on the first empty
## row opens ADD: pick who comes back from the bench. Martin's own row can't be swapped.
## The tutorial only says what each stat is for in a few words; the exact numbers live here: in
## someone's STATS, the panel on the right spells out the picked stat (what it does now, the next
## point, and how it works).

signal closed
## Coach's walkthrough (sac_story.gd) listens to these.
signal picked(id: String)
signal upgrade_opened
signal leveled(id: String)
signal equipped(item: String, who: String)

const UI := preload("res://scripts/ui/night_ui.gd")
## The stat shape: six spokes (RPG.STATS order) in three coloured wedges, each member in their colour.
const CHART_GROUPS := [Color(1.0, 0.3, 0.3), Color(0.35, 0.95, 0.4), Color(0.35, 0.55, 1.0)]
const CHART_SHORT := {"hp": "HP", "def": "DEF", "atk": "ATK", "stamina": "STA", "int": "INT", "mana": "MANA"}
const STAT_ICONS := {"hp": "heart", "def": "helmet", "atk": "sword", "stamina": "sneaker", "int": "brain", "mana": "crystal"}
const PC := {"joseph": Color(0.93, 0.33, 0.27), "sanjeev": Color(0.36, 0.56, 1.0), "ben": Color(0.5, 0.76, 0.28), "martin": Color(0.9, 0.3, 0.34)}
## Icons in move lists: only the signature moves and every spell.
const MOVE_ICONS := {"ROCKET PUNCH": "rocket_punch", "PRAY": "pray", "LONGBOW": "bow", "RIZZ": "rizz", "FIREBOLT": "firebolt", "CRACKLE": "crackle", "GRAVITY WELL": "gravity_well"}
const SIDE_ROWS := ["PARTY", "ITEMS", "OPTIONS"]
## The tabs the cursor can go to (OPTIONS isn't there yet).
const TABS := 2
## Each stat in a few words (the same words Coach uses), and the exact rules (RPG formulas).
const STAT_SIMPLE := {
	"hp": "MORE HEALTH",
	"def": "LESS DAMAGE TAKEN",
	"atk": "PHYSICAL DAMAGE UP",
	"stamina": "PAYS FOR PHYSICAL MOVES, HIGHER GOES FIRST",
	"int": "MAGIC DAMAGE UP",
	"mana": "PAYS FOR SPELLS",
}
const STAT_RULES := {
	"hp": "Your health bar. 2 HP at 0 points, +2 HP per point (40 at 19). At 20 points it jumps to 50.",
	"def": "Takes a share off every hit you get. 2% at 0 points, +2% per point (40% at 19). At 20 points it jumps to 50%.",
	"atk": "Boosts PHYSICAL moves. x1 damage at 0 points, +10% per point (x2.9 at 19). At 20 points: x3.",
	"stamina": "The bar PHYSICAL moves spend. 2 at 0 points, +2 per point (40 at 19), 50 at 20. In a fight, the highest STAMINA acts first. After a won fight you get half of what's missing back.",
	"int": "Boosts MAGIC moves. x1 damage at 0 points, +10% per point (x2.9 at 19). At 20 points: x3.",
	"mana": "The bar spells spend. 2 at 0 points, +2 per point (40 at 19), 50 at 20. It carries over between fights: only a long rest or a potion fills it.",
}

var _tab := 0                  # 0 party, 1 items
var _zone := "list"            # top level: "list" (the tab's list) or "tabs" (the column on the right)
var _page := ""                # "" = the tab's list, else a party member's id
var _index := 0
var _stat_index := 0
## On someone's page A/D hovers the STATS or MOVES panel; E goes into it (_focus), Q or Esc comes out.
var _on_moves := false
var _focus := ""               # "" picking a panel, "stats", "moves"
var _move_index := 0
var _pending: Dictionary = {}
var _cv: Control
var T: Dictionary = UI.PAL

## Walkthrough mode (Coach after the spar): the story says what the player may do. "move" W/S,
## "open" a member with points, "upgrade" E on the member page, "spend" the points. Nothing else,
## no backing out and no closing. Outside it the menu works as always.
var tutorial := false
var allow: Array = []
var _upgrade_on := true        # in the walkthrough the points only open after U
var _hl := ""                  # "levelup", "moves", "upgrade": a blinking frame around it
var _hl_rects: Dictionary = {}


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cv = Control.new()
	_cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cv.size = Vector2(1024, 600)
	_cv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cv.draw.connect(_paint)
	add_child(_cv)


func _redraw() -> void:
	_cv.queue_redraw()


## The walkthrough's frame around part of the menu ("" for none).
func highlight(what: String) -> void:
	_hl = what
	_redraw()


## Walkthrough: the ITEMS tab, with this item picked.
func show_item(item: String) -> void:
	_page = ""
	_zone = "list"
	_tab = 1
	_index = maxi(0, _item_list().find(item))
	_desc_t0 = Time.get_ticks_msec()
	_redraw()


## Walkthrough: open or close the who-wears-it list on the picked item.
func show_picker(on: bool) -> void:
	if on and not _picking:
		_equip_next()
	elif not on:
		_picking = false
	_redraw()


## Walkthrough: the points screen opens only when the story lets it (after U).
func lock_upgrade() -> void:
	_upgrade_on = false
	_redraw()


func _party_ids() -> Array:
	return RPG.active_party()


## Rows the cursor can go to in the PARTY list: everyone in the party, plus the first empty row when
## someone on the bench could fill it.
func _party_rows() -> int:
	var n := _party_ids().size()
	if RPG.martin_leads() and n < RPG.MAX_ACTIVE and not RPG.bench().is_empty():
		n += 1
	return n


func _item_list() -> Array:
	var out: Array = []
	for item: String in RPG.items:
		out.append(item)
	return out


func _pulse() -> float:
	return 0.55 + 0.45 * sin(Time.get_ticks_msec() / 150.0)


# ------------------------------------------------------------------ drawing

func _paint() -> void:
	_hl_rects.clear()
	_cv.draw_rect(Rect2(0, 0, 1024, 600), Color(0.01, 0.01, 0.03, 0.88))
	if _page != "":
		_draw_member(_page)
	elif _tab == 0:
		_draw_party()
	else:
		_draw_items()
		if _picking:
			_draw_picker()
		elif _using:
			_draw_use_picker()
	if _page == "" and _zone == "tabs":
		_cv.draw_rect(Rect2(14, 16, 752, 568), Color(0, 0, 0, 0.5))
	_draw_side()
	if _page != "" and (_hl == "" or _hl == "upgrade"):
		_draw_panel_focus()      # (not while Coach points at the moves: that would dim them)
	if _hl != "" and _hl_rects.has(_hl):
		UI.ring(_cv, _hl_rects[_hl], Color(T["accent"], _pulse()), 3.0)
	if _page != "" and _focus == "" and _hl != "moves":
		_draw_panel_tag()


## On someone's page: the hovered panel gets a thick gold frame (pulsing while you're picking, steady
## once you're in it) and the other panel goes dark, so it's plain where the cursor is.
## A tab on the hovered panel's top edge: what E does there. Drawn last, over every frame.
func _draw_panel_tag() -> void:
	var on := "moves" if _on_moves else "upgrade"
	if not _hl_rects.has(on):
		return
	var r: Rect2 = _hl_rects[on]
	var tag := "E  SPEND POINTS" if (not _on_moves and RPG.points_of(_page) > 0) else "E  OPEN"
	var w := UI.width(T, tag, T["small_fs"]) + 20
	var tr := Rect2(r.end.x - w - 18, r.position.y - 10, w, 22)
	_cv.draw_rect(tr, T["accent"])
	UI.text(_cv, T, tr.position.x, tr.position.y + 2, tag, T["small_fs"], Color(0.08, 0.06, 0.04), HORIZONTAL_ALIGNMENT_CENTER, w)


func _draw_panel_focus() -> void:
	var on := "moves" if _on_moves else "upgrade"
	var off := "upgrade" if _on_moves else "moves"
	if not _hl_rects.has(on):
		return
	if _hl_rects.has(off) and _focus != "stats":   # in STATS the right panel is its detail, lit
		var dr: Rect2 = _hl_rects[off].grow(-4)
		_cv.draw_rect(dr, Color(0, 0, 0, 0.55))
	var r: Rect2 = _hl_rects[on]
	if _focus == "":
		UI.ring(_cv, r, Color(T["accent"], 0.45 + 0.55 * _pulse()), 4.0)
	else:
		UI.ring(_cv, r, T["accent"], 4.0)
		if _focus == "stats" and _hl_rects.has("levelup_panel"):
			UI.ring(_cv, _hl_rects["levelup_panel"], T["accent"], 4.0)
		elif _focus == "stats" and _hl_rects.has("moves"):
			UI.ring(_cv, _hl_rects["moves"], Color(T["accent"], 0.5), 2.0)


## Down the right: the tabs, silver and arrows, where you are, the keys.
func _draw_side() -> void:
	var ci := _cv
	var r := Rect2(774, 16, 236, 154)
	UI.panel(ci, T, r)
	var on := 0 if _page != "" else _tab
	for i in SIDE_ROWS.size():
		var rr := Rect2(r.position.x + 12, r.position.y + 14 + i * 42, r.size.x - 24, 38)
		var selected := i == on
		if selected:
			UI.select(ci, T, rr)
		var col: Color = T["sel_text"] if selected else (T["text"] if i < TABS else T["dim"])
		UI.head(ci, T, rr.position.x + 16, rr.position.y + 3, SIDE_ROWS[i], col)
		if selected and _page == "" and _zone == "tabs":
			UI.ring(ci, rr.grow(3), Color(T["accent"], 0.5 + 0.5 * _pulse()), 3.0)
	if _page == "" and _zone == "tabs":
		UI.ring(ci, r.grow(4), T["accent"], 3.0)
	var b := Rect2(774, 180, 236, 108)
	UI.panel(ci, T, b)
	var y := b.position.y + 16
	for row: Array in [["silver", "SILVER", RPG.silver], ["arrow", "ARROWS", int(RPG.items.get("Arrow", 0))]]:
		UI.icon(ci, row[0], b.position.x + 16, y, 16, 2.0)
		UI.text(ci, T, b.position.x + 58, y + 4, row[1], 0, T["label"])
		UI.text(ci, T, b.position.x, y + 4, str(row[2]), 0, T["text"], HORIZONTAL_ALIGNMENT_RIGHT, b.size.x - 18)
		y += 40
	var p := Rect2(774, 298, 236, 286)
	UI.panel(ci, T, p)
	var x := p.position.x + 16
	UI.text(ci, T, x, p.position.y + 16, "LOCATION", T["small_fs"], T["dim"])
	var place := _place()
	var fs := 0
	if UI.width(T, place, 0, "head_font") > p.size.x - 32:
		fs = int(T["fs"])
	if fs == 0:
		UI.head(ci, T, x, p.position.y + 38, place)
	else:
		UI.text(ci, T, x, p.position.y + 40, place, fs)
	UI.text(ci, T, x, p.position.y + 80, "CHAPTER", T["small_fs"], T["dim"])
	UI.text(ci, T, x, p.position.y + 100, "1  -  GSSM", 0, T["text"])
	if RPG.martin_leads():
		# who's waiting on the bench (swapped in from the PARTY list)
		UI.text(ci, T, x, p.position.y + 124, "BENCH", T["small_fs"], T["dim"])
		var names: Array = RPG.bench().map(func(b: String) -> String: return String(RPG.member(b)["name"]).to_upper())
		UI.text(ci, T, x, p.position.y + 144, "NOBODY" if names.is_empty() else ", ".join(names), T["small_fs"], T["text"])
	var keys := _keys()
	var ky := p.end.y - 16 - keys.size() * 24
	for k: String in keys:
		UI.text(ci, T, x, ky, k, T["small_fs"], T["dim"])
		ky += 24


func _place() -> String:
	var a: Dictionary = RPG.level.get("areas", {}).get(RPG.area, {})
	return String(a.get("name", "GSSM")).to_upper()


func _keys() -> Array:
	if _page != "":
		var q := [] if tutorial else ["Q  BACK"]
		if _focus == "stats" and RPG.points_of(_page) > 0 and _upgrade_on:
			return ["A/D  STAT", "W  ADD   S  REMOVE", "E  LEVEL UP"] + ([] if tutorial else ["Q  BACK OUT"])
		if _focus == "stats":
			return ["A/D  STAT"] + q
		if _focus == "moves":
			return ["W/S  MOVE"] + q
		return ["A/D  STATS / MOVES", "E  SELECT"] + q
	if _zone == "tabs":
		return ["W/S  TAB", "A / E  GO IN", "Q / TAB  CLOSE"]
	if _tab == 0 and _swapping:
		return ["W/S  WHO", "E  PICK", "Q  BACK"]
	if _tab == 0 and RPG.martin_leads():
		if _index >= _party_ids().size():
			return ["W/S  MOVE", "E  ADD", "D  TABS", "Q / TAB  CLOSE"]
		if _party_ids()[_index] == RPG.LEADER:
			return ["W/S  MOVE", "E  OPEN", "D  TABS", "Q / TAB  CLOSE"]
		return ["W/S  MOVE", "E  OPEN   U  SWAP", "D  TABS", "Q / TAB  CLOSE"]
	if _tab == 0:
		return ["W/S  MOVE", "E  OPEN", "D  TABS", "Q / TAB  CLOSE"]
	var items := _item_list()
	if not items.is_empty() and RPG.stats["items"].get(items[clampi(_index, 0, items.size() - 1)], {}).get("equip", false):
		if _picking:
			return ["W/S  WHO", "E  PUT IT ON", "Q  BACK"]
		return ["W/S  MOVE", "E  WHO WEARS IT", "D  TABS", "Q / TAB  CLOSE"]
	if _use_item() != "":
		if _using:
			return ["W/S  WHO", "E  USE IT", "Q  BACK"]
		return ["W/S  MOVE", "E  USE", "D  TABS", "Q / TAB  CLOSE"]
	return ["W/S  MOVE", "D  TABS", "Q / TAB  CLOSE"]


## A gauge that turns its labels white on the selection bar.
func _gauge(x: float, y: float, w: float, tag: String, v: float, m: float, pair: Array, locked := false) -> void:
	if locked:
		UI.text(_cv, T, x, y - 4, tag, T["small_fs"], T["label"])
		UI.text(_cv, T, x, y - 4, "LOCKED", T["small_fs"], T["dim"], HORIZONTAL_ALIGNMENT_RIGHT, w)
		return
	UI.gauge(_cv, T, x, y, w, tag, v, maxf(1.0, m), pair)


## HP, STAMINA and MANA as they are now (a rest or an item brings them back; after a won fight
## STAMINA gets back half of what's missing).
func _pools(x: float, y: float, w: float, id: String, lh := 22.0) -> void:
	_gauge(x, y, w, "HP", RPG.hp_now(id), RPG.pool_of(id, "hp"), T["hp"], RPG.locked(id, "hp"))
	_gauge(x, y + lh, w, "STA", RPG.sta_now(id), RPG.pool_of(id, "stamina"), T["sta"], RPG.locked(id, "stamina"))
	_gauge(x, y + 2 * lh, w, "MANA", RPG.mana_now(id), RPG.pool_of(id, "mana"), T["mana"], RPG.locked(id, "mana"))
	if RPG.on_power(id):
		# Kirtinator's POWER cells, a 3rd row under them (Martin)
		UI.cells(_cv, T, x, y + 3 * lh, w, "PWR", RPG.kirti_power(), RPG.KIRTI_POWER)


func _stats_of(id: String, pending := {}) -> Dictionary:
	var out := {}
	for k: String in RPG.STATS:
		out[k] = RPG.stat(id, k, int(pending.get(k, 0)))
	return out


func _draw_party() -> void:
	var ci := _cv
	var ids := _party_ids()
	var r := Rect2(14, 16, 752, 568)
	UI.panel(ci, T, r)
	var rh := 132.0
	for i in 4:
		var rr := Rect2(r.position.x + 12, r.position.y + 12 + i * (rh + 6), r.size.x - 24, rh)
		if i >= ids.size():
			UI.inset(ci, T, rr)
			var open_row := i == ids.size() and i < _party_rows()
			if open_row and i == _index and _zone == "list":
				UI.select(ci, T, rr)
			var et := "- EMPTY -   E  ADD FROM THE BENCH" if open_row else "- EMPTY -"
			var ec: Color = T["sel_text"] if (open_row and i == _index) else T["dim"]
			UI.text(ci, T, rr.position.x, rr.position.y + rh / 2 - 8, et, T["small_fs"], ec, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x)
			continue
		var id: String = ids[i]
		var m: Dictionary = RPG.member(id)
		var sel := i == _index
		if sel:
			UI.select(ci, T, rr)
		UI.portrait(ci, T, id, Rect2(rr.position.x + 10, rr.position.y + 10, rh - 20, rh - 20))
		var x := rr.position.x + rh + 8
		var y := rr.position.y + 10
		var nc: Color = T["accent"] if sel else T["text"]
		UI.head(ci, T, x, y, String(m["name"]).to_upper(), nc)
		if RPG.martin_leads() and id == RPG.LEADER:
			UI.text(ci, T, x + 130, y + 4, "LEADER", T["small_fs"], T["accent"])
		UI.text(ci, T, x + 250, y + 2, "LV", T["small_fs"], T["label"])
		UI.head(ci, T, x + 276, y, str(RPG.level_of(id)), nc)
		if RPG.on_power(id):
			_pools(x, y + 38, 300, id, 21.0)   # 4 rows (the POWER cells): a little higher and tighter
		else:
			_pools(x, y + 52, 300, id)
		var pts := RPG.points_of(id)
		if pts > 0:
			NightUI.alert_badge(ci, Vector2(rr.position.x + rh - 14, rr.position.y + 16), 12.0)
			var lr := Rect2(x + 244, y + 24, UI.width(T, "+%d POINTS" % pts, T["small_fs"]) + 12, 26)
			UI.text(ci, T, lr.position.x + 6, lr.position.y + 4, "+%d POINTS" % pts, T["small_fs"], Color(T["good"], _pulse()))
			if not _hl_rects.has("levelup"):
				_hl_rects["levelup"] = lr.grow(4)
		_mini_chart(Vector2(rr.end.x - 96, rr.position.y + rh / 2 + 2), 46.0, id)
	if _swapping:
		_draw_swap()


## The stat shape, small: wedges, guide rings, the member's shape and the spoke names.
func _mini_chart(o: Vector2, rad: float, id: String) -> void:
	var ci := _cv
	var edge: Dictionary = RPG.stats["leveling"]["chart_max"]
	var n := RPG.STATS.size()
	var pt := func(i: int, rr: float) -> Vector2:
		var a := -PI / 2.0 + TAU * i / n
		return o + Vector2(cos(a), sin(a)) * rr
	_wedges(o, rad)
	var guide := Color(0.85, 0.82, 0.72, 0.18)
	for g in [2, 4]:
		StatChart.ring(ci, o, rad * g / 4.0, Color(guide, guide.a * (2.2 if g == 4 else 1.0)), 1.0)
	for i in n:
		ci.draw_line(o, pt.call(i, rad), guide, 1.0)
	var shape := PackedVector2Array()
	for i in n:
		var k: String = RPG.STATS[i]
		shape.append(pt.call(i, rad * clampf(float(RPG.stat(id, k)) / maxf(1.0, float(edge.get(k, 10))), 0.06, 1.0)))
	_shape(shape, id, o)
	var f := UI.font("press")
	for i in n:
		var txt: String = CHART_SHORT[RPG.STATS[i]]
		var p: Vector2 = pt.call(i, rad + 9.0)
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var at := Vector2(p.x - w / 2.0, p.y + 4)
		if absf(p.x - o.x) > 4.0:
			at.x = p.x - (w + 1.0 if p.x < o.x else -1.0)
		ci.draw_string(f, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, T["label"])


func _wedges(o: Vector2, rad: float) -> void:
	var step := TAU / RPG.STATS.size()
	for g in 3:
		var a0 := -PI / 2.0 + step * (2 * g) - step / 2.0
		var wedge := PackedVector2Array([o])
		for j in 17:
			var a := a0 + 2.0 * step * j / 16.0
			wedge.append(o + Vector2(cos(a), sin(a)) * rad)
		_cv.draw_colored_polygon(wedge, Color(CHART_GROUPS[g], 0.12))


## Curved or straight as StatChart.CURVE says, like every stat shape in the game.
func _shape(shape: PackedVector2Array, id: String, o: Vector2) -> void:
	var col: Color = PC.get(id, Color(0.35, 0.6, 1.0))
	var sm := StatChart.soften(shape, o)
	StatChart.fill(_cv, sm, o, Color(col, 0.5))
	StatChart.outline(_cv, sm, col.lightened(0.35), 2.0)


## The stat shape, big: icons at the spoke tips, the picked spoke lit, points going in outlined in gold.
func _big_chart(o: Vector2, rad: float, id: String, sel_key: String) -> void:
	var ci := _cv
	var edge: Dictionary = RPG.stats["leveling"]["chart_max"]
	var n := RPG.STATS.size()
	var pt := func(i: int, rr: float) -> Vector2:
		var ang := -PI / 2.0 + TAU * i / n
		return o + Vector2(cos(ang), sin(ang)) * rr
	_wedges(o, rad)
	for g in range(1, 5):
		StatChart.ring(ci, o, rad * g / 4.0, Color(0.85, 0.82, 0.72, 0.45 if g == 4 else 0.14), 1.0)
	for i in n:
		var lit: bool = RPG.STATS[i] == sel_key
		ci.draw_line(o, pt.call(i, rad), Color(T["accent"], 0.9) if lit else Color(0.85, 0.82, 0.72, 0.25), 3.0 if lit else 1.0)
	var shape := PackedVector2Array()
	var after := PackedVector2Array()
	for i in n:
		var k: String = RPG.STATS[i]
		var m := maxf(1.0, float(edge.get(k, 10)))
		shape.append(pt.call(i, rad * clampf(float(RPG.stat(id, k)) / m, 0.05, 1.0)))
		after.append(pt.call(i, rad * clampf(float(RPG.stat(id, k, int(_pending.get(k, 0)))) / m, 0.05, 1.0)))
	_shape(shape, id, o)
	if not _pending.is_empty():
		StatChart.outline(ci, StatChart.soften(after, o), Color(1, 0.9, 0.4), 2.0)
	for i in n:
		var k: String = RPG.STATS[i]
		var tip: Vector2 = pt.call(i, rad + 30.0)
		var lit: bool = k == sel_key
		if lit:
			var box := Rect2(tip.x - 24, tip.y - 24, 48, 48)
			ci.draw_rect(box, Color(T["accent"], 0.18 + 0.22 * _pulse()))
			UI.ring(ci, box, T["accent"], 3.0)
		UI.icon(ci, STAT_ICONS[k], tip.x - 16, tip.y - 16, 16, 2.0, Color(1, 1, 1, 0.4) if RPG.locked(id, k) else Color.WHITE)
		var add := int(_pending.get(k, 0))
		var v := RPG.stat(id, k) + add
		var txt := "%s %s" % [CHART_SHORT[k], "-" if RPG.locked(id, k) else str(v)]
		var w := UI.width(T, txt, T["small_fs"])
		var tx := tip.x - w / 2.0
		var ty := tip.y + 22
		if i == 0:
			ty = tip.y - 6
			tx = tip.x + 26
		elif i == 3:
			tx = tip.x + 26
			ty = tip.y - 8
		UI.text(ci, T, tx, ty, txt, T["small_fs"], T["good"] if add > 0 else (T["accent"] if lit else T["label"]))


## The MOVES list: the fighting moves and prepared (active) spells, then the spells he knows but hasn't
## prepared yet (a new one from a spirit or Dr. Godwin, shown as NOT PREPARED until a Long Rest; Martin
## couldn't find the spirit spell in his book), then the passive spells at the bottom (always on, for the
## story, never prepared or used in battle).
func _menu_moves(id: String) -> Array:
	var out := RPG.moves_of(id)
	var have := {}
	for m: Dictionary in out:
		have[String(m["name"])] = true
	for m: Dictionary in RPG.known_spells(id):
		if not have.has(String(m["name"])):
			var u := m.duplicate()
			u["unprepared"] = true
			out.append(u)
	return out + RPG.passive_spells(id)


func _move_cost(mv: Dictionary) -> Array:
	if mv.get("passive", false):
		return ["PASSIVE", Color(1.0, 0.84, 0.4)]
	if mv.get("unprepared", false):
		return ["NOT READY", T["label"]]
	if mv.has("kirti"):
		return ["%d MANA %d PWR" % [int(mv.get("mana", 0)), RPG.power_cost(mv)], T["power"][1]]
	if int(mv.get("mana", 0)) > 0:
		return ["%d MANA" % int(mv["mana"]), T["mana"][1]]
	if int(mv.get("stamina", 0)) > 0:
		return ["%d STA" % int(mv["stamina"]), T["label"]]
	if mv.get("arrows", false):
		return ["1 ARROW", Color(1, 0.8, 0.5)]
	return ["FREE", T["good"]]


func _draw_member(id: String) -> void:
	var ci := _cv
	var m: Dictionary = RPG.member(id)
	var inner: float = T["inner"]
	# the header card: who they are
	var hr := Rect2(14, 16, 752, 150)
	UI.panel(ci, T, hr)
	UI.portrait(ci, T, id, Rect2(hr.position.x + 16, hr.position.y + 16, hr.size.y - 32, hr.size.y - 32))
	var x := hr.position.x + hr.size.y
	var y := hr.position.y + 16
	UI.head(ci, T, x, y, String(m["name"]).to_upper(), T["accent"])
	UI.text(ci, T, x + 250, y + 2, "LV", T["small_fs"], T["label"])
	UI.head(ci, T, x + 276, y, str(RPG.level_of(id)))
	_pools(x + 330, y + 6, 260, id, 24.0)
	UI.scroll_text(ci, T, Rect2(x, y + 56, 316, 76), Array(UI.lines(T, RPG.bio(id), 316, T["small_fs"])),
		T["small_fs"], T["text"], 19.0, (Time.get_ticks_msec() - _page_t0) / 1000.0)
	# the stats
	var pts := RPG.points_of(id)
	var used := 0
	for k in _pending:
		used += int(_pending[k])
	var can := pts > 0 and _upgrade_on and _focus == "stats"
	var sr := Rect2(14, 174, 432, 410)
	UI.panel(ci, T, sr)
	_hl_rects["upgrade"] = sr.grow(4)
	UI.head(ci, T, sr.position.x + inner + 10, sr.position.y + inner + 6, "STATS", T["accent"] if not _on_moves else T["label"])
	if pts > 0:
		var note := ("%d POINTS LEFT" % (pts - used)) if can else ("LEVEL UP!  %d POINTS" % pts)
		UI.text(ci, T, sr.position.x, sr.position.y + inner + 8, note, T["small_fs"], Color(T["good"], 1.0 if can else _pulse()), HORIZONTAL_ALIGNMENT_RIGHT, sr.size.x - inner - 12)
	var sel_key: String = RPG.STATS[_stat_index]
	var in_stats := _focus == "stats"
	_big_chart(Vector2(sr.position.x + sr.size.x / 2, sr.position.y + 196), 92.0, id, sel_key if in_stats else "")
	# the picked stat, spelled out (only once you're in the stats)
	var info := Rect2(sr.position.x + 12, sr.end.y - 74, sr.size.x - 24, 62)
	if not in_stats:
		UI.inset(ci, T, info)
		var msg := "SPEND YOUR POINTS HERE" if pts > 0 else "LOOK AT EACH STAT HERE"
		UI.text(ci, T, info.position.x, info.position.y + 18, msg, T["small_fs"], T["label"], HORIZONTAL_ALIGNMENT_CENTER, info.size.x)
		_draw_moves(m)
		return
	UI.select(ci, T, info)
	var tc: Color = T["sel_text"]
	UI.icon(ci, STAT_ICONS[sel_key], info.position.x + 10, info.position.y + 14, 16, 2.0)
	UI.text(ci, T, info.position.x + 54, info.position.y + 8, RPG.STAT_NAMES[sel_key], 0, tc)
	if RPG.locked(id, sel_key):
		UI.text(ci, T, info.position.x + 54, info.position.y + 34, "LOCKED", T["small_fs"], T["dim"])
	else:
		var p := RPG.stat(id, sel_key)
		var a := int(_pending.get(sel_key, 0))
		UI.text(ci, T, info.position.x + 54, info.position.y + 34, ("%d POINTS" % p) if a == 0 else ("%d  >  %d POINTS" % [p, p + a]), T["small_fs"], T["good"] if a > 0 else T["label"])
		var eff := ("MAX  " if p >= RPG.MAX_POINTS else "") + _effect(sel_key, p)
		if a > 0:
			eff = "%s  >  %s" % [_effect(sel_key, p), _effect(sel_key, p + a)]
		UI.text(ci, T, info.position.x, info.position.y + 20, eff, 0, T["good"] if a > 0 else tc, HORIZONTAL_ALIGNMENT_RIGHT, info.size.x - 14)
	if can:
		_draw_levelup(id, pts - used)
	else:
		_draw_stat_info(id, sel_key)


## What a stat's points do, in words a player reads at a glance.
func _effect(k: String, pts: int) -> String:
	var s := String(RPG.stat_text(k, pts))
	match k:
		"hp":
			return s + " MAX"
		"stamina", "mana":
			return s + " MAX"
		"atk", "int":
			return s + " DMG"
		"def":
			return "-" + s + " DMG"
	return s


## In STATS (no points to spend): the picked stat spelled out where the moves were. What it's for, what
## your points come to now and with one more, and the exact rules.
func _draw_stat_info(id: String, k: String) -> void:
	var ci := _cv
	var inner: float = T["inner"]
	var r := Rect2(454, 174, 312, 410)
	UI.panel(ci, T, r)
	_hl_rects["moves"] = r.grow(4)
	UI.icon(ci, STAT_ICONS[k], r.position.x + inner + 10, r.position.y + inner + 4, 16, 2.0)
	UI.head(ci, T, r.position.x + inner + 52, r.position.y + inner + 6, RPG.STAT_NAMES[k], T["accent"])
	var x := r.position.x + 20
	var w := r.size.x - 40
	var y := UI.para(ci, T, x, r.position.y + 56, STAT_SIMPLE[k], w, T["small_fs"], T["good"], 20.0) + 10
	var box := Rect2(r.position.x + 12, y, r.size.x - 24, 70)
	UI.inset(ci, T, box)
	if RPG.locked(id, k):
		UI.text(ci, T, box.position.x, box.position.y + 24, "LOCKED FOR " + String(RPG.member(id)["name"]).to_upper(), T["small_fs"], T["dim"], HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	else:
		var p := RPG.stat(id, k)
		UI.text(ci, T, box.position.x + 12, box.position.y + 8, ("NOW  %d PT" if p == 1 else "NOW  %d PTS") % p, T["small_fs"], T["label"])
		UI.text(ci, T, box.position.x, box.position.y + 6, _effect(k, p), 0, T["text"], HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 12)
		UI.text(ci, T, box.position.x + 12, box.position.y + 38, "NEXT POINT", T["small_fs"], T["label"])
		var nxt := "MAXED OUT" if p >= RPG.MAX_POINTS else _effect(k, p + 1)
		UI.text(ci, T, box.position.x, box.position.y + 36, nxt, 0, T["good"] if p < RPG.MAX_POINTS else T["dim"], HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 12)
	y = box.end.y + 14
	UI.text(ci, T, x, y, "HOW IT WORKS", T["small_fs"], T["dim"])
	var tr := Rect2(x, y + 26, w, r.end.y - y - 38)
	var f := UI.fit(T, STAT_RULES[k], tr.size.x, tr.size.y, [[T["small_fs"], 21.0], [16, 18.0], [15, 16.0]])
	UI.scroll_text(ci, T, tr, Array(f["lines"]), int(f["fs"]), T["text"], float(f["lh"]), (Time.get_ticks_msec() - _desc_t0) / 1000.0)


## The moves: name and cost, what it does underneath.
func _draw_moves(m: Dictionary) -> void:
	var ci := _cv
	var inner: float = T["inner"]
	var mr := Rect2(454, 174, 312, 410)
	UI.panel(ci, T, mr)
	_hl_rects["moves"] = mr.grow(4)
	UI.head(ci, T, mr.position.x + inner + 10, mr.position.y + inner + 6, "MOVES", T["label"] if not _on_moves else T["accent"])
	var moves: Array = _menu_moves(_page)
	if moves.is_empty():
		return
	var cur := clampi(_move_index, 0, moves.size() - 1)
	# the list scrolls: MOVE_ROWS at a time, the picked one always in view
	var first := clampi(cur - (MOVE_ROWS - 1), 0, maxi(0, moves.size() - MOVE_ROWS))
	first = mini(first, cur)
	var y0 := mr.position.y + 48
	for row in mini(MOVE_ROWS, moves.size() - first):
		var i := first + row
		var mv: Dictionary = moves[i]
		var rr := Rect2(mr.position.x + 12, y0 + row * 38, mr.size.x - 24, 34)
		var sel := i == cur
		if sel and _focus == "moves":
			UI.select(ci, T, rr)
			UI.ring(ci, rr.grow(2), Color(T["accent"], 0.5 + 0.5 * _pulse()), 2.0)
		elif sel:
			UI.ring(ci, rr, T["inset_line"])
		var name := String(mv["name"])
		var ic := String(MOVE_ICONS.get(name, ""))
		if ic == "" and name != "PUNCH":   # plain PUNCH stays blank (Martin)
			ic = String(mv.get("icon", mv.get("id", "")))
		if ic != "" and UI.tex("res://assets/icons/%s_16.png" % ic) != null:
			UI.icon(ci, ic, rr.position.x + 6, rr.position.y + 1, 16, 2.0)
		var ncol: Color = T["sel_text"] if sel and _focus == "moves" else (T["label"] if mv.get("unprepared", false) else T["text"])
		UI.text(ci, T, rr.position.x + 46, rr.position.y + 5, name, 0, ncol)
		var cost := _move_cost(mv)
		UI.text(ci, T, rr.position.x, rr.position.y + 7, cost[0], T["small_fs"], T["sel_text"] if sel and _focus == "moves" else cost[1], HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 10)
	if first > 0:
		UI.tri(ci, mr.end.x - 24, mr.position.y + 28, 6, T["accent"], false)
	if first + MOVE_ROWS < moves.size():
		UI.tri(ci, mr.end.x - 24, y0 + MOVE_ROWS * 38 + 2, 6, T["accent"])
	# what the picked move does; a long one scrolls with it (W/S past the last line)
	var dr := Rect2(mr.position.x + 12, mr.end.y - 150, mr.size.x - 24, 138)
	UI.inset(ci, T, dr)
	var mv: Dictionary = moves[cur]
	var pw := int(mv.get("power", 0))
	var ds := String(mv.get("desc", "")).replace(" Power %d." % pw, "").replace(" %d BASE POWER." % pw, "")
	# spells say which kind they are: active (prepared, cast in battle) or passive (always on, story only)
	var kind := ""
	var kcol: Color = T["text"]
	if mv.get("passive", false):
		kind = "PASSIVE SPELL: ALWAYS ON. USED IN THE STORY, NOT IN BATTLE. NO PREPARING."
		kcol = Color(1.0, 0.84, 0.4)
	elif mv.get("unprepared", false):
		kind = "IN HIS BOOK, NOT PREPARED YET: TAKE A LONG REST AND PREPARE IT TO CAST IT IN BATTLE (%d MANA)." % int(mv.get("mana", 0))
		kcol = T["label"]
	elif mv.has("kirti"):
		kind = "KIRTINATOR'S MOVE: JOSEPH'S MANA COMMANDS IT, KIRTINATOR'S POWER DOES IT."
		kcol = T["power"][1]
	elif mv.get("kind", "") == "magic":
		kind = "ACTIVE SPELL: PREPARED AFTER A LONG REST, CAST IN BATTLE."
		kcol = T["mana"][1]
	# the kind, the base power, the description: at the biggest size where it all fits (GRAVITY WELL's
	# long one goes a size down instead of scrolling)
	var tr := Rect2(dr.position.x + 14, dr.position.y + 10, dr.size.x - 28, dr.size.y - 20)
	var lines := []
	var cols := []
	var fs := 0
	var lh := 0.0
	for sz: Array in [[T["small_fs"], 19.0], [16, 17.0], [15, 15.0]]:
		fs = int(sz[0])
		lh = float(sz[1])
		lines = []
		cols = []
		if kind != "":
			for l in UI.lines(T, kind, tr.size.x, fs):
				lines.append(l)
				cols.append(kcol)
		if mv.has("power"):
			lines.append("%d BASE POWER" % pw)
			cols.append(T["label"])
		for l in UI.lines(T, ds, tr.size.x, fs):
			lines.append(l)
			cols.append(T["text"])
		if lines.size() <= int(tr.size.y / lh):   # as scroll_text counts the rows it has
			break
	UI.scroll_text(ci, T, tr, lines, fs, T["text"], lh, (Time.get_ticks_msec() - _desc_t0) / 1000.0, cols)


## Spending points: what changes, the keys.
func _draw_levelup(id: String, left: int) -> void:
	var ci := _cv
	var inner: float = T["inner"]
	var r := Rect2(454, 174, 312, 410)
	UI.panel(ci, T, r)
	_hl_rects["levelup_panel"] = r.grow(4)
	UI.head(ci, T, r.position.x + inner + 10, r.position.y + inner + 6, "LEVEL UP!", T["accent"])
	UI.text(ci, T, r.position.x + inner + 10, r.position.y + 48, "%d POINT%s TO SPEND" % [left, "" if left == 1 else "S"], 0, T["good"] if left > 0 else T["dim"])
	var y := r.position.y + 90
	UI.text(ci, T, r.position.x + 20, y, "WHAT CHANGES", T["small_fs"], T["dim"])
	y += 28
	if _pending.is_empty():
		UI.para(ci, T, r.position.x + 20, y, "Nothing yet. Pick a stat with A/D and press W to put a point in.", r.size.x - 40, T["small_fs"], T["text"], 22)
	for k: String in RPG.STATS:
		var a := int(_pending.get(k, 0))
		if a <= 0:
			continue
		var p := RPG.stat(id, k)
		UI.text(ci, T, r.position.x + 20, y, RPG.STAT_NAMES[k], 0, T["label"])
		UI.text(ci, T, r.position.x, y, "%s  >  %s" % [RPG.stat_text(k, p), RPG.stat_text(k, p + a)], 0, T["good"], HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 22)
		y += 30
	# the picked stat, in a few words and its exact rule, so you know what a point buys
	var k: String = RPG.STATS[_stat_index]
	var ab := Rect2(r.position.x + 14, r.end.y - 64 - 128, r.size.x - 28, 120)
	UI.inset(ci, T, ab)
	UI.text(ci, T, ab.position.x + 10, ab.position.y + 6, RPG.STAT_NAMES[k] + ":  " + STAT_SIMPLE[k], T["small_fs"], T["accent"])
	var tr := Rect2(ab.position.x + 10, ab.position.y + 30, ab.size.x - 20, ab.size.y - 36)
	var f := UI.fit(T, STAT_RULES[k], tr.size.x, tr.size.y, [[16, 18.0], [15, 16.0]])
	UI.scroll_text(ci, T, tr, Array(f["lines"]), int(f["fs"]), T["text"], float(f["lh"]), (Time.get_ticks_msec() - _desc_t0) / 1000.0)
	if not _pending.is_empty():
		var ir := Rect2(r.position.x + 14, r.end.y - 58, r.size.x - 28, 44)
		UI.select(ci, T, ir)
		UI.text(ci, T, ir.position.x, ir.position.y + 10, "E  LEVEL UP", 0, T["sel_text"], HORIZONTAL_ALIGNMENT_CENTER, ir.size.x)


const ITEM_ROWS := 12
const MOVE_ROWS := 5
var _desc_t0 := 0
var _page_t0 := 0

func _draw_items() -> void:
	var ci := _cv
	var items := _item_list()
	var inner: float = T["inner"]
	var r := Rect2(14, 16, 360, 568)
	UI.panel(ci, T, r)
	UI.head(ci, T, r.position.x + inner + 10, r.position.y + inner + 6, "ITEMS", T["label"])
	var d := Rect2(382, 16, 384, 568)
	UI.panel(ci, T, d)
	_hl_rects["item_info"] = d.grow(4)
	if items.is_empty():
		UI.text(ci, T, r.position.x + 22, r.position.y + 60, "THE BAG IS EMPTY.", 0, T["dim"])
		return
	var cur := clampi(_index, 0, items.size() - 1)
	var first := clampi(cur - ITEM_ROWS / 2, 0, maxi(0, items.size() - ITEM_ROWS))
	for row in mini(ITEM_ROWS, items.size() - first):
		var i := first + row
		var it: String = items[i]
		var info: Dictionary = RPG.stats["items"].get(it, {})
		var rr := Rect2(r.position.x + 12, r.position.y + 50 + row * 42, r.size.x - 24, 40)
		var sel := i == cur
		if sel:
			UI.select(ci, T, rr)
			_hl_rects["item_row"] = rr.grow(4)
		UI.icon(ci, String(info.get("icon", "")), rr.position.x + 8, rr.position.y + 4, 16, 2.0)
		var col: Color = T["sel_text"] if sel else (T["label"] if info.get("key", false) else T["text"])
		var nm := RPG.item_label(it)
		while UI.width(T, nm) > rr.size.x - 110 and nm.length() > 4:
			nm = nm.left(nm.length() - 2) + "."
		UI.text(ci, T, rr.position.x + 50, rr.position.y + 8, nm, 0, col)
		var wearer := RPG.worn_by(it)
		var right := ("ON " + String(RPG.member(wearer)["name"]).to_upper()) if wearer != "" else "x%d" % int(RPG.items[it])
		UI.text(ci, T, rr.position.x, rr.position.y + 10, right, T["small_fs"], T["good"] if wearer != "" and not sel else col, HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 10)
	if first > 0:
		UI.tri(ci, r.get_center().x, r.position.y + 44, 6, T["dim"], false)
	if first + ITEM_ROWS < items.size():
		UI.tri(ci, r.get_center().x, r.end.y - 12, 6, T["dim"])
	# the picked item, big
	var item: String = items[cur]
	var info: Dictionary = RPG.stats["items"].get(item, {})
	var ir := Rect2(d.position.x + 16, d.position.y + 16, d.size.x - 32, 220)
	# (the WHO WEARS IT? box sits over the picture and the name: they're left out under it, so a
	# long name doesn't show through below the box)
	if not _picking and not _using:
		UI.inset(ci, T, ir)
		UI.icon(ci, String(info.get("icon", "")), ir.get_center().x - 64, ir.get_center().y - 64, 64, 2.0)
	var x := d.position.x + 22
	var y := ir.end.y + 16
	var lines := UI.lines(T, RPG.item_label(item), d.size.x - 44, int(T["head_fs"]))
	for ln in lines:
		if not _picking and not _using:
			UI.head(ci, T, x, y, ln)
		y += 28
	var tag := "NOT FOR FIGHTS"
	var tc: Color = T["dim"]
	match info.get("battle", ""):
		"support":
			tag = "SUPPORT: USE ANY TIME" if _heals(info) else "BATTLE ITEM: SUPPORT"
			tc = T["good"]
		"damage":
			tag = "BATTLE ITEM: DAMAGE"
			tc = T["bad"]
		_:
			if info.get("equip", false):
				var w := RPG.worn_by(item)
				tag = ("WORN BY " + String(RPG.member(w)["name"]).to_upper()) if w != "" else "EQUIP: NOBODY WEARS IT"
				tc = T["good"] if w != "" else T["accent"]
			elif info.get("key", false):
				tag = "KEY ITEM"
				tc = T["accent"]
			elif info.get("arrow", false):
				tag = "AMMO: BEN'S LONGBOW"
				tc = Color(1, 0.8, 0.5)
	UI.text(ci, T, x, y + 4, "%s  -  x%d" % [tag, int(RPG.items[item])], T["small_fs"], tc)
	UI.scroll_text(ci, T, Rect2(x, y + 36, d.size.x - 44, d.end.y - y - 52), Array(UI.lines(T, RPG.item_desc(item), d.size.x - 44)),
		0, T["text"], 24.0, (Time.get_ticks_msec() - _desc_t0) / 1000.0)


# ------------------------------------------------------------------ input

func _process(_delta: float) -> void:
	_cv.queue_redraw()
	if tutorial and allow.is_empty():
		return
	# spending points: W/S add and remove, A/D walk the stats
	var spending := _page != "" and _focus == "stats" and _upgrade_on and RPG.points_of(_page) > 0
	if _just(&"move_up") or _just(&"ui_up"):
		if spending: _spend(1)
		else: _move(-1)
	elif _just(&"crouch") or _just(&"ui_down"):
		if spending: _spend(-1)
		else: _move(1)
	elif _just(&"move_left") or _just(&"ui_left"):
		if spending: _move(-1)
		else: _side(-1)
	elif _just(&"move_right") or _just(&"ui_right"):
		if spending: _move(1)
		else: _side(1)
	elif _just(&"confirm") or _just(&"interact") or _just(&"ui_accept"):
		_ok()
	elif _just(&"attack") and not tutorial:
		_swap_open()
	elif _just(&"back") or _just(&"ui_cancel"):
		_back()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_TAB, KEY_M]:
		get_viewport().set_input_as_handled()
		if not tutorial:
			_back(true)


func _move(d: int) -> void:
	if _swapping:
		_swap_index = wrapi(_swap_index + d, 0, _swap_options().size())
		_redraw()
		return
	if _using:
		_pick_index = wrapi(_pick_index + d, 0, _party_ids().size())
		_redraw()
		return
	if _picking and (not tutorial or "equip" in allow):
		_pick_index = wrapi(_pick_index + d, 0, _party_ids().size() + 1)
		_redraw()
		return
	if tutorial and not ("move" in allow or ("spend" in allow and _page != "")):
		return
	# scrolling is silent: the sound is for picking something (E, Q, a tab)
	if _picking:
		_pick_index = wrapi(_pick_index + d, 0, _party_ids().size() + 1)
		_redraw()
		return
	if _page != "" and _focus == "moves":
		_move_index = wrapi(_move_index + d, 0, maxi(1, _menu_moves(_page).size()))
		_desc_t0 = Time.get_ticks_msec()
	elif _page != "" and _focus == "stats":
		_stat_index = wrapi(_stat_index + d, 0, RPG.STATS.size())
		_desc_t0 = Time.get_ticks_msec()
	elif _page != "":
		return
	elif _zone == "tabs":
		_tab = wrapi(_tab + d, 0, TABS)
		_index = 0
		_desc_t0 = Time.get_ticks_msec()
		Game.play_select()
	elif _tab == 0:
		_index = wrapi(_index + d, 0, maxi(1, _party_rows()))
	else:
		_index = wrapi(_index + d, 0, maxi(1, _item_list().size()))
		_desc_t0 = Time.get_ticks_msec()
	_redraw()


func _side(d: int) -> void:
	if _picking or _using or _swapping:
		return
	if _page != "":
		if _focus == "stats":
			_move(d)
		elif _focus == "" and (not tutorial or "upgrade" in allow):
			_on_moves = not _on_moves
			# hovering is silent
			_redraw()
		return
	if tutorial:
		return
	# D goes over to the tabs, A comes back into the list
	var to := "tabs" if d > 0 else "list"
	if to == _zone:
		return
	_zone = to
	Game.play_select()
	_redraw()


## W puts a point in the picked stat, S takes one back out.
func _spend(d: int) -> void:
	if tutorial and not ("spend" in allow):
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
	# no sound while moving points around: only picking makes one
	_redraw()


func _ok() -> void:
	if _swapping:
		_swap_pick()
		return
	if _page == "" and _zone == "tabs":
		_zone = "list"           # E on a tab goes into it, same as A
		Game.play_select()
		_redraw()
		return
	if _page != "":
		if _focus == "":
			# go into the hovered panel
			if tutorial and not ("upgrade" in allow and not _on_moves):
				return
			_focus = "moves" if _on_moves else "stats"
			_stat_index = 0
			_desc_t0 = Time.get_ticks_msec()
			Game.play_select()
			if not _upgrade_on and not _on_moves:
				_upgrade_on = true
				_redraw()
				upgrade_opened.emit()
			_redraw()
			return
		if _focus == "stats" and not _pending.is_empty():
			RPG.spend(_page, _pending)
			Game.log_beat("menu: %s spent %s" % [_page, _pending])
			_pending = {}
			Game.play_select()
			_redraw()
			leveled.emit(_page)
		return
	if _tab == 1 and _page == "" and not tutorial and _use_item() != "":
		_use_next()
		return
	if _tab == 1 and _page == "" and (not tutorial or "equip" in allow):
		_equip_next()
		return
	if tutorial and not ("open" in allow and _index < _party_ids().size() and RPG.points_of(_party_ids()[_index]) > 0):
		return
	if _tab == 0 and _index >= _party_ids().size() and _index < _party_rows():
		_swap_open()             # the empty row: ADD someone from the bench
		return
	if _tab == 0 and _index < _party_ids().size():
		_page = _party_ids()[_index]
		_pending = {}
		_stat_index = 0
		_on_moves = false
		_focus = ""
		_move_index = 0
		_page_t0 = Time.get_ticks_msec()
		_desc_t0 = Time.get_ticks_msec()
		Game.play_select()
		_redraw()
		picked.emit(_page)


## Items tab, E on something you can wear: a list of who wears it (each with what they wear now, to
## see if it's worth switching), and NOBODY. E puts it on them; whatever they wore comes off.
var _picking := false
var _pick_index := 0

func _equip_item() -> String:
	var items := _item_list()
	if items.is_empty():
		return ""
	var item: String = items[clampi(_index, 0, items.size() - 1)]
	return item if RPG.stats["items"].get(item, {}).get("equip", false) else ""


func _equip_next() -> void:
	var item := _equip_item()
	if item == "":
		return
	if not _picking:
		_picking = true
		var order: Array = _party_ids() + [""]
		# on whoever wears it now, or the first one in the party if nobody does
		_pick_index = maxi(0, order.find(RPG.worn_by(item))) if RPG.worn_by(item) != "" else 0
		Game.play_select()
		_redraw()
		return
	var who: String = (_party_ids() + [""])[_pick_index]
	RPG.equip(item, who)
	_picking = false
	equipped.emit(item, who)
	Game.log_beat("menu: %s on %s" % [item, who if who != "" else "nobody"])
	Game.play_select()
	_redraw()


func _draw_picker() -> void:
	var ci := _cv
	var item := _equip_item()
	var order: Array = _party_ids() + [""]
	var r := Rect2(398, 40, 352, 60 + order.size() * 50)   # up top: Coach talks at the bottom in the walkthrough
	UI.panel(ci, T, r)
	_hl_rects["picker"] = r.grow(4)
	UI.head(ci, T, r.position.x + 18, r.position.y + 14, "WHO WEARS IT?", T["label"])
	for i in order.size():
		var id: String = order[i]
		var rr := Rect2(r.position.x + 12, r.position.y + 50 + i * 50, r.size.x - 24, 46)
		var sel := i == _pick_index
		if sel:
			UI.select(ci, T, rr)
		var col: Color = T["sel_text"] if sel else T["text"]
		var nm := "NOBODY" if id == "" else String(RPG.member(id)["name"]).to_upper()
		UI.text(ci, T, rr.position.x + 10, rr.position.y + 2, nm, 0, col)
		if id != "":
			var w := RPG.worn(id)
			var now := "WEARS: " + (RPG.item_label(w) if w != "" else "NOTHING")
			if w == item:
				now = "WEARS IT NOW"
			UI.text(ci, T, rr.position.x + 10, rr.position.y + 24, now, T["small_fs"], col if sel else T["dim"])


## Items tab, E on a healing item (Banana, potions, Fried Chicken, Hennessy, Adderall...): USE ON WHO?
## lists the party with their bars. E uses one on the picked member: it adds the item's "heal",
## "mana" and "stamina" (the same numbers as in a fight) up to their full bar. If none of it would
## do anything, nothing is used. The list stays open while there are more of the item left.
## Cures (Nausea Tablets) and the revive part of the Banana only matter in a fight: outside one
## nobody is SICK or knocked out.
var _using := false
var _use_flash := ""           # "+5 HP" or "ALREADY FULL" on the picked row, fading out
var _use_flash_row := -1
var _use_flash_t0 := 0

static func _heals(info: Dictionary) -> bool:
	return String(info.get("battle", "")) == "support" and (int(info.get("heal", 0)) > 0 or int(info.get("mana", 0)) > 0 or int(info.get("stamina", 0)) > 0)


func _use_item() -> String:
	if _tab != 1 or _page != "":
		return ""
	var items := _item_list()
	if items.is_empty():
		return ""
	var item: String = items[clampi(_index, 0, items.size() - 1)]
	return item if _heals(RPG.stats["items"].get(item, {})) else ""


## What the item would give this member now: [hp, mana, stamina], each cut to what's missing.
func _use_gain(item: String, id: String) -> Array:
	var info: Dictionary = RPG.stats["items"].get(item, {})
	return [
		mini(int(info.get("heal", 0)), RPG.pool_of(id, "hp") - RPG.hp_now(id)),
		mini(int(info.get("mana", 0)), RPG.pool_of(id, "mana") - RPG.mana_now(id)),
		mini(int(info.get("stamina", 0)), RPG.pool_of(id, "stamina") - RPG.sta_now(id)),
	]


func _use_next() -> void:
	var item := _use_item()
	if item == "":
		return
	if not _using:
		_using = true
		_use_flash = ""
		# start on whoever is missing the most of what it gives
		_pick_index = 0
		var best := 0
		for i in _party_ids().size():
			var g := _use_gain(item, _party_ids()[i])
			var tot: int = g[0] + g[1] + g[2]
			if tot > best:
				best = tot
				_pick_index = i
		Game.play_select()
		_redraw()
		return
	var id: String = _party_ids()[_pick_index]
	var g := _use_gain(item, id)
	_use_flash_row = _pick_index
	_use_flash_t0 = Time.get_ticks_msec()
	if g[0] <= 0 and g[1] <= 0 and g[2] <= 0:
		_use_flash = "ALREADY FULL"
		Game.play_select()
		_redraw()
		return
	RPG.use_item(item)
	var parts: Array = []
	if g[0] > 0:
		RPG.set_hp(id, RPG.hp_now(id) + g[0])
		parts.append("+%d HP" % g[0])
	if g[1] > 0:
		RPG.set_mana(id, RPG.mana_now(id) + g[1])
		parts.append("+%d MANA" % g[1])
	if g[2] > 0:
		RPG.set_stamina(id, RPG.sta_now(id) + g[2])
		parts.append("+%d STA" % g[2])
	_use_flash = "  ".join(parts)
	Game.log_beat("menu: %s on %s (%s)" % [item, id, _use_flash])
	Game.play_select()
	if not RPG.items.has(item):
		# used the last one: the list closes and the cursor stays where the item was
		_using = false
		_index = clampi(_index, 0, maxi(0, _item_list().size() - 1))
		_desc_t0 = Time.get_ticks_msec()
	_redraw()


func _draw_use_picker() -> void:
	var ci := _cv
	var item := _use_item()
	var ids := _party_ids()
	var rh := 104.0
	var r := Rect2(398, 40, 352, 60 + ids.size() * rh)
	UI.panel(ci, T, r)
	_hl_rects["picker"] = r.grow(4)
	UI.head(ci, T, r.position.x + 18, r.position.y + 14, "USE ON WHO?", T["label"])
	for i in ids.size():
		var id: String = ids[i]
		var rr := Rect2(r.position.x + 12, r.position.y + 50 + i * rh, r.size.x - 24, rh - 4)
		var sel := i == _pick_index
		if sel:
			UI.select(ci, T, rr)
		var col: Color = T["sel_text"] if sel else T["text"]
		UI.portrait(ci, T, id, Rect2(rr.position.x + 8, rr.position.y + 8, 56, 56))
		var x := rr.position.x + 74
		UI.text(ci, T, x, rr.position.y + 4, String(RPG.member(id)["name"]).to_upper(), 0, col)
		var g := _use_gain(item, id)
		var t := (Time.get_ticks_msec() - _use_flash_t0) / 1000.0
		var flashing := _use_flash != "" and i == _use_flash_row and t < 1.4
		if g[0] <= 0 and g[1] <= 0 and g[2] <= 0 and not flashing:
			UI.text(ci, T, rr.position.x, rr.position.y + 6, "FULL", T["small_fs"], col if sel else T["dim"], HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 10)
		var lh := 18.0 if RPG.on_power(id) else 22.0
		_pools(x, rr.position.y + 40, rr.size.x - 86, id, lh)
		# what the last E did, floating up and fading over the row
		# (on the name line, where FULL goes, so it never covers the numbers)
		if flashing:
			var a := clampf(1.6 - t * 1.2, 0.0, 1.0)
			var fc: Color = T["accent"] if _use_flash == "ALREADY FULL" else T["good"]
			UI.text(ci, T, rr.position.x, rr.position.y + 6 - t * 6.0, _use_flash, T["small_fs"], Color(fc, a), HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 10)


func _back(close_all := false) -> void:
	if tutorial:
		return
	Game.play_select()
	if _swapping and not close_all:
		_swapping = false
		_redraw()
		return
	if _picking and not close_all:
		_picking = false
		_redraw()
		return
	if _using and not close_all:
		_using = false
		_redraw()
		return
	if _page != "" and _focus != "" and not close_all:
		_focus = ""              # out of the panel, back to picking STATS or MOVES
		_pending = {}            # backing out drops points that weren't confirmed
		_redraw()
		return
	if _page != "" and not close_all:
		_page = ""
		_pending = {}
		_redraw()
		return
	closed.emit()
	queue_free()


func _just(action: StringName) -> bool:
	return Input.is_action_just_pressed(action)


# ------------------------------------------------------------------ swapping (once Martin leads)

var _swapping := false
var _swap_index := 0


## Who the picked row can become: everyone on the bench, and for a filled row "" (BENCH them).
func _swap_options() -> Array:
	var out: Array = RPG.bench()
	if _index < _party_ids().size():
		out.append("")
	return out


func _swap_open() -> void:
	if not RPG.martin_leads() or _tab != 0 or _page != "" or _zone != "list" or _swapping:
		return
	if _index < _party_ids().size() and _party_ids()[_index] == RPG.LEADER:
		return                   # Martin leads, always
	if _index >= _party_rows():
		return
	_swapping = true
	_swap_index = 0
	Game.play_select()
	_redraw()


func _swap_pick() -> void:
	var opts := _swap_options()
	if opts.is_empty():
		_swapping = false
		return
	var who: String = opts[clampi(_swap_index, 0, opts.size() - 1)]
	var out: String = _party_ids()[_index] if _index < _party_ids().size() else ""
	if RPG.swap_member(out, who):
		Game.log_beat("menu: party %s -> %s" % [out if out != "" else "(empty)", who if who != "" else "(bench)"])
	_swapping = false
	_index = clampi(_index, 0, maxi(0, _party_rows() - 1))
	Game.play_select()
	_redraw()


func _draw_swap() -> void:
	var ci := _cv
	var opts := _swap_options()
	var filled := _index < _party_ids().size()
	var rh := 92.0
	var r := Rect2(398, 40, 352, 60 + maxi(1, opts.size()) * rh)
	ci.draw_rect(Rect2(14, 16, 752, 568), Color(0, 0, 0, 0.45))
	UI.panel(ci, T, r)
	_hl_rects["picker"] = r.grow(4)
	var title := "ADD WHO?"
	if filled:
		title = "SWAP " + String(RPG.member(_party_ids()[_index])["name"]).to_upper() + " FOR"
	UI.head(ci, T, r.position.x + 18, r.position.y + 14, title, T["label"])
	for i in opts.size():
		var id: String = opts[i]
		var rr := Rect2(r.position.x + 12, r.position.y + 50 + i * rh, r.size.x - 24, rh - 4)
		var sel := i == _swap_index
		if sel:
			UI.select(ci, T, rr)
		var col: Color = T["sel_text"] if sel else T["text"]
		if id == "":
			UI.text(ci, T, rr.position.x + 10, rr.position.y + 8, "BENCH THEM", 0, col)
			UI.text(ci, T, rr.position.x + 10, rr.position.y + 34, "THEY WAIT ON THE BENCH,", T["small_fs"], col if sel else T["dim"])
			UI.text(ci, T, rr.position.x + 10, rr.position.y + 54, "THE ROW STAYS EMPTY", T["small_fs"], col if sel else T["dim"])
			continue
		UI.portrait(ci, T, id, Rect2(rr.position.x + 8, rr.position.y + 8, 56, 56))
		var x := rr.position.x + 74
		UI.text(ci, T, x, rr.position.y + 4, String(RPG.member(id)["name"]).to_upper(), 0, col)
		UI.text(ci, T, rr.position.x, rr.position.y + 6, "LV %d" % RPG.level_of(id), T["small_fs"], col if sel else T["dim"], HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 10)
		_pools(x, rr.position.y + 36, rr.size.x - 86, id, 18.0)
