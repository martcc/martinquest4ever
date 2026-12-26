extends CanvasLayer
## The morning after a long rest, before the day starts: WHICH SPELLS SHOULD THE DUKE WIZARD PREPARE? Every spell Sanjeev knows, with
## what it does; E prepares one (E again puts it back), and a big bar of slots fills as he does. He
## can hold RPG.spell_slots() at once. DONE saves them in RPG.spells_prepared: only those show in
## fights.
##     var prep = SPELL_PREP.new(); level.add_child(prep); await prep.done

signal done

const UI := preload("res://scripts/ui/night_ui.gd")
const ROWS := 6

var T: Dictionary = UI.PAL
var _cv: Control
var _known: Array = []
var _picked: Array = []      # spell names, in the order picked
var _index := 0
var _fill := 0.0             # the bar's shown fill, easing to the real one
var _note := ""
var _note_t := 0
var _shake := 0.0
var _age := 0.0
var _desc_t0 := 0


func _ready() -> void:
	layer = 41
	process_mode = Node.PROCESS_MODE_ALWAYS
	_known = RPG.known_spells("sanjeev")
	for m: Dictionary in RPG.prepared_spells("sanjeev"):
		_picked.append(String(m["name"]))
	# a spell he just bought (Dr. Godwin's) goes straight into a free slot, so DONE doesn't leave it
	# behind by accident; E puts it back if he'd rather not
	for m: Dictionary in _known:
		if _picked.size() >= RPG.spell_slots():
			break
		if not _picked.has(String(m["name"])):
			_picked.append(String(m["name"]))
	_fill = float(_picked.size())
	_cv = Control.new()
	_cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cv.size = Vector2(1024, 600)
	_cv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cv.draw.connect(_paint)
	_cv.modulate.a = 0.0
	add_child(_cv)
	var tw := create_tween()
	tw.tween_property(_cv, "modulate:a", 1.0, 0.5)
	_desc_t0 = Time.get_ticks_msec()


func _rows() -> int:
	return _known.size() + 1   # the spells, then DONE


