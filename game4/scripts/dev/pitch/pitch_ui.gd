extends RefCounted
## Dev only: the drawing kit for the menu pitches (scripts/dev/pitch_shot.gd).
## One theme dictionary decides the look; the layouts in pitch_shot.gd are shared.

const JERSEY := preload("res://assets/fonts/Jersey10-Regular.ttf")
const PRESS := preload("res://assets/fonts/PressStart2P-Regular.ttf")

static var _fonts := {}
static var _tex := {}


static func font(which: String) -> Font:
	if _fonts.has(which):
		return _fonts[which]
	var f: FontFile = (PRESS if which == "press" else JERSEY).duplicate()
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_fonts[which] = f
	return f


static func tex(path: String) -> Texture2D:
	if not _tex.has(path):
		_tex[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex[path]


# ---------------------------------------------------------------- themes

## A. NIGHT SHIFT: dark violet glass, a fine dither, two thin lines for a border, slate selection.
static func theme_a() -> Dictionary:
	return {
		"key": "A", "title": "NIGHT SHIFT",
		"font": "jersey", "head_font": "jersey", "fs": 22, "head_fs": 26, "small_fs": 18,
		"fill": Color("161321"), "fill2": Color("100e19"), "alpha": 0.94,
		"dither": Color("201b30"),
		"rings": [[0, Color("050409")], [2, Color("5b4a62")], [4, Color("120f1b")], [6, Color("2c2539")]],
		"inner": 8,
		"sel": Color("4f5c9e"), "sel_hi": Color("7180c4"), "sel_text": Color("f4f1ea"),
		"text": Color("e9e4d8"), "label": Color("8fa6dc"), "dim": Color("6d6784"),
		"accent": Color("f2c15a"), "good": Color("8fd88a"), "bad": Color("e86a5a"),
		"hp": [Color("b44a2a"), Color("f2b34a")], "sta": [Color("2f57b8"), Color("7fb0f4")],
		"mana": [Color("6a3cb0"), Color("c08af2")], "xp": [Color("3a8a5a"), Color("9ae0a0")],
		"track": Color("0a0910"), "shadow": Color(0, 0, 0, 0.85),
		"log_box": false, "inset": Color("0c0a14"), "inset_line": Color("2c2539"),
		"cursor": "bar",
	}


## B. ROYAL BLUE: the classic gradient window, cleaned up: thin silver frame, soft glow, gold hand.
static func theme_b() -> Dictionary:
	return {
		"key": "B", "title": "ROYAL BLUE",
		"font": "jersey", "head_font": "jersey", "fs": 22, "head_fs": 26, "small_fs": 18,
		"fill": Color("2b3fa6"), "fill2": Color("080b3c"), "alpha": 0.96,
		"dither": Color(0, 0, 0, 0),
		"rings": [[0, Color("04040c")], [2, Color("e4e7f4")], [4, Color("6a71a0")]],
		"inner": 6,
		"sel": Color(1, 1, 1, 0.16), "sel_hi": Color(1, 1, 1, 0.32), "sel_text": Color("ffffff"),
		"text": Color("ffffff"), "label": Color("a9c2ff"), "dim": Color("7d88c4"),
		"accent": Color("ffd75e"), "good": Color("7ef0a0"), "bad": Color("ff7a7a"),
		"hp": [Color("c8302e"), Color("ff8a6a")], "sta": [Color("1f9a5a"), Color("7cf0a8")],
		"mana": [Color("2a62d8"), Color("8ec0ff")], "xp": [Color("b0902a"), Color("ffe27a")],
		"track": Color("05072a"), "shadow": Color(0, 0, 0, 0.9),
		"log_box": true, "inset": Color("050824"), "inset_line": Color("5a64a0"),
		"cursor": "hand",
	}


## C. HALL PASS: black and white, one thick line, colour only where it means something.
static func theme_c() -> Dictionary:
	return {
		"key": "C", "title": "HALL PASS",
		"font": "jersey", "head_font": "press", "fs": 22, "head_fs": 16, "small_fs": 18,
		"fill": Color("000000"), "fill2": Color("000000"), "alpha": 0.9,
		"dither": Color(0, 0, 0, 0),
		"rings": [[0, Color("000000")], [2, Color("f4f1e8")], [4, Color("f4f1e8")]],
		"inner": 8,
		"sel": Color("f4f1e8"), "sel_hi": Color("f4f1e8"), "sel_text": Color("000000"),
		"text": Color("f4f1e8"), "label": Color("9a978e"), "dim": Color("5e5c56"),
		"accent": Color("ffd23c"), "good": Color("6ee08a"), "bad": Color("ff5a4a"),
		"hp": [Color("ff7a3c"), Color("ff7a3c")], "sta": [Color("46c2ff"), Color("46c2ff")],
		"mana": [Color("b48cff"), Color("b48cff")], "xp": [Color("ffd23c"), Color("ffd23c")],
		"track": Color("262522"), "shadow": Color(0, 0, 0, 0),
		"log_box": false, "inset": Color("000000"), "inset_line": Color("5e5c56"),
		"cursor": "invert",
	}


# ---------------------------------------------------------------- primitives

## A ring of 2px lines with the corner pixels left out, so the frame reads as rounded.
static func ring(ci: CanvasItem, r: Rect2, c: Color, t := 2.0) -> void:
	ci.draw_rect(Rect2(r.position.x + t, r.position.y, r.size.x - 2 * t, t), c)
	ci.draw_rect(Rect2(r.position.x + t, r.end.y - t, r.size.x - 2 * t, t), c)
	ci.draw_rect(Rect2(r.position.x, r.position.y + t, t, r.size.y - 2 * t), c)
	ci.draw_rect(Rect2(r.end.x - t, r.position.y + t, t, r.size.y - 2 * t), c)


static func panel(ci: CanvasItem, T: Dictionary, r: Rect2, alpha := 1.0) -> void:
	if T["shadow"].a > 0.0:
		ci.draw_rect(Rect2(r.position + Vector2(4, 4), r.size), Color(0, 0, 0, 0.45 * alpha))
	var a: float = T["alpha"] * alpha
	var top: Color = T["fill"]
	var bot: Color = T["fill2"]
	# a stepped vertical gradient, 4px bands, so it stays pixel-crisp
	var n := int(r.size.y / 4.0)
	for i in n:
		var c := top.lerp(bot, float(i) / maxf(1.0, n - 1))
		c.a = a
		ci.draw_rect(Rect2(r.position.x + 2, r.position.y + 2 + i * 4, r.size.x - 4, minf(4.0, r.size.y - 4 - i * 4)), c)
	var d: Color = T["dither"]
	if d.a > 0.0:
		d.a *= alpha
		var y := r.position.y + 8.0
		var row := 0
		while y < r.end.y - 8:
			var x := r.position.x + 8.0 + (4.0 if row % 2 else 0.0)
			while x < r.end.x - 8:
				ci.draw_rect(Rect2(x, y, 2, 2), d)
				x += 8.0
			y += 4.0
			row += 1
	for rg in T["rings"]:
		var c: Color = rg[1]
		c.a *= alpha
		ring(ci, r.grow(-float(rg[0])), c)


## A sunken box inside a panel: a darker plate and one line.
static func inset(ci: CanvasItem, T: Dictionary, r: Rect2) -> void:
	ci.draw_rect(r.grow(-2), T["inset"])
	ring(ci, r, T["inset_line"])


static func select(ci: CanvasItem, T: Dictionary, r: Rect2) -> void:
	match String(T["cursor"]):
		"bar":
			ci.draw_rect(r, T["sel"])
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), T["sel_hi"])
			ci.draw_rect(Rect2(r.position.x, r.end.y - 2, r.size.x, 2), Color(0, 0, 0, 0.35))
		"hand":
			# a soft bar that fades to the right, the gold hand at its left
			var n := int(r.size.x / 4.0)
			for i in n:
				var c: Color = T["sel"]
				c.a *= 1.0 - float(i) / n
				ci.draw_rect(Rect2(r.position.x + i * 4, r.position.y, 4, r.size.y), c)
			hand(ci, r.position.x - 4, r.position.y + r.size.y / 2.0)
		"invert":
			ci.draw_rect(r, T["sel"])


