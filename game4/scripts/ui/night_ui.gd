class_name NightUI
extends RefCounted
## The NIGHT SHIFT look (menu option A): dark violet glass panels with a fine dither and a thin
## double border, slate selection bars, the Jersey 10 pixel font, gold for what matters.
## Everything is drawn from a CanvasItem's _draw with these helpers; NightUI.PAL is the palette.
## The battle HUD (battle_hud.gd), the TAB menu (game_menu.gd) and the talk box use it.

const JERSEY := preload("res://assets/fonts/Jersey10-Regular.ttf")
const PRESS := preload("res://assets/fonts/PressStart2P-Regular.ttf")

static var _fonts := {}
static var _tex := {}

## Dev only (scripts/dev/text_fit_audit.gd): when on, every panel/inset and every piece of text
## drawn through these helpers is recorded, and text that spills out of its box, past the width it
## was given or off the screen is listed in audit_issues (key -> description).
static var audit_on := false
static var audit_issues := {}
static var _audit_boxes := {}
static var _audit_texts := {}
static var _audit_where := {}
static var _audit_seen := {}
static var _audit_deps := {}


## Each canvas item's boxes and text are compared only with what the same _draw put up: they're
## cleared when its draw ends (our handler is connected after the item's own, so it runs last).
static func _audit_track(ci: CanvasItem) -> int:
	var id := ci.get_instance_id()
	if not _audit_boxes.has(id):
		_audit_boxes[id] = []
		_audit_texts[id] = []
		ci.draw.connect(_audit_clear.bind(id))
	# (a handler connected during a draw misses that draw's end: a new frame starts clean too)
	var fr := Engine.get_process_frames()
	if _audit_seen.get(id, fr) != fr:
		_audit_clear(id)
	_audit_seen[id] = fr
	return id


static func _audit_clear(id: int) -> void:
	_audit_boxes[id] = []
	_audit_texts[id] = []


static func _audit_box(ci: CanvasItem, r: Rect2) -> void:
	if not audit_on:
		return
	var id := _audit_track(ci)
	_audit_boxes[id].append(r)
	# a box drawn over text that's already there (and isn't inside it) hides part of that text
	for o: Array in _audit_texts[id]:
		var tr: Rect2 = o[0]
		if r.grow(-2).intersects(tr) and not r.encloses(tr):
			var key := "%s|%s|covered by a box drawn over it at (%d,%d)" % [ci.get_script().resource_path.get_file() if ci.get_script() else ci.name, o[1], int(r.position.x), int(r.position.y)]
			audit_issues[key] = true
			var sk := "%d|%s" % [id, o[1]]
			if not _audit_deps.has(sk):
				_audit_deps[sk] = []
			_audit_deps[sk].append(key)


