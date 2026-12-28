extends CanvasLayer
## A shop (Dr. Godwin's, for now), in the NIGHT SHIFT look like the TAB menu. Opened from a thing in
## the level with "shop": [[item, price], ...] (data/gssm_level.json), prices in Silver Coins.
## Right: the shopkeeper's goods, each with its icon and price; W/S scrolls them.
## Left (Martin: "like in Undertale, on the left the guy selling you the stuff"): the shopkeeper behind
## his counter, breathing, close up, and what he just said under him; then the picked item, what it does
## and how many you already have. He talks when you come in, when you buy and when you can't pay
## ("keeper_lines" in the level data: hello / thanks / poor, a random one of each).
## Underneath the goods: your silver, and a line that says what just happened.
## A/D switches between BUY and SELL (Martin: "have a menu for SELLING stuff to him"). SELL lists your
## bag: what he takes ("buys" in the level data: [[item, silver], ...]) with what he pays, and the rest
## greyed out (keys, notes, quest things: he won't take them).
## E buys or sells one, Q / Esc / TAB leaves. Some goods are limited (a 3rd number in the "shop" entry:
## how many you can ever buy here, kept in RPG.shop_bought); the list says how many are LEFT, then
## SOLD OUT (Martin: "only 1 Hennessy ... 1 banana as well"). The rest never run out. Buying and selling both ask first
## in a pop-up box over the shop (Martin: "a confirmation pop up when buying / selling stuff ... a pop up
## box, not just text along the bottom"): the item, the price, YES / NO picked with A/D or W/S, E to
## choose, Q for no. An item someone wears shows WORN BY <NAME> in the list and in the box
## (Martin: "make sure if there is an equipable item it says WORN BY NAME ... and ask to confirm").
## E does nothing until it's been let go once since the shop opened, so the E that opened it can't buy.

signal closed

const UI := preload("res://scripts/ui/night_ui.gd")
const ROWS := 9

var title := "SHOP"
var goods: Array = []          # [[item name, price, (limit)], ...]
var shop_id := ""              # the shop thing's id (what its limits are counted under)
var buys: Array = []           # [[item name, what he pays], ...]
var _mode := "buy"             # or "sell"
var learned_spell := false     # bought a spell: the shop closes and Ghost COC tells him about it (level.gd)
var learned_passive := ""      # bought a passive spell ("light"): the shop closes and Sanjeev tries it (level.gd)
var _confirm: Array = []       # the pop-up: ["buy" or "sell", item, price] waiting on YES or NO
var _yes := true               # the pop-up's pick (A/D or W/S moves it)
var _confirm_t0 := 0           # when it popped up (it grows in)
var _armed := false            # E has been let go since the shop opened (the press that opened it can't buy)
var keeper := ""               # what he's called over his lines ("DR. GODWIN")
var keeper_lines: Dictionary = {}   # {"hello": [...], "thanks": [...], "poor": [...]}
# the close-up: the room's background behind him, his breathing frames, the animated counter in front
var portrait := "res://assets/gssm/godwin_portrait.png"
var stage_bg := "res://assets/gssm/bg_godwin_class.png"
var stage_art := "res://assets/enemies/godwin_stand.png"
var stage_over := "res://assets/gssm/godwin_counter_over.png"
var stage_crop := Rect2(102, 59, 52, 35)      # of the 256 x 150 room: him, close (Martin: "zoom in on him")
var stage_feet := Vector2(128, 117.5)        # where he stands in it (room pixels)
var _say := ""
var _say_t0 := 0
var _index := 0
var _note := ""
var _note_col := Color.WHITE
var _note_t := 0
var _desc_t0 := 0
var _age := 0.0
var _cv: Control
var T: Dictionary = UI.PAL


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cv = Control.new()
	_cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cv.size = Vector2(1024, 600)
	_cv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cv.draw.connect(_paint)
	add_child(_cv)
	_desc_t0 = Time.get_ticks_msec()
	_talk("hello")


