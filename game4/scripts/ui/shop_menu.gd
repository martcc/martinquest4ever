extends CanvasLayer
## A shop (Dr. Godwin's, for now), in the NIGHT SHIFT look like the TAB menu. Opened from a thing in
## the level with "shop": [[item, price], ...] (data/gssm_level.json), prices in Silver Coins.
## Right: the shopkeeper's goods, each with its icon and price; W/S scrolls them.
## Left: the picked item big, with what it does and how many you already have.
## Underneath the goods: your silver, and a line that says what just happened.
## E buys one, Q / Esc / TAB leaves. Stock never runs out.

signal closed

const UI := preload("res://scripts/ui/night_ui.gd")
const ROWS := 9

var title := "SHOP"
var goods: Array = []          # [[item name, price], ...]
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


func _info(item: String) -> Dictionary:
	return RPG.stats["items"].get(item, {})


# ------------------------------------------------------------------ drawing

func _paint() -> void:
	var ci := _cv
	ci.draw_rect(Rect2(0, 0, 1024, 600), Color(0.01, 0.01, 0.03, 0.82))
	if goods.is_empty():
		return
	var cur := clampi(_index, 0, goods.size() - 1)
	var item: String = goods[cur][0]
	var info := _info(item)

	# left: the picked item, big
	var d := Rect2(14, 16, 400, 568)
	UI.panel(ci, T, d)
	var ir := Rect2(d.position.x + 16, d.position.y + 16, d.size.x - 32, 200)
	UI.inset(ci, T, ir)
	UI.icon(ci, String(info.get("icon", "")), ir.get_center().x - 64, ir.get_center().y - 64, 64, 2.0)
	var x := d.position.x + 22
	var y := ir.end.y + 16
	for ln in UI.lines(T, item.to_upper(), d.size.x - 44, int(T["head_fs"])):
		UI.head(ci, T, x, y, ln)
		y += 28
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
	UI.text(ci, T, x, y + 4, tag, T["small_fs"], tc)
	UI.scroll_text(ci, T, Rect2(x, y + 36, d.size.x - 44, d.end.y - y - 100),
		Array(UI.lines(T, String(info.get("desc", "")), d.size.x - 44)), 0, T["text"], 24.0,
		(Time.get_ticks_msec() - _desc_t0) / 1000.0)
	var have := int(RPG.items.get(item, 0))
	UI.text(ci, T, x, d.end.y - 44, "YOU HAVE", T["small_fs"], T["dim"])
	UI.text(ci, T, x, d.end.y - 46, "x%d" % have, 0, T["text"], HORIZONTAL_ALIGNMENT_RIGHT, d.size.x - 44)

	# right: the goods
	var r := Rect2(422, 16, 588, 448)
	UI.panel(ci, T, r)
	var inner: float = T["inner"]
	UI.head(ci, T, r.position.x + inner + 10, r.position.y + inner + 6, title, T["label"])
	var first := clampi(cur - ROWS / 2, 0, maxi(0, goods.size() - ROWS))
	for row in mini(ROWS, goods.size() - first):
		var i := first + row
		var it: String = goods[i][0]
		var price := int(goods[i][1])
		var rr := Rect2(r.position.x + 12, r.position.y + 50 + row * 42, r.size.x - 24, 40)
		var sel := i == cur
		if sel:
			UI.select(ci, T, rr)
		var afford := RPG.silver >= price
		UI.icon(ci, String(_info(it).get("icon", "")), rr.position.x + 8, rr.position.y + 4, 16, 2.0)
		var col: Color = T["sel_text"] if sel else (T["text"] if afford else T["dim"])
		UI.text(ci, T, rr.position.x + 50, rr.position.y + 8, it.to_upper(), 0, col)
		var pw := UI.width(T, str(price))
		UI.text(ci, T, rr.end.x - 14 - pw, rr.position.y + 8, str(price), 0, T["accent"] if afford else T["bad"])
		UI.icon(ci, "silver", rr.end.x - 54 - pw, rr.position.y + 4, 16, 2.0)
	if first > 0:
		UI.tri(ci, r.get_center().x, r.position.y + 44, 6, T["dim"], false)
	if first + ROWS < goods.size():
		UI.tri(ci, r.get_center().x, r.end.y - 12, 6, T["dim"])

	# under it: your silver, what just happened, the keys
	var b := Rect2(422, 472, 588, 112)
	UI.panel(ci, T, b)
	UI.icon(ci, "silver", b.position.x + 18, b.position.y + 16, 16, 2.0)
	UI.text(ci, T, b.position.x + 60, b.position.y + 20, "YOUR SILVER", 0, T["label"])
	UI.text(ci, T, b.position.x, b.position.y + 20, str(RPG.silver), 0, T["text"], HORIZONTAL_ALIGNMENT_RIGHT, b.size.x - 20)
	if _note != "" and Time.get_ticks_msec() - _note_t < 2500:
		UI.text(ci, T, b.position.x + 18, b.position.y + 54, _note, 0, _note_col)
	UI.text(ci, T, b.position.x + 18, b.end.y - 30, "W/S  BROWSE      E  BUY      Q  LEAVE", T["small_fs"], T["dim"])


# ------------------------------------------------------------------ input

func _process(delta: float) -> void:
	_age += delta
	_cv.queue_redraw()
	if goods.is_empty():
		return
	if _just(&"move_up") or _just(&"ui_up"):
		_index = wrapi(_index - 1, 0, goods.size())
		_desc_t0 = Time.get_ticks_msec()
	elif _just(&"crouch") or _just(&"ui_down"):
		_index = wrapi(_index + 1, 0, goods.size())
		_desc_t0 = Time.get_ticks_msec()
	elif _just(&"confirm") or _just(&"interact") or _just(&"ui_accept"):
		if _age > 0.25:
			_buy()
	elif _just(&"back") or _just(&"ui_cancel"):
		_leave()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_TAB, KEY_M, KEY_Q]:
		get_viewport().set_input_as_handled()
		_leave()


func _buy() -> void:
	var item: String = goods[_index][0]
	var price := int(goods[_index][1])
	_note_t = Time.get_ticks_msec()
	if RPG.silver < price:
		_note = "NOT ENOUGH SILVER."
		_note_col = T["bad"]
		return
	RPG.silver -= price
	RPG.add_item(item, 1)          # (saves)
	Game.play_select()
	Game.log_beat("shop: bought %s for %d" % [item, price])
	_note = "BOUGHT 1 %s." % item.to_upper()
	_note_col = T["good"]


func _leave() -> void:
	Game.play_select()
	closed.emit()
	queue_free()


func _just(action: StringName) -> bool:
	return InputMap.has_action(action) and Input.is_action_just_pressed(action)
