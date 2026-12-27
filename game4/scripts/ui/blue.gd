class_name Blue
extends RefCounted
## The classic blue menu style (menu option 1): bevelled blue windows with a dithered gradient and
## a hard drop shadow, the Jersey 10 pixel font with a drop shadow, a white pointing-hand cursor,
## framed bars and portraits. Used by the TAB menu (game_menu.gd), the main menu and the battle
## menus. Windows are nodes (Blue.window / Blue.skin, drawn by shaders/blue_window.gdshader);
## everything else is drawn from a Painter's _draw with the helpers below.

const FONT: FontFile = preload("res://assets/fonts/Jersey10-Regular.ttf")
const SHADER: Shader = preload("res://shaders/blue_window.gdshader")

const WHITE := Color(0.95, 0.95, 1.0)
const GOLD := Color(1.0, 0.9, 0.4)
const DIM := Color(0.68, 0.76, 1.0)
const UP := Color(0.45, 1.0, 0.5)
const DOWN := Color(1.0, 0.5, 0.42)
const HP := Color(0.93, 0.25, 0.22)
const STA := Color(0.27, 0.8, 0.36)
const MANA := Color(0.33, 0.52, 1.0)
const XP := Color(0.68, 0.45, 1.0)
const SHADOW := Color(0, 0, 0, 0.85)
const FRAME := Color("c9cddd")
## Each party member's colour (stat shape, accents).
const PC := {"joseph": Color(0.93, 0.33, 0.27), "sanjeev": Color(0.36, 0.56, 1.0), "ben": Color(0.5, 0.76, 0.28)}

enum {WIN, TAB, SEL, INSET}

## The pointing hand, 2x pixels. # outline, w white, g shade, c/C the blue cuff.
const HAND := [
	"......#####...........",
	".....#wwwww##.........",
	"######wwwwwww########.",
	"#cCc#wwwwwwwwwwwwwwww#",
	"#cCc#wwwwwwwwwwwwwwwg#",
	"#cCc#wwwwwwwggg######.",
	"#cCc#wwwwwww#wwwg#....",
	"#cCc#wwwwwww#wwwg#....",
	"#cCc#wwwwwwgg####.....",
	"#cCc#gwwwwww#wwg#.....",
	"#cCc#gwwwwwwg###......",
	"######gwwwww#wg#......",
	".....#gggwwwg##.......",
	"......########........"]
## Where the fingertip is inside the hand texture.
const HAND_TIP := Vector2(44, 8)

static var _hand_tex: Texture2D
static var _font_ready := false
static var _tex_cache := {}


## A window node. Children go in it with the window's top-left as (0, 0).
class Win extends ColorRect:
	var kind := 0
	var win_size := Vector2.ZERO:
		set(v):
			win_size = v
			size = v + (Vector2(4, 4) if kind < 2 else Vector2.ZERO)
			(material as ShaderMaterial).set_shader_parameter("size", size)

	func _init(k := 0) -> void:
		kind = k
		color = Color.WHITE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("kind", k)
		material = m

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			(material as ShaderMaterial).set_shader_parameter("size", size)

	func set_alpha(a: float) -> void:
		(material as ShaderMaterial).set_shader_parameter("alpha", a)


## Calls fn(self) from _draw. queue_redraw() it when what it shows changes.
class Painter extends Control:
	var fn: Callable

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if fn.is_valid():
			fn.call(self)


## A portrait in its frame (set_who("") = an empty slot); dim greys it out.
class Who extends Control:
	var id := ""
	var dim := false:
		set(v):
			dim = v
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_who(v: String) -> void:
		id = v
		queue_redraw()

	func _draw() -> void:
		Blue.portrait(self, id, 0, 0, size.x, dim)


static func window(parent: Node, rect: Rect2, kind := WIN) -> Win:
	var w := Win.new(kind)
	w.position = rect.position
	w.win_size = rect.size
	parent.add_child(w)
	return w


## Gives an existing Panel the blue look: its own box goes away and a window is drawn behind its
## children, following its size.
static func skin(panel: Control, kind := WIN) -> Win:
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var w := Win.new(kind)
	w.win_size = panel.size
	panel.add_child(w)
	panel.move_child(w, 0)
	panel.resized.connect(func() -> void: w.win_size = panel.size)
	return w


static func painter(parent: Node, fn: Callable, rect := Rect2(0, 0, 1024, 600)) -> Painter:
	var p := Painter.new()
	p.position = rect.position
	p.size = rect.size
	p.fn = fn
	parent.add_child(p)
	return p


static func font() -> FontFile:
	if not _font_ready:
		_font_ready = true
		var f: FontFile = FONT
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.hinting = TextServer.HINTING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return FONT


## Puts a Label in the blue style: Jersey, drop shadow, no outline.
static func style_label(l: Label, fs := 20, col := WHITE) -> void:
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", SHADOW)
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_constant_override("line_spacing", -2)


static func label(parent: Node, pos: Vector2, sz: Vector2, fs := 20, col := WHITE) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style_label(l, fs, col)
	parent.add_child(l)
	return l


# ------------------------------------------------------------------ drawing

static func width(s: String, fs := 20) -> float:
	return font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