## He says a random one of his lines of that kind, typed out.
func _talk(kind: String) -> void:
	var opts: Array = keeper_lines.get(kind, [])
	if opts.is_empty():
		return
	_say = String(opts[randi() % opts.size()])
	_say_t0 = Time.get_ticks_msec()


## The list on the right: [[item, price], ...]; in SELL a price of -1 means he won't take it.
func _list() -> Array:
	if _mode == "buy":
		return goods
	var pays := {}
	for b in buys:
		pays[String(b[0])] = int(b[1])
	var out: Array = []
	for it: String in RPG.items:
		if int(RPG.items[it]) > 0:
			out.append([it, pays.get(it, -1)])
	out.sort_custom(func(a, b): return int(a[1] >= 0) > int(b[1] >= 0))
	return out


## How many more of goods row i you can buy here: -1 = no limit.
func _left(i: int) -> int:
	if i < 0 or i >= goods.size() or goods[i].size() < 3:
		return -1
	var key := "%s/%s" % [shop_id, String(goods[i][0])]
	return maxi(0, int(goods[i][2]) - int(RPG.shop_bought.get(key, 0)))


func _info(item: String) -> Dictionary:
	return RPG.stats["items"].get(item, {})


# ------------------------------------------------------------------ drawing

func _paint() -> void:
	var ci := _cv
	ci.draw_rect(Rect2(0, 0, 1024, 600), Color(0.01, 0.01, 0.03, 0.82))
	var lst := _list()
	var cur := clampi(_index, 0, maxi(0, lst.size() - 1))
	var item: String = lst[cur][0] if not lst.is_empty() else ""
	var info := _info(item)

	# left: the shopkeeper close up, what he says, then the picked item
	var d := Rect2(14, 16, 400, 568)
	UI.panel(ci, T, d)
	var st := Rect2(d.position.x + 16, d.position.y + 16, d.size.x - 32, 246)
	UI.inset(ci, T, st)
	_paint_stage(ci, st.grow(-4))
	var x := d.position.x + 22
	var y := st.end.y + 12
	if keeper != "":
		UI.text(ci, T, x, y, keeper, T["small_fs"], T["label"])
	var shown := _say.substr(0, int((Time.get_ticks_msec() - _say_t0) / 1000.0 * 45.0))
	var sy := y + 22
	for ln in UI.lines(T, shown, d.size.x - 44):
		UI.text(ci, T, x, sy, ln, 0, T["text"])
		sy += 24
	# his lines get as much room as his longest one needs (the rest goes to the item's description)
	y += 22 + 24 * _say_rows(d.size.x - 44) + 14
	ci.draw_rect(Rect2(x, y - 8, d.size.x - 44, 2), T["dim"] * Color(1, 1, 1, 0.5))
	if item == "":
		UI.text(ci, T, x, y + 4, "NOTHING TO SELL.", 0, T["dim"])
		_paint_right(ci, lst, cur)
		return
	UI.icon(ci, String(info.get("icon", "")), x, y + 2, 16, 2.0)
	for ln in UI.lines(T, item.to_upper(), d.size.x - 90, int(T["head_fs"])):
		UI.head(ci, T, x + 44, y + 4, ln)
		y += 28
	y += 6
	var tag := "NOT FOR FIGHTS"
	var tc: Color = T["dim"]
	match info.get("battle", ""):
		"support":
			tag = "BATTLE ITEM: SUPPORT"
			tc = T["good"]
		"damage":
			tag = "BATTLE ITEM: DAMAGE"
			tc = T["bad"]
		_:
			if info.get("arrow", false):
				tag = "AMMO: BEN'S LONGBOW"
				tc = Color(1, 0.8, 0.5)
			elif info.has("spell"):
				tag = "SPELL: SANJEEV"
				tc = Color(0.8, 0.6, 1.0)
			elif info.has("passive"):
				tag = "PASSIVE SPELL: SANJEEV"
				tc = Color(1.0, 0.85, 0.45)
	UI.text(ci, T, x, y + 4, tag, T["small_fs"], tc)
	# the description: in the normal size if it fits, else the small one, so a long one (a spell
	# scroll) shows whole instead of scrolling
	var dr := Rect2(x, y + 30, d.size.x - 44, d.end.y - y - 80)
	var desc := String(info.get("desc", ""))
	var dfs := 0
	var dlh := 24.0
	var dl := UI.lines(T, desc, dr.size.x)
	if dl.size() * dlh > dr.size.y + 4:
		dfs = int(T["small_fs"])
		dlh = 20.0
		dl = UI.lines(T, desc, dr.size.x, dfs)
	UI.scroll_text(ci, T, dr, Array(dl), dfs, T["text"], dlh, (Time.get_ticks_msec() - _desc_t0) / 1000.0)
	if info.has("spell") or info.has("passive"):
		# a spell isn't carried: say whether Sanjeev knows it yet
		var knows := RPG.spells_learned.has(item)
		UI.text(ci, T, x, d.end.y - 44, "SANJEEV", T["small_fs"], T["dim"])
		UI.text(ci, T, x, d.end.y - 46, "KNOWS IT" if knows else "NEW", 0, T["good"] if knows else T["text"], HORIZONTAL_ALIGNMENT_RIGHT, d.size.x - 44)
	else:
		var have := int(RPG.items.get(item, 0))
		UI.text(ci, T, x, d.end.y - 44, "YOU HAVE", T["small_fs"], T["dim"])
		UI.text(ci, T, x, d.end.y - 46, "x%d" % have, 0, T["text"], HORIZONTAL_ALIGNMENT_RIGHT, d.size.x - 44)

	_paint_right(ci, lst, cur)