## The pointing hand, its tip at (x, y). Drawn as pixels so it scales with the UI's 2px grid.
const HAND := [
	"......####......",
	".....#wwww##....",
	"..####wwwwww###.",
	".#wwwwwwwwwwwww#",
	".#wwwwwwwwwwwww#",
	"..####wwwwwwww#.",
	"....#wwwwwwww#..",
	"....#wwwwwwg#...",
	".....#######....",
]
static func hand(ci: CanvasItem, x: float, y: float, s := 2.0) -> void:
	var x0 := x - 16 * s + s
	var y0 := y - 4.5 * s
	for j in HAND.size():
		var row: String = HAND[j]
		for i in row.length():
			var ch := row[i]
			if ch == ".":
				continue
			var c := Color("1a1410") if ch == "#" else (Color("c8a050") if ch == "g" else Color("fff8e8"))
			ci.draw_rect(Rect2(x0 + i * s, y0 + j * s, s, s), c)


static func text(ci: CanvasItem, T: Dictionary, x: float, y: float, s: String, fs := 0, col = null,
		align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, which := "font") -> float:
	var f := font(String(T[which]))
	if fs <= 0:
		fs = int(T["fs"] if which == "font" else T["head_fs"])
	var c: Color = T["text"] if col == null else col
	var base := y + f.get_ascent(fs)
	var sh: Color = T["shadow"]
	if sh.a > 0.0:
		ci.draw_string(f, Vector2(x + 2, base + 2), s, align, w, fs, sh)
	ci.draw_string(f, Vector2(x, base), s, align, w, fs, c)
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