static func _audit_text(ci: CanvasItem, f: Font, x: float, y: float, s: String, fs: int, align: int, w: float) -> void:
	# (the very first frames can run one item's _draw twice without a frame between: skip them)
	if not audit_on or s.strip_edges() == "" or Engine.get_process_frames() < 2:
		return
	_audit_track(ci)
	var sw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x0 := x
	if w > 0.0:
		if align == HORIZONTAL_ALIGNMENT_RIGHT:
			x0 = x + w - sw
		elif align == HORIZONTAL_ALIGNMENT_CENTER:
			x0 = x + (w - sw) / 2.0
	var r := Rect2(x0, y + f.get_ascent(fs) * 0.25, sw, f.get_ascent(fs) * 0.75 + f.get_descent(fs) * 0.5)
	var tid := ci.get_instance_id()
	var g := ci.get_global_transform_with_canvas() * r
	var sk := "%d|%s" % [tid, s]
	# text that later shows up somewhere else was mid-slide: drop what was found there
	if _audit_where.has(sk) and not (_audit_where[sk] as Rect2).is_equal_approx(g):
		for k in _audit_deps.get(sk, []):
			audit_issues.erase(k)
		_audit_deps.erase(sk)
	_audit_where[sk] = g
	var why := ""
	var deps := [sk]
	if w > 0.0 and sw > w + 1.0:
		why = "wider than its %d px slot by %d px" % [int(w), int(sw - w)]
	if why == "" and not ci.get_viewport_rect().grow(1).encloses(g):
		why = "off screen"
	if why == "":
		var best := Rect2()
		for b: Rect2 in _audit_boxes.get(tid, []):
			if b.has_point(Vector2(x0 + 2, y + f.get_ascent(fs) * 0.5)) and (best.size == Vector2.ZERO or b.get_area() < best.get_area()):
				best = b
		if best.size != Vector2.ZERO and not best.grow(2).encloses(r):
			why = "spills out of its %dx%d box at (%d,%d)" % [int(best.size.x), int(best.size.y), int(best.position.x), int(best.position.y)]
	if why == "":
		for o: Array in _audit_texts.get(tid, []):
			var orr: Rect2 = o[0]
			if String(o[1]) != s and orr.grow(-1).intersects(r.grow(-1)) and not (orr.encloses(r) or r.encloses(orr)):
				why = "overlaps \"%s\"" % o[1]
				deps.append("%d|%s" % [tid, o[1]])
				break
	_audit_texts[tid].append([r, s])
	if why != "":
		var key := "%s|%s|%s" % [ci.get_script().resource_path.get_file() if ci.get_script() else ci.name, s, why]
		audit_issues[key] = true
		if OS.has_environment("AUDIT_DEBUG"):
			print("AUDITDBG ", Engine.get_frames_drawn(), " ", Engine.get_process_frames(), " ", key)
		for d in deps:
			if not _audit_deps.has(d):
				_audit_deps[d] = []
			_audit_deps[d].append(key)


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


## The "!" badge that shows a level up is waiting: a gold disc with a dark "!", gently bobbing.
## Used next to MENU (the hint bar, the phone's MENU button) and on that character in the menu.
static func alert_badge(ci: CanvasItem, center: Vector2, r := 11.0) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var c := center + Vector2(0, -absf(sin(t * 4.0)) * 3.0)
	ci.draw_circle(c, r + 2.0, Color(0.04, 0.03, 0.07, 0.9))
	ci.draw_circle(c, r, Color("ffc83d"))
	var f := font("jersey")
	var fs := int(r * 2.0)
	var w := f.get_string_size("!", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_string(f, c + Vector2(-w / 2.0, (f.get_ascent(fs) - f.get_descent(fs)) / 2.0), "!",
			HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("0b0a12"))


# ---------------------------------------------------------------- the palette

static var PAL: Dictionary = theme_a()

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
		"power": [Color("b8801a"), Color("f8dc50")],
		"track": Color("0a0910"), "shadow": Color(0, 0, 0, 0.85),
		"log_box": false, "inset": Color("0c0a14"), "inset_line": Color("2c2539"),
		"cursor": "bar",
	}


# ---------------------------------------------------------------- primitives

## A ring of 2px lines with the corner pixels left out, so the frame reads as rounded.
static func ring(ci: CanvasItem, r: Rect2, c: Color, t := 2.0) -> void:
	ci.draw_rect(Rect2(r.position.x + t, r.position.y, r.size.x - 2 * t, t), c)
	ci.draw_rect(Rect2(r.position.x + t, r.end.y - t, r.size.x - 2 * t, t), c)
	ci.draw_rect(Rect2(r.position.x, r.position.y + t, t, r.size.y - 2 * t), c)
	ci.draw_rect(Rect2(r.end.x - t, r.position.y + t, t, r.size.y - 2 * t), c)


static func panel(ci: CanvasItem, T: Dictionary, r: Rect2, alpha := 1.0) -> void:
	_audit_box(ci, r)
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
	_audit_box(ci, r)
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
## The pointing cursor: the white glove with the blue cuff (blue.gd draws it), fingertip at (x, y).
static func hand(ci: CanvasItem, x: float, y: float, _s := 2.0) -> void:
	preload("res://scripts/ui/blue.gd").hand(ci, x, y)


static func text(ci: CanvasItem, T: Dictionary, x: float, y: float, s: String, fs := 0, col = null,
		align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, which := "font") -> float:
	var f := font(String(T[which]))
	if fs <= 0:
		fs = int(T["fs"] if which == "font" else T["head_fs"])
	var c: Color = T["text"] if col == null else col
	var base := y + f.get_ascent(fs)
	_audit_text(ci, f, x, y, s, fs, align, w)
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