## How many lines his longest line takes (at least 1, at most 3, as before).
func _say_rows(w: float) -> int:
	var n := 1
	for k: String in keeper_lines:
		for line in keeper_lines[k]:
			n = maxi(n, UI.lines(T, String(line), w).size())
	return mini(n, 3)


## Right: the BUY / SELL tabs and the list; under it your silver, what just happened and the keys.
func _paint_right(ci: CanvasItem, lst: Array, cur: int) -> void:
	var r := Rect2(422, 16, 588, 448)
	UI.panel(ci, T, r)
	var inner: float = T["inner"]
	UI.head(ci, T, r.position.x + inner + 10, r.position.y + inner + 6, title, T["label"])
	var tx := r.end.x - inner - 14
	for tab in ["SELL", "BUY"]:
		var tw := UI.width(T, String(tab))
		tx -= tw + 24
		var on: bool = String(tab).to_lower() == _mode
		var tr := Rect2(tx - 10, r.position.y + inner + 2, tw + 20, 30)
		if on:
			UI.select(ci, T, tr)
		UI.text(ci, T, tx, r.position.y + inner + 6, tab, 0, T["sel_text"] if on else T["dim"])
	var first := clampi(cur - ROWS / 2, 0, maxi(0, lst.size() - ROWS))
	for row in mini(ROWS, lst.size() - first):
		var i := first + row
		var it: String = lst[i][0]
		var price := int(lst[i][1])
		var rr := Rect2(r.position.x + 12, r.position.y + 50 + row * 42, r.size.x - 24, 40)
		var sel := i == cur
		if sel:
			UI.select(ci, T, rr)
		var left := _left(i) if _mode == "buy" else -1
		var ok := (RPG.silver >= price and left != 0) if _mode == "buy" else price >= 0
		UI.icon(ci, String(_info(it).get("icon", "")), rr.position.x + 8, rr.position.y + 4, 16, 2.0)
		var col: Color = T["sel_text"] if sel else (T["text"] if ok else T["dim"])
		var nm := it.to_upper()
		if _mode == "sell":
			nm += "  x%d" % int(RPG.items.get(it, 0))
		UI.text(ci, T, rr.position.x + 50, rr.position.y + 8, nm, 0, col)
		if left > 0:
			UI.text(ci, T, rr.position.x + 58 + UI.width(T, nm), rr.position.y + 10, "%d LEFT" % left,
				T["small_fs"], T["dim"] if not sel else T["sel_text"])
		var wearer := RPG.worn_by(it) if _mode == "sell" else ""
		if wearer != "":
			UI.text(ci, T, rr.position.x + 58 + UI.width(T, nm), rr.position.y + 10, "WORN BY %s" % wearer.to_upper(),
				T["small_fs"], T["accent"])
		if _mode == "buy" and RPG.spells_learned.has(it):
			# a spell is bought once: Sanjeev knows it now, no price
			var kw := UI.width(T, "OWNED", T["small_fs"])
			UI.text(ci, T, rr.end.x - 14 - kw, rr.position.y + 10, "OWNED", T["small_fs"], T["good"])
			continue
		if left == 0:
			var sw := UI.width(T, "SOLD OUT", T["small_fs"])
			UI.text(ci, T, rr.end.x - 14 - sw, rr.position.y + 10, "SOLD OUT", T["small_fs"], T["bad"])
			continue
		if price < 0:
			var nw := UI.width(T, "WON'T BUY", T["small_fs"])
			UI.text(ci, T, rr.end.x - 14 - nw, rr.position.y + 10, "WON'T BUY", T["small_fs"], T["dim"])
			continue
		var pw := UI.width(T, str(price))
		var pc: Color = T["accent"] if ok else T["bad"]
		if _mode == "sell":
			pc = T["good"]
		UI.text(ci, T, rr.end.x - 14 - pw, rr.position.y + 8, str(price), 0, pc)
		UI.icon(ci, "silver", rr.end.x - 54 - pw, rr.position.y + 4, 16, 2.0)
	if first > 0:
		UI.tri(ci, r.get_center().x, r.position.y + 44, 6, T["dim"], false)
	if first + ROWS < lst.size():
		UI.tri(ci, r.get_center().x, r.end.y - 12, 6, T["dim"])

	# under it: your silver, what just happened, the keys
	var b := Rect2(422, 472, 588, 112)
	UI.panel(ci, T, b)
	UI.icon(ci, "silver", b.position.x + 18, b.position.y + 16, 16, 2.0)
	UI.text(ci, T, b.position.x + 60, b.position.y + 20, "YOUR SILVER", 0, T["label"])
	UI.text(ci, T, b.position.x, b.position.y + 20, str(RPG.silver), 0, T["text"], HORIZONTAL_ALIGNMENT_RIGHT, b.size.x - 20)
	if _note != "" and Time.get_ticks_msec() - _note_t < 2500:
		UI.text(ci, T, b.position.x + 18, b.position.y + 54, _note, 0, _note_col)
	var keys := "W/S  BROWSE     A/D  BUY / SELL     E  %s     Q  LEAVE" % _mode.to_upper()
	if not _confirm.is_empty():
		keys = "A/D  YES / NO     E  CHOOSE     Q  NO"
	UI.text(ci, T, b.position.x + 18, b.end.y - 30, keys, T["small_fs"], T["dim"])
	if not _confirm.is_empty():
		_paint_confirm(ci)