func _paint() -> void:
	var ci := _cv
	ci.draw_rect(Rect2(0, 0, 1024, 600), Color(0.01, 0.01, 0.03, 0.96))
	var title := "WHICH SPELLS SHOULD THE DUKE WIZARD PREPARE?"
	UI.head(ci, T, 0, 22, title, T["accent"], HORIZONTAL_ALIGNMENT_CENTER, 1024)
	# the slots bar: one box a slot, the prepared spells' names in them
	var slots := RPG.spell_slots()
	var shake := Vector2(sin(_shake * 60.0) * 6.0 * _shake, 0)
	var bar := Rect2(Vector2(172, 64) + shake, Vector2(680, 56))
	UI.panel(ci, T, bar)
	var inner := bar.grow(-10)
	var gap := 8.0
	var sw := (inner.size.x - gap * (slots - 1)) / slots
	for i in slots:
		var r := Rect2(inner.position.x + i * (sw + gap), inner.position.y, sw, inner.size.y)
		ci.draw_rect(r, Color(0.08, 0.09, 0.16))
		var k := clampf(_fill - i, 0.0, 1.0)
		if k > 0.0:
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y)), Color(0.33, 0.52, 1.0))
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x * k, 4)), Color(0.6, 0.78, 1.0))
		if i < _picked.size() and k > 0.9:
			UI.text(ci, T, r.position.x, r.position.y + 8, String(_picked[i]), T["small_fs"], Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		UI.ring(ci, r, Color(0.45, 0.55, 0.9, 0.8), 2.0)
	var count := "%d / %d PREPARED" % [_picked.size(), slots]
	UI.text(ci, T, bar.position.x, bar.end.y + 6, count, T["small_fs"], T["bad"] if _shake > 0.0 else T["label"], HORIZONTAL_ALIGNMENT_RIGHT, bar.size.x)
	# the list
	var lr := Rect2(40, 150, 450, 392)
	UI.panel(ci, T, lr)
	UI.head(ci, T, lr.position.x + 22, lr.position.y + 12, "SPELLS SANJEEV KNOWS", T["label"])
	var first := clampi(_index - (ROWS - 1), 0, maxi(0, _rows() - ROWS))
	for row in mini(ROWS, _rows() - first):
		var i := first + row
		var rr := Rect2(lr.position.x + 12, lr.position.y + 50 + row * 54, lr.size.x - 24, 50)
		var sel := i == _index
		if sel:
			UI.select(ci, T, rr)
		var col: Color = T["sel_text"] if sel else T["text"]
		if i == _known.size():
			UI.head(ci, T, rr.position.x, rr.position.y + 10, "DONE: START THE DAY", col, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x)
			continue
		var m: Dictionary = _known[i]
		var nm := String(m["name"])
		var on := _picked.has(nm)
		# the box: filled when it's prepared
		var box := Rect2(rr.position.x + 10, rr.position.y + 13, 24, 24)
		ci.draw_rect(box, Color(0.33, 0.52, 1.0) if on else Color(0.06, 0.07, 0.12))
		UI.ring(ci, box, Color(0.6, 0.75, 1.0) if on else Color(0.4, 0.42, 0.55), 2.0)
		if on:
			ci.draw_line(box.position + Vector2(5, 12), box.position + Vector2(10, 18), Color.WHITE, 3.0)
			ci.draw_line(box.position + Vector2(10, 18), box.position + Vector2(19, 6), Color.WHITE, 3.0)
		UI.icon(ci, String(m.get("icon", nm.to_lower())), rr.position.x + 46, rr.position.y + 9, 16, 2.0)
		UI.text(ci, T, rr.position.x + 88, rr.position.y + 10, nm, 0, col)
		UI.text(ci, T, rr.position.x, rr.position.y + 13, "%d MANA" % int(m.get("mana", 0)), T["small_fs"], col if sel else Color(0.55, 0.7, 1), HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 12)
	if first > 0:
		UI.tri(ci, lr.get_center().x, lr.position.y + 46, 6, T["dim"], false)
	if first + ROWS < _rows():
		UI.tri(ci, lr.get_center().x, lr.end.y - 8, 6, T["dim"])
	# the picked spell, big
	var dr := Rect2(500, 150, 484, 392)
	UI.panel(ci, T, dr)
	if _index < _known.size():
		var m: Dictionary = _known[_index]
		var ir := Rect2(dr.position.x + 16, dr.position.y + 16, 128, 128)
		UI.inset(ci, T, ir)
		UI.icon(ci, String(m.get("icon", String(m["name"]).to_lower())), ir.position.x, ir.position.y, 64, 2.0)
		UI.head(ci, T, ir.end.x + 18, ir.position.y + 8, String(m["name"]))
		var on := _picked.has(String(m["name"]))
		UI.text(ci, T, ir.end.x + 18, ir.position.y + 44, "COSTS %d MANA" % int(m.get("mana", 0)), T["small_fs"], Color(0.55, 0.7, 1))
		UI.text(ci, T, ir.end.x + 18, ir.position.y + 70, "PREPARED" if on else "NOT PREPARED", T["small_fs"], T["good"] if on else T["dim"])
		UI.scroll_text(ci, T, Rect2(dr.position.x + 22, ir.end.y + 18, dr.size.x - 44, dr.end.y - ir.end.y - 34),
			Array(UI.lines(T, String(m.get("desc", "")), dr.size.x - 44)), 0, T["text"], 24.0, (Time.get_ticks_msec() - _desc_t0) / 1000.0)
	else:
		UI.para(ci, T, dr.position.x + 22, dr.position.y + 24, "Sanjeev can hold %d spells in his head at a time. Only the prepared ones show up in fights. He prepares them each morning, when he wakes from a long rest." % RPG.spell_slots(), dr.size.x - 44)
	# what the keys do, and the last note
	var keys := "W/S  MOVE     E  PREPARE / PUT BACK"
	UI.text(ci, T, 0, 560, keys, T["small_fs"], T["dim"], HORIZONTAL_ALIGNMENT_CENTER, 1024)
	if _note != "" and Time.get_ticks_msec() - _note_t < 2200:
		UI.text(ci, T, bar.position.x, bar.end.y + 6, _note, T["small_fs"], T["bad"])


func _process(delta: float) -> void:
	_age += delta
	_fill = move_toward(_fill, float(_picked.size()), delta * 4.0)
	_shake = maxf(0.0, _shake - delta * 2.5)
	_cv.queue_redraw()
	if _age < 0.4:
		return
	if Input.is_action_just_pressed(&"move_up") or Input.is_action_just_pressed(&"ui_up"):
		_index = wrapi(_index - 1, 0, _rows())
		_desc_t0 = Time.get_ticks_msec()
	elif Input.is_action_just_pressed(&"crouch") or Input.is_action_just_pressed(&"ui_down"):
		_index = wrapi(_index + 1, 0, _rows())
		_desc_t0 = Time.get_ticks_msec()
	elif Input.is_action_just_pressed(&"confirm") or Input.is_action_just_pressed(&"interact") or Input.is_action_just_pressed(&"ui_accept"):
		_pick()


## E: on a spell, prepare it (or put it back if it's prepared); on DONE, keep them and start the day.
func pick_index(i: int) -> void:
	_index = i
	_pick()


func _pick() -> void:
	if _index >= _known.size():
		if _picked.is_empty() and not _known.is_empty():
			_say_note("PREPARE AT LEAST ONE SPELL.")
			return
		RPG.spells_prepared = _picked.duplicate()
		RPG.clear_flag("sanjeev/new_spell")
		RPG.clear_flag("sanjeev/new_spell_told")
		RPG.save()
		Game.play_select()
		Game.log_beat("rest: prepared %s" % [_picked])
		set_process(false)
		var tw := create_tween()
		tw.tween_property(_cv, "modulate:a", 0.0, 0.4)
		await tw.finished
		done.emit()
		queue_free()
		return
	var nm := String(_known[_index]["name"])
	if _picked.has(nm):
		_picked.erase(nm)
		Game.play_select()
	elif _picked.size() >= RPG.spell_slots():
		_say_note("HE CAN ONLY HOLD %d. PUT ONE BACK FIRST." % RPG.spell_slots())
	else:
		_picked.append(nm)
		Game.play_select()


func _say_note(s: String) -> void:
	_note = s
	_note_t = Time.get_ticks_msec()
	_shake = 1.0