static func head(ci: CanvasItem, T: Dictionary, x: float, y: float, s: String, col = null,
		align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> float:
	return text(ci, T, x, y, s, 0, col, align, w, "head_font")


static func width(T: Dictionary, s: String, fs := 0, which := "font") -> float:
	if fs <= 0:
		fs = int(T["fs"] if which == "font" else T["head_fs"])
	return font(String(T[which])).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


static func lines(T: Dictionary, s: String, w: float, fs := 0) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	for word in s.split(" "):
		var t := word if cur == "" else cur + " " + word
		if width(T, t, fs) > w and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


static func para(ci: CanvasItem, T: Dictionary, x: float, y: float, s: String, w: float, fs := 0,
		col = null, lh := 22.0) -> float:
	for l in lines(T, s, w, fs):
		text(ci, T, x, y, l, fs, col)
		y += lh
	return y


## A gauge: dark track, a gradient fill made of 2px columns, and an optional ghost chunk (a preview).
static func bar(ci: CanvasItem, T: Dictionary, r: Rect2, v: float, m: float, pair: Array,
		ghost := 0.0, blink := false) -> void:
	ci.draw_rect(r, Color("000000"))
	ci.draw_rect(r.grow(-2), T["track"])
	var inner := r.grow(-2)
	var fw := floorf(inner.size.x * clampf(v / maxf(1.0, m), 0.0, 1.0) / 2.0) * 2.0
	var c0: Color = pair[0]
	var c1: Color = pair[1]
	var x := 0.0
	while x < fw:
		var c := c0.lerp(c1, x / maxf(2.0, inner.size.x))
		ci.draw_rect(Rect2(inner.position.x + x, inner.position.y, 2, inner.size.y), c)
		x += 2.0
	if fw > 0:
		ci.draw_rect(Rect2(inner.position.x, inner.position.y, fw, 2), Color(1, 1, 1, 0.28))
	if ghost > 0.0:
		var gw := floorf(inner.size.x * clampf(ghost / maxf(1.0, m), 0.0, 1.0) / 2.0) * 2.0
		var gx := inner.position.x + fw - gw
		var gc := Color(1, 1, 1, 0.85) if not blink else Color(1, 0.3, 0.25, 0.9)
		var i := 0.0
		while i < gw:
			ci.draw_rect(Rect2(gx + i, inner.position.y, 2, inner.size.y), gc if int(i / 2.0) % 2 == 0 else gc.darkened(0.5))
			i += 2.0


## A stat row: tag, gauge, and "v/m" sitting on top of the gauge's right end.
static func gauge(ci: CanvasItem, T: Dictionary, x: float, y: float, w: float, tag: String, v: float,
		m: float, pair: Array, ghost := 0.0) -> void:
	text(ci, T, x, y - 4, tag, T["small_fs"], T["label"])
	bar(ci, T, Rect2(x + 46, y + 4, w - 46 - 44, 12), v, m, pair, ghost)
	text(ci, T, x, y - 4, "%d/%d" % [v, m], T["small_fs"], T["text"], HORIZONTAL_ALIGNMENT_RIGHT, w)


## A portrait in a frame. crop: 0 = the whole square, otherwise a wide band around the face.
static func portrait(ci: CanvasItem, T: Dictionary, id: String, r: Rect2, dim := false, wide := false) -> void:
	ci.draw_rect(r, Color("000000"))
	var mod := Color(0.42, 0.42, 0.5) if dim else Color.WHITE
	for p in ["_backdrop", ""]:
		var t := tex("res://assets/party/portraits/%s%s.png" % [id, p])
		if t == null:
			continue
		var sz := t.get_size()
		var k := sz.x * 0.045
		var src := Rect2(k, k, sz.x - 2 * k, sz.y - 2 * k)
		if wide:
			# keep the face: a band from 8% to 8% + h/w of the width
			var h := src.size.x * r.size.y / r.size.x
			src = Rect2(src.position.x, src.position.y + src.size.y * 0.06, src.size.x, h)
		ci.draw_texture_rect_region(t, r.grow(-2), src, mod)
	ring(ci, r, T["inset_line"])


static func icon(ci: CanvasItem, name: String, x: float, y: float, native := 16, s := 2.0, mod := Color.WHITE) -> void:
	var t := tex("res://assets/icons/%s_%d.png" % [name, native])
	if t:
		ci.draw_texture_rect(t, Rect2(x, y, native * s, native * s), false, mod)


static func tri(ci: CanvasItem, x: float, y: float, s: float, c: Color, down := true) -> void:
	var pts := PackedVector2Array([Vector2(x - s, y - s / 2), Vector2(x + s, y - s / 2), Vector2(x, y + s / 2)]) if down \
		else PackedVector2Array([Vector2(x - s, y + s / 2), Vector2(x + s, y + s / 2), Vector2(x, y - s / 2)])
	ci.draw_colored_polygon(pts, c)
