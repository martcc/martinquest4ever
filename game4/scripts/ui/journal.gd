extends CanvasLayer
## Reading pages found in the world: an old diary page over the game, the text big enough to
## read, "PAGE x/n" at the top. Long entries are split over as many pages as they need.
## E (or Enter, or right) turns to the next page and closes after the last one; I (or left)
## goes back a page; Esc closes.
##   await Journal.read(level, ["first entry...", "second entry..."])

const PAGE_TEX := preload("res://assets/ui/journal_page.png")
const FONT := preload("res://assets/fonts/PressStart2P-Regular.ttf")
const INK := Color(0.2, 0.13, 0.08)
const TEXT_SIZE := 15
const LINE_GAP := 9
const PAPER_POS := Vector2(212, 30)
const PAPER_SIZE := Vector2(600, 520)
const TEXT_RECT := Rect2(76, 70, 500, 400)   # inside the paper

var _pages: Array[String] = []
var _at := 0
var _count: Label
var _body: Label
var _hint: Label
var _tex: Texture2D = PAGE_TEX
var _ink := INK
signal closed


## page/ink: another sheet and pen for another writer (Greyson's clean note).
static func read(parent: Node, entries: Array, page: Texture2D = null, ink := INK) -> void:
	var j: CanvasLayer = load("res://scripts/ui/journal.gd").new()
	j._tex = page if page else PAGE_TEX
	j._ink = ink
	parent.add_child(j)
	j._open(entries)
	await j.closed
	j.queue_free()


func _open(entries: Array) -> void:
	layer = 9
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var paper := TextureRect.new()
	paper.texture = _tex
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.stretch_mode = TextureRect.STRETCH_SCALE
	paper.position = PAPER_POS
	paper.size = PAPER_SIZE
	paper.rotation_degrees = -1.2
	paper.pivot_offset = PAPER_SIZE / 2.0
	add_child(paper)
	_count = _label(paper, Vector2(0, 26), Vector2(PAPER_SIZE.x, 20), 12)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body = _label(paper, TEXT_RECT.position, TEXT_RECT.size, TEXT_SIZE)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_constant_override("line_spacing", LINE_GAP)
	_hint = Label.new()
	_hint.add_theme_font_override("font", FONT)
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.add_theme_color_override("font_color", Color(0.85, 0.82, 0.72))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(0, 562)
	_hint.size = Vector2(1024, 20)
	add_child(_hint)
	for e in entries:
		_pages.append_array(_split(String(e)))
	_at = 0
	_show()


func _label(parent: Control, pos: Vector2, size: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", _ink)
	l.position = pos
	l.size = size
	parent.add_child(l)
	return l


## Splits one entry into pages that fit the paper, sentence by sentence.
func _split(text: String) -> Array[String]:
	var out: Array[String] = []
	var sentences := _sentences(text)
	var cur := ""
	for s in sentences:
		var trial := s if cur == "" else cur + " " + s
		if cur != "" and _height(trial) > TEXT_RECT.size.y:
			out.append(cur)
			cur = s
		else:
			cur = trial
	if cur != "":
		out.append(cur)
	return out


func _sentences(text: String) -> Array[String]:
	var out: Array[String] = []
	var cur := ""
	for i in text.length():
		cur += text[i]
		if text[i] in [".", "?", "!"] and (i + 1 >= text.length() or text[i + 1] == " "):
			out.append(cur.strip_edges())
			cur = ""
	if cur.strip_edges() != "":
		out.append(cur.strip_edges())
	return out


func _height(text: String) -> float:
	var size := FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, TEXT_RECT.size.x, TEXT_SIZE)
	var lines := size.y / FONT.get_height(TEXT_SIZE)
	return lines * (FONT.get_height(TEXT_SIZE) + LINE_GAP)


func _show() -> void:
	_body.text = _pages[_at]
	_count.text = "PAGE %d/%d" % [_at + 1, _pages.size()]
	var last := _at == _pages.size() - 1
	_hint.text = ("[Q] BACK    " if _at > 0 else "") + ("[E] CLOSE" if last else "[E] NEXT PAGE")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if event.is_action(&"interact") or event.is_action(&"confirm") or event.is_action(&"ui_accept") \
			or event.is_action(&"move_right") or event.is_action(&"ui_right"):
		get_viewport().set_input_as_handled()
		Game.play_select()
		if _at >= _pages.size() - 1:
			closed.emit()
		else:
			_at += 1
			_show()
	elif event.is_action(&"back") or event.is_action(&"move_left") or event.is_action(&"ui_left"):
		get_viewport().set_input_as_handled()
		if _at > 0:
			Game.play_select()
			_at -= 1
			_show()
	elif event.is_action(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