## The biggest text size that shows all of s in a box w x h: sizes is a list of [font size, line
## height], biggest first. Returns {"fs", "lh", "lines"}; if even the last size is too big, that one
## (the box then scrolls, as scroll_text does). head: lines already above the text in the box.
static func fit(T: Dictionary, s: String, w: float, h: float, sizes: Array, head := 0) -> Dictionary:
	var best := {}
	for sz: Array in sizes:
		var fs := int(sz[0])
		var lh := float(sz[1])
		var ls := lines(T, s, w, fs)
		best = {"fs": fs, "lh": lh, "lines": ls}
		if ls.size() + head <= int(h / lh):   # as scroll_text counts the rows it has
			break
	return best


## Text in a box that may hold more than fits: it shows what fits and, after a pause, scrolls a line
## at a time to the end, then starts over (t: seconds since the text was put up). Small arrows
## say there's more above or below. cols: one colour per line, or empty for col.
static func scroll_text(ci: CanvasItem, T: Dictionary, r: Rect2, lines: Array, fs: int, col: Color,
		lh: float, t: float, cols: Array = []) -> void:
	var fit := maxi(1, int(r.size.y / lh))
	var over := maxi(0, lines.size() - fit)
	if audit_on:
		for l in lines:
			var lw := width(T, String(l), fs)
			if lw > r.size.x + 1:
				audit_issues["%s|%s|wider than its %d px text area by %d px" % [ci.get_script().resource_path.get_file() if ci.get_script() else ci.name, l, int(r.size.x), int(lw - r.size.x)]] = true
	if audit_on and over > 0:
		audit_issues["%s|%s|SCROLLS: %d lines in room for %d" % [ci.get_script().resource_path.get_file() if ci.get_script() else ci.name, " ".join(lines), lines.size(), fit]] = true
	var top := 0
	if over > 0:
		var cycle := 2.0 + over * 1.4 + 2.0
		var k := fmod(t, cycle)
		top = clampi(int((k - 2.0) / 1.4) + 1, 0, over) if k > 2.0 else 0
	for i in mini(fit, lines.size() - top):
		var c: Color = cols[top + i] if top + i < cols.size() else col
		text(ci, T, r.position.x, r.position.y + i * lh, String(lines[top + i]), fs, c)
	if top > 0:
		tri(ci, r.end.x - 4, r.position.y + 4, 5, T["dim"], false)
	if top < over:
		tri(ci, r.end.x - 4, r.end.y - 6, 5, T["dim"])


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
		# the drain can't be more than what's left, so it never runs out of the bar
		var gw := minf(fw, floorf(inner.size.x * clampf(ghost / maxf(1.0, m), 0.0, 1.0) / 2.0) * 2.0)
		var gx := inner.position.x + fw - gw
		var gc := Color(1, 1, 1, 0.85) if not blink else Color(1, 0.3, 0.25, 0.9)
		var i := 0.0
		while i < gw:
			ci.draw_rect(Rect2(gx + i, inner.position.y, 2, inner.size.y), gc if int(i / 2.0) % 2 == 0 else gc.darkened(0.5))
			i += 2.0


## A stat row: tag, gauge, and "v/m" sitting on top of the gauge's right end.
## POWER as cells (Kirtinator's battery, Martin): a tag, then one rounded yellow chunk per cell, lit or empty.
static func cells(ci: CanvasItem, T: Dictionary, x: float, y: float, w: float, tag: String, v: int, m: int) -> void:
	text(ci, T, x, y - 4, tag, T["small_fs"], T["label"])
	var bx := x + 46
	var bw := w - 46 - 8
	var cw := minf(26.0, floorf((bw - (m - 1) * 3) / maxf(1, m)))
	for i in m:
		var cr := Rect2(bx + i * (cw + 3), y + 2, cw, 14)
		var on := i < v
		var fill := Color("f4d03f") if on else Color(0.16, 0.15, 0.2)
		# a rounded chunk: corners cut by a pixel, a light top, a darker bottom
		ci.draw_rect(Rect2(cr.position.x + 2, cr.position.y, cr.size.x - 4, cr.size.y), Color("000000"))
		ci.draw_rect(Rect2(cr.position.x, cr.position.y + 2, cr.size.x, cr.size.y - 4), Color("000000"))
		ci.draw_rect(Rect2(cr.position.x + 2, cr.position.y + 2, cr.size.x - 4, cr.size.y - 4), fill)
		ci.draw_rect(Rect2(cr.position.x + 1, cr.position.y + 3, cr.size.x - 2, cr.size.y - 6), fill)
		if on:
			ci.draw_rect(Rect2(cr.position.x + 3, cr.position.y + 3, cr.size.x - 6, 2), Color(1, 1, 0.8, 0.7))
			ci.draw_rect(Rect2(cr.position.x + 2, cr.end.y - 4, cr.size.x - 4, 2), Color("b8901a"))
	# the battery's cap
	ci.draw_rect(Rect2(bx + m * (cw + 3) - 1, y + 6, 4, 6), Color(0.55, 0.55, 0.6))


