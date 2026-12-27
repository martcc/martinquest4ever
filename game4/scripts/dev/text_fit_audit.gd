extends Node
## Dev only: `godot -- --text-audit=FILE` (works alongside any dev shot script or the autopilot).
## Every frame it checks all text on screen: NightUI text (night_ui.gd records what spills out of
## its panel, past its slot or off screen) and every visible Label / RichTextLabel (cut off, more
## lines than are shown, or sticking out of the panel it sits in). Findings are written to FILE on exit.

var out_path := ""
var issues := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	NightUI.audit_on = true


var _seen := 0


func _process(_d: float) -> void:
	_walk(get_tree().root)
	var n := issues.size() + NightUI.audit_issues.size()
	if n != _seen:
		_seen = n
		dump()


func _walk(n: Node) -> void:
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return
	if n is Label:
		_moved(n)
		_check_label(n)
	elif n is RichTextLabel:
		_moved(n)
		_check_rich(n)
	for c in n.get_children():
		_walk(c)


func _box_of(c: Control) -> Control:
	var p := c.get_parent()
	while p != null and p is Control:
		if p is Panel or p is PanelContainer or p is NinePatchRect or p is ColorRect or p is TextureRect:
			if (p as Control).size.x > 4 and (p as Control).size.y > 4:
				return p
		p = p.get_parent()
	return null


var _where := {}
var _deps := {}


## A label that later sits somewhere else (or shows other text) was mid-animation: drop its findings.
func _moved(c: Control) -> void:
	var id := c.get_instance_id()
	var now := [c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size), _text_of(c)]
	if _where.has(id) and (not (_where[id][0] as Rect2).is_equal_approx(now[0]) or _where[id][1] != now[1]):
		for k in _deps.get(id, []):
			issues.erase(k)
		_deps.erase(id)
	_where[id] = now


func _text_of(c: Control) -> String:
	return (c as Label).text if c is Label else (c as RichTextLabel).get_parsed_text()


func _note(c: Control, s: String, why: String) -> void:
	var key := "%s (%s)|%s|%s" % [c.name, _owner_name(c), s.replace("\n", " / "), why]
	issues[key] = true
	var id := c.get_instance_id()
	if not _deps.has(id):
		_deps[id] = []
	_deps[id].append(key)


func _owner_name(c: Node) -> String:
	var p := c
	while p != null:
		if p.get_script() != null:
			return p.get_script().resource_path.get_file()
		p = p.get_parent()
	return "?"


func _check_label(l: Label) -> void:
	var s := l.text
	if l.visible_ratio < 1.0 or l.visible_characters >= 0:
		pass # typing in progress: still check the full text's layout
	if s.strip_edges() == "" or _faded(l):
		return
	if l.get_line_count() > l.get_visible_line_count():
		_note(l, s, "only %d of %d lines fit" % [l.get_visible_line_count(), l.get_line_count()])
		return
	var font := l.get_theme_font(&"font")
	var fs := l.get_theme_font_size(&"font_size")
	if l.autowrap_mode == TextServer.AUTOWRAP_OFF and (l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING):
		for line in s.split("\n"):
			if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > l.size.x + 1:
				_note(l, s, "cut off at %d px" % int(l.size.x))
				return
	_check_rect(l, s, font, fs)


func _check_rect(l: Control, s: String, font: Font, fs: int) -> void:
	# the glyphs' real extent, not the control's (a centred label can be wider than its text)
	var g := l.get_global_rect()
	var vp := l.get_viewport_rect()
	var xf := l.get_global_transform_with_canvas()
	var gr := xf * Rect2(Vector2.ZERO, l.size)
	var tw := 0.0
	for line in s.split("\n"):
		tw = maxf(tw, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	if l is Label and (l as Label).autowrap_mode == TextServer.AUTOWRAP_OFF and tw > l.size.x + 1:
		pass
	# (labels out in the world, like a sign over a door, scroll off with the camera: that's fine)
	if l.get_canvas_layer_node() != null and not vp.grow(2).encloses(gr) and vp.intersects(gr):
		_note(l, s, "off screen (%s)" % str(gr))
		return
	var b := _box_of(l)
	if b != null:
		var bg := b.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, b.size)
		if not bg.grow(2).encloses(gr) and gr.intersects(bg):
			_note(l, s, "sticks out of %s %s" % [b.name, str(bg)])


## Hidden by a see-through parent (the battle keeps its old blue windows built at alpha 0).
func _faded(c: CanvasItem) -> bool:
	var a := c.modulate.a * c.self_modulate.a
	var p := c.get_parent()
	while p != null and a > 0.05:
		if p is CanvasItem:
			a *= (p as CanvasItem).modulate.a
		elif p is CanvasLayer and not (p as CanvasLayer).visible:
			return true
		p = p.get_parent()
	return a < 0.05


func _check_rich(r: RichTextLabel) -> void:
	var s := r.get_parsed_text()
	if s.strip_edges() == "" or _faded(r) or r.fit_content or r.scroll_active:
		return
	if r.get_content_height() > r.size.y + 2:
		_note(r, s, "content %d px tall in a %d px box" % [r.get_content_height(), int(r.size.y)])


func _exit_tree() -> void:
	dump()


func dump() -> void:
	var all := issues.keys()
	for k in NightUI.audit_issues.keys():
		all.append(k)
	all.sort()
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f:
			for k in all:
				f.store_line(k)
	print("TEXT AUDIT: %d issue(s)" % all.size())