## The pop-up: the whole shop dimmed, a box in the middle with the item, what it costs (or what he
## pays), what you'd have left, and YES / NO.
func _paint_confirm(ci: CanvasItem) -> void:
	var selling := String(_confirm[0]) == "sell"
	var item := String(_confirm[1])
	var price := int(_confirm[2])
	var info := _info(item)
	var k := clampf((Time.get_ticks_msec() - _confirm_t0) / 90.0, 0.0, 1.0)
	ci.draw_rect(Rect2(0, 0, 1024, 600), Color(0, 0, 0, 0.55 * k))
	var w := 520.0
	var wearer := RPG.worn_by(item) if selling and int(RPG.items.get(item, 0)) <= 1 else ""
	var h := 262.0 + (30.0 if wearer != "" else 0.0)
	var full := Rect2(512 - w / 2, 300 - h / 2, w, h)
	var r := Rect2(full.get_center() - full.size * (0.85 + 0.15 * k) / 2, full.size * (0.85 + 0.15 * k))
	UI.panel(ci, T, r)
	if k < 1.0:
		return
	var x := r.position.x + 28
	var y := r.position.y + 22
	UI.head(ci, T, x, y, "SELL THIS?" if selling else "BUY THIS?", T["label"])
	y += 42
	# the item: its icon big, its name
	UI.inset(ci, T, Rect2(x, y, 60, 60))
	UI.icon(ci, String(info.get("icon", "")), x + 6, y + 6, 16, 3.0)
	var ny := y + 4
	var nl := UI.lines(T, item.to_upper(), w - 130, int(T["head_fs"]))
	if nl.size() == 1:
		ny += 14
	for ln in nl:
		UI.head(ci, T, x + 76, ny, ln)
		ny += 28
	y += 76
	# the price, and the silver you'd have after
	var after := RPG.silver + price if selling else RPG.silver - price
	UI.text(ci, T, x, y, "HE PAYS" if selling else "PRICE", 0, T["dim"])
	UI.icon(ci, "silver", r.end.x - 28 - 40 - UI.width(T, str(price)), y - 4, 16, 2.0)
	UI.text(ci, T, x, y, str(price), 0, T["good"] if selling else T["accent"], HORIZONTAL_ALIGNMENT_RIGHT, w - 56)
	y += 28
	UI.text(ci, T, x, y, "SILVER AFTER", T["small_fs"], T["dim"])
	UI.text(ci, T, x, y, "%d  >  %d" % [RPG.silver, after], T["small_fs"], T["text"], HORIZONTAL_ALIGNMENT_RIGHT, w - 56)
	y += 28
	if wearer != "":
		UI.text(ci, T, x, y, "%s IS WEARING IT. IT COMES OFF." % wearer.to_upper(), T["small_fs"], T["bad"])
		y += 30
	# YES / NO
	var bw := 150.0
	var by := r.end.y - 58
	for i in 2:
		var label := "YES" if i == 0 else "NO"
		var br := Rect2(r.get_center().x - bw - 16 + i * (bw + 32), by, bw, 38)
		var on := _yes == (i == 0)
		if on:
			UI.select(ci, T, br)
		else:
			UI.inset(ci, T, br)
		UI.text(ci, T, br.position.x, br.position.y + 7, label, 0, T["sel_text"] if on else T["dim"], HORIZONTAL_ALIGNMENT_CENTER, bw)