static func gauge(ci: CanvasItem, T: Dictionary, x: float, y: float, w: float, tag: String, v: float,
		m: float, pair: Array, ghost := 0.0) -> void:
	text(ci, T, x, y - 4, tag, T["small_fs"], T["label"])
	bar(ci, T, Rect2(x + 46, y + 4, w - 46 - 44, 12), v, m, pair, ghost)
	text(ci, T, x, y - 4, "%d/%d" % [v, m], T["small_fs"], T["text"], HORIZONTAL_ALIGNMENT_RIGHT, w)


## A portrait in a frame. crop: 0 = the whole square, otherwise a wide band around the face.
static func portrait(ci: CanvasItem, T: Dictionary, id: String, r: Rect2, dim := false, wide := false) -> void:
	ci.draw_rect(r, Color("000000"))
	var mod := Color(0.42, 0.42, 0.5) if dim else Color.WHITE
	# Joseph + Kirtinator are one character once Kirtinator is online: both faces in one portrait
	if id == "joseph" and RPG.kirti_on():
		id = "joseph_kirtinator"
	# Sanjeev + the guardian spirit he picked, the same way (tools/build_duo_portraits.py)
	if id == "sanjeev":
		for sp: String in ["boneyard", "magna_carta", "beamer"]:
			if RPG.has_flag("sanjeev/spirit_" + sp):
				id = "sanjeev_" + sp
				break
	if wide and tex("res://assets/party/portraits/%s_wide.png" % id) != null:
		# a portrait made for the wide band (the battle cards): drawn whole, no crop
		for p in ["_wide_backdrop", "_wide"]:
			var wt := tex("res://assets/party/portraits/%s%s.png" % [id, p])
			if wt != null:
				ci.draw_texture_rect(wt, r.grow(-2), false, mod)
		ring(ci, r, T["inset_line"])
		return
	if tex("res://assets/party/portraits/%s.png" % id) == null:
		_sprite_face(ci, T, id, r, mod)
		return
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


static var _faces := {}

## No portrait (STAR PLAYER, Miya): the head of the first idle frame, on the gym-floor colour.
static func _sprite_face(ci: CanvasItem, T: Dictionary, id: String, r: Rect2, mod: Color) -> void:
	if not _faces.has(id):
		_faces[id] = null
		for p in ["res://assets/enemies/%s_idle.png" % id, "res://assets/enemies/%s_stand.png" % id]:
			if not ResourceLoader.exists(p):
				continue
			var t: Texture2D = load(p)
			var img := t.get_image()
			var fw := img.get_height() if img.get_width() % 128 != 0 else 128
			fw = 96 if img.get_width() % 96 == 0 and img.get_width() % 128 != 0 else fw
			var used := img.get_region(Rect2i(0, 0, mini(fw, img.get_width()), img.get_height())).get_used_rect()
			var side := maxi(8, int(used.size.x * 0.8))
			var src := Rect2(used.position.x + (used.size.x - side) / 2.0, used.position.y, side, side)
			_faces[id] = [t, src]
			break
	ci.draw_rect(r.grow(-2), Color("3a2a22"))
	var f: Variant = _faces[id]
	if f != null:
		ci.draw_texture_rect_region(f[0], r.grow(-2), f[1], mod)
	ring(ci, r, T["inset_line"])