## Text with its top-left at (x, y); al 1 centres it in w, 2 puts it against w's right edge.
## Returns where the text ends.
static func text(ci: CanvasItem, x: float, y: float, s: String, fs := 20, col := WHITE, al := 0, w := 0.0) -> float:
	var f := font()
	var wd := width(s, fs)
	if al == 1:
		x += roundf((w - wd) / 2.0)
	elif al == 2:
		x += w - wd
	x = roundf(x)
	var by := roundf(y + f.get_ascent(fs))
	ci.draw_string(f, Vector2(x + 2, by + 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(SHADOW, SHADOW.a * col.a))
	ci.draw_string(f, Vector2(x, by), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	return x + wd


## Splits text into lines that fit in w.
static func wrap_lines(s: String, w: float, fs := 20) -> PackedStringArray:
	var out := PackedStringArray()
	for part in s.split("\n"):
		var line := ""
		for word in part.split(" ", false):
			var next := word if line == "" else line + " " + word
			if line != "" and width(next, fs) > w:
				out.append(line)
				line = word
			else:
				line = next
		out.append(line)
	return out


## A wrapped paragraph; returns the y under it.
static func para(ci: CanvasItem, x: float, y: float, s: String, w: float, fs := 20, col := WHITE, lh := 18, maxl := 99) -> float:
	var lines := wrap_lines(s, w, fs)
	for i in mini(lines.size(), maxl):
		text(ci, x, y, lines[i], fs, col)
		y += lh
	return y


static func hand_texture() -> Texture2D:
	if _hand_tex:
		return _hand_tex
	var pal := {"#": Color("0c0c14"), "w": Color("ffffff"), "g": Color("b4bccc"), "c": Color("3c5ce0"), "C": Color("86a0ff")}
	var im := Image.create(48, 32, false, Image.FORMAT_RGBA8)
	for pass_i in 2:
		for r in HAND.size():
			for c in HAND[r].length():
				var ch: String = HAND[r][c]
				if ch == ".":
					continue
				var o := Vector2i(4, 4) if pass_i == 0 else Vector2i.ZERO
				im.fill_rect(Rect2i(Vector2i(c * 2, r * 2) + o, Vector2i(2, 2)), Color(0, 0, 0, 0.35) if pass_i == 0 else pal[ch])
	_hand_tex = ImageTexture.create_from_image(im)
	return _hand_tex


## The hand with its fingertip at (x, y).
static func hand(ci: CanvasItem, x: float, y: float) -> void:
	ci.draw_texture(hand_texture(), Vector2(roundf(x), roundf(y)) - HAND_TIP)


## A framed bar, f = how full (0..1).
static func bar(ci: CanvasItem, x: float, y: float, w: float, f: float, col: Color) -> void:
	ci.draw_rect(Rect2(x, y, w, 10), Color("06060c"))
	ci.draw_rect(Rect2(x + 2, y, w - 4, 2), FRAME)
	ci.draw_rect(Rect2(x + 2, y + 8, w - 4, 2), FRAME.darkened(0.5))
	ci.draw_rect(Rect2(x, y + 2, 2, 6), FRAME)
	ci.draw_rect(Rect2(x + w - 2, y + 2, 2, 6), FRAME.darkened(0.5))
	var fw := int((w - 4) * clampf(f, 0, 1) / 2) * 2
	if fw > 0:
		ci.draw_rect(Rect2(x + 2, y + 2, fw, 6), col)
		ci.draw_rect(Rect2(x + 2, y + 2, fw, 2), col.lightened(0.5))
		ci.draw_rect(Rect2(x + 2, y + 6, fw, 2), col.darkened(0.35))


## "HP        6/8" over a bar. m <= 0 shows "-" and an empty bar.
static func gauge(ci: CanvasItem, x: float, y: float, w: float, tag: String, v: int, m: int, col: Color) -> void:
	text(ci, x, y, tag, 20, col.lightened(0.45))
	text(ci, x, y, "%d/%d" % [v, m] if m > 0 else "-", 20, WHITE, 2, w)
	bar(ci, x, y + 18, w, float(v) / maxi(1, m), col)


static func tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]


## A party member's portrait (backdrop and photo) in a bevelled frame. id "" = an empty slot.
static func portrait(ci: CanvasItem, id: String, x: float, y: float, s: float, dim := false) -> void:
	ci.draw_rect(Rect2(x - 6, y - 6, s + 12, s + 12), Color("06060c"))
	ci.draw_rect(Rect2(x - 4, y - 4, s + 8, s + 8), FRAME.darkened(0.45))
	ci.draw_rect(Rect2(x - 4, y - 4, s + 6, s + 6), FRAME)
	ci.draw_rect(Rect2(x - 2, y - 2, s + 4, s + 4), Color("06060c"))
	if id == "":
		ci.draw_rect(Rect2(x, y, s, s), Color(0.06, 0.06, 0.1))
		text(ci, x, y + s / 2.0 - 12, "?", 20, Color(1, 1, 1, 0.25), 1, s)
		return
	var mod := Color(0.45, 0.45, 0.5) if dim else Color.WHITE
	for p in ["_backdrop", ""]:
		var t := tex("res://assets/party/portraits/%s%s.png" % [id, p])
		if t == null:
			continue
		var src := Rect2(Vector2.ZERO, t.get_size())
		var k := t.get_width() * 0.045      # skip the art's own flat frame
		ci.draw_texture_rect_region(t, Rect2(x, y, s, s), src.grow(-k), mod)


## A little up / down triangle (boost lines).
static func tri(ci: CanvasItem, x: float, y: float, up: bool, col: Color) -> void:
	for i in 5:
		var ww := (i + 1) * 2 if up else (5 - i) * 2
		ci.draw_rect(Rect2(x + 5 - ww / 2.0, y + i * 2, ww, 2), col)


## The ▶ between the numbers of a damage sum.
static func play_arrow(ci: CanvasItem, x: float, y: float, col := GOLD) -> void:
	for i in 6:
		ci.draw_rect(Rect2(x + i * 2, y + i * 2, 2, 22 - i * 4), col)