## The room behind him, him breathing (his idle frames, 0.38 s each, as in the room), and the counter's
## animated layer in front (its experiments moving), all cut to stage_crop and blown up to fill r.
func _paint_stage(ci: CanvasItem, r: Rect2) -> void:
	# a painted close-up if there is one (Godwin's: a Diffus portrait in front of his whiteboard,
	# pixelated, 4 breathing frames side by side, 0.38 s each)
	var pt := UI.tex(portrait)
	if pt:
		var fw := pt.get_width() / 4.0
		var f := int(Time.get_ticks_msec() / 380) % 4
		ci.draw_texture_rect_region(pt, r, Rect2(f * fw, 0, fw, pt.get_height()))
		return
	var k := r.size.x / stage_crop.size.x
	var bg := UI.tex(stage_bg)
	if bg:
		ci.draw_texture_rect_region(bg, r, stage_crop)
	var art := UI.tex(stage_art)
	if art:
		var f := int(Time.get_ticks_msec() / 380) % 4
		var s := k * 0.6875                      # his 2.75 in a room shown at 4
		var pos := r.position + (stage_feet - stage_crop.position) * k + Vector2(-48, -98) * s
		var dst := Rect2(pos, Vector2(96, 100) * s)
		var cut := dst.intersection(r)             # his legs go below the counter: keep him inside the frame
		var src := Rect2(f * 96 + (cut.position.x - dst.position.x) / s, (cut.position.y - dst.position.y) / s,
			cut.size.x / s, cut.size.y / s)
		ci.draw_texture_rect_region(art, cut, src)
	var ov := UI.tex(stage_over)
	if ov:
		var n := int(ov.get_width() / 256)
		var g := int(Time.get_ticks_msec() / 143) % maxi(1, n)
		ci.draw_texture_rect_region(ov, r, Rect2(stage_crop.position + Vector2(g * 256, 0), stage_crop.size))


# ------------------------------------------------------------------ input

func _process(delta: float) -> void:
	_age += delta
	_cv.queue_redraw()
	var n := _list().size()
	if not _armed:
		# the E (or Enter) that opened the shop has to come up first
		_armed = not (_held(&"confirm") or _held(&"interact") or _held(&"ui_accept"))
		return
	if not _confirm.is_empty():
		if _just(&"move_left") or _just(&"move_right") or _just(&"ui_left") or _just(&"ui_right") \
				or _just(&"move_up") or _just(&"ui_up") or _just(&"crouch") or _just(&"ui_down"):
			_yes = not _yes
			Game.play_select()
		elif _just(&"confirm") or _just(&"interact") or _just(&"ui_accept"):
			if Time.get_ticks_msec() - _confirm_t0 < 150:
				return   # not on the same mash that opened it
			var c := _confirm
			_confirm = []
			if not _yes:
				Game.play_select()
			elif String(c[0]) == "buy":
				_buy_now(String(c[1]), int(c[2]))
			else:
				_sell_now(String(c[1]), int(c[2]))
		elif _just(&"back") or _just(&"ui_cancel"):
			_confirm = []
			Game.play_select()
		return
	if _just(&"move_left") or _just(&"move_right") or _just(&"ui_left") or _just(&"ui_right"):
		_mode = "sell" if _mode == "buy" else "buy"
		_index = 0
		_desc_t0 = Time.get_ticks_msec()
		Game.play_select()
		if _mode == "sell":
			_talk("sell")
	elif n > 0 and (_just(&"move_up") or _just(&"ui_up")):
		_index = wrapi(_index - 1, 0, n)
		_desc_t0 = Time.get_ticks_msec()
	elif n > 0 and (_just(&"crouch") or _just(&"ui_down")):
		_index = wrapi(_index + 1, 0, n)
		_desc_t0 = Time.get_ticks_msec()
	elif n > 0 and (_just(&"confirm") or _just(&"interact") or _just(&"ui_accept")):
		if _age > 0.25:
			if _mode == "buy":
				_buy()
			else:
				_sell()
	elif _just(&"back") or _just(&"ui_cancel"):
		_leave()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_TAB, KEY_M, KEY_Q]:
		get_viewport().set_input_as_handled()
		if not _confirm.is_empty():
			_confirm = []   # Q: don't sell it
			Game.play_select()
			return
		_leave()


func _buy() -> void:
	_index = clampi(_index, 0, goods.size() - 1)
	var item: String = goods[_index][0]
	var price := int(goods[_index][1])
	_note_t = Time.get_ticks_msec()
	# a spell is sold once: after that it's OWNED, whatever silver you have
	var info: Dictionary = RPG.stats["items"].get(item, {})
	if (info.has("spell") or info.has("passive")) and RPG.spells_learned.has(item):
		_note = "SANJEEV ALREADY KNOWS THAT ONE."
		_note_col = T["bad"]
		return
	if _left(_index) == 0:
		_note = "SOLD OUT."
		_note_col = T["bad"]
		_talk("soldout")
		return
	if RPG.silver < price:
		_note = "NOT ENOUGH SILVER."
		_note_col = T["bad"]
		_talk("poor")
		return
	_ask("buy", item, price)


## Opens the pop-up (YES picked).
func _ask(kind: String, item: String, price: int) -> void:
	_confirm = [kind, item, price]
	_yes = true
	_confirm_t0 = Time.get_ticks_msec()
	Game.play_select()


## YES in the pop-up: pay and take it.
func _buy_now(item: String, price: int) -> void:
	_note_t = Time.get_ticks_msec()
	var info: Dictionary = RPG.stats["items"].get(item, {})
	if RPG.silver < price:
		return
	# a passive spell (PASSIVE LIGHT): always on, no spell slot, nothing to prepare
	if info.has("passive"):
		RPG.silver -= price
		RPG.learn_passive(item)        # (saves)
		Game.play_select()
		Game.log_beat("shop: learned %s for %d" % [item, price])
		_note = "SANJEEV LEARNED %s!" % item.to_upper()
		_note_col = T["good"]
		learned_passive = String(info["passive"])
		_leave()   # out of the menu: Sanjeev tries it out (sac_story.gd "passive_light")
		return
	# a spell (Dr. Godwin's): Sanjeev learns it instead of it going in the bag
	if RPG.stats["items"].get(item, {}).has("spell"):
		if RPG.spells_learned.has(item):
			_note = "SANJEEV ALREADY KNOWS THAT ONE."
			_note_col = T["bad"]
			return
		RPG.silver -= price
		RPG.learn_spell(item)          # (saves)
		Game.play_select()
		Game.log_beat("shop: learned %s for %d" % [item, price])
		_note = "SANJEEV LEARNED %s!" % item.to_upper()
		_note_col = T["good"]
		learned_spell = true
		_leave()   # out of the menu: Ghost COC has something to say (sac_story.gd "spell_bought")
		return
	RPG.silver -= price
	var key := "%s/%s" % [shop_id, item]
	RPG.shop_bought[key] = int(RPG.shop_bought.get(key, 0)) + 1
	RPG.add_item(item, 1)          # (saves)
	Game.play_select()
	Game.log_beat("shop: bought %s for %d" % [item, price])
	_note = "BOUGHT 1 %s." % item.to_upper()
	_note_col = T["good"]
	_talk("thanks")


func _sell() -> void:
	var lst := _list()
	_index = clampi(_index, 0, lst.size() - 1)
	var item: String = lst[_index][0]
	var price := int(lst[_index][1])
	_note_t = Time.get_ticks_msec()
	if price < 0:
		_note = "HE WON'T BUY THAT."
		_note_col = T["bad"]
		_talk("nobuy")
		return
	_ask("sell", item, price)


func _sell_now(item: String, price: int) -> void:
	_note_t = Time.get_ticks_msec()
	if RPG.worn_by(item) != "" and int(RPG.items.get(item, 0)) <= 1:
		RPG.equip(item, "")   # the last one, off whoever wore it
	RPG.use_item(item)
	RPG.add_item("Silver", price)  # (saves)
	Game.play_select()
	Game.log_beat("shop: sold %s for %d" % [item, price])
	_note = "SOLD 1 %s FOR %d SILVER." % [item.to_upper(), price]
	_note_col = T["good"]
	_talk("sold")
	_index = clampi(_index, 0, maxi(0, _list().size() - 1))


func _leave() -> void:
	Game.play_select()
	closed.emit()
	queue_free()


func _held(action: StringName) -> bool:
	return InputMap.has_action(action) and Input.is_action_pressed(action)


func _just(action: StringName) -> bool:
	return InputMap.has_action(action) and Input.is_action_just_pressed(action)
