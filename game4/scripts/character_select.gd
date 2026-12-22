extends Node2D
## Chapter 1 character select, shown on NEW GAME only. Three floppy disks slide down into the
## screen one after another, each with a tiny pixel avatar on its label and the character's title
## beside it. The picked disk sticks out to the right and their starting stat chart shows on the
## right. W/S (or A/D) to choose, confirm (U, Enter, Space, E or A) to pick. Any confirm press
## during the slide-in just finishes it. Whoever you pick is who wakes up in the courtyard.
## The disk art is made by tools/build_floppies.py.

## Top to bottom.
const ORDER := ["ben", "joseph", "sanjeev"]
const TITLES := {"ben": "The Shadow Born", "joseph": "The Glizzy Rabi", "sanjeev": "The Duke Wizard"}
## Title, name and chart colour per disk (the disk colours, brighter so they read on the dark screen).
const COLORS := {"ben": Color(0.6, 0.78, 0.36), "joseph": Color(0.95, 0.42, 0.36), "sanjeev": Color(0.42, 0.6, 1.0)}
const DISK_X := 150.0
const ROW_Y := [112.0, 272.0, 432.0]
const SCALE := 2.75
## How far the chosen disk sticks out.
const PICKED_SHIFT := 28.0
const TITLE_X := 250.0
const CHART_POS := Vector2(790.0, 290.0)

@export var slide_time := 0.55
@export var type_speed := 30.0

var _index := 0
var _ready_to_pick := false
var _leaving := false
var _disks: Array[Sprite2D] = []
var _titles: Array[Label] = []
var _chart: StatChart
var _name: Label
var _intro: Tween


func _ready() -> void:
	_index = maxi(0, ORDER.find(Game.player_character))
	for i in ORDER.size():
		var id: String = ORDER[i]
		var d := Sprite2D.new()
		d.texture = load("res://assets/ui/floppy_%s.png" % id)
		d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		d.scale = Vector2(SCALE, SCALE)
		d.position = Vector2(DISK_X, -120.0)
		add_child(d)
		_disks.append(d)
		var t := Label.new()
		t.text = TITLES[id]
		t.visible_characters = 0
		t.position = Vector2(TITLE_X, ROW_Y[i] - 14.0)
		t.size = Vector2(420, 32)
		t.add_theme_font_size_override("font_size", 20)
		t.add_theme_color_override("font_outline_color", Color.BLACK)
		t.add_theme_constant_override("outline_size", 8)
		add_child(t)
		_titles.append(t)

	_chart = StatChart.new()
	_chart.radius = 110.0
	_chart.font_size = 10
	_chart.position = CHART_POS
	# One scale for every spoke: the edge is the highest starting stat anyone in the party has.
	var best := 1.0
	for ax in StatChart.AXES:
		for id: String in ORDER:
			best = maxf(best, float(RPG.stats["party"][id].get(ax[0], 0)))
	for ax in StatChart.AXES:
		_chart.maxes[ax[0]] = best
	_chart.visible = false
	add_child(_chart)
	_name = Label.new()
	_name.position = Vector2(CHART_POS.x - 200.0, CHART_POS.y - 200.0)
	_name.size = Vector2(400, 30)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 18)
	_name.add_theme_color_override("font_outline_color", Color.BLACK)
	_name.add_theme_constant_override("outline_size", 8)
	_name.visible = false
	add_child(_name)

	# Slide in: all three disks slide in together from the left (no sound), then the titles type out.
	_refresh(false)
	for i in ORDER.size():
		_disks[i].position = Vector2(-160.0, ROW_Y[i])
	_intro = create_tween()
	_intro.tween_interval(0.4)
	for i in ORDER.size():
		var tw: Tween = _intro if i == 0 else _intro.parallel()
		tw.tween_property(_disks[i], "position:x", DISK_X, slide_time) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in ORDER.size():
		_intro.tween_property(_titles[i], "visible_characters", TITLES[ORDER[i]].length(),
				TITLES[ORDER[i]].length() / type_speed)
	_intro.tween_interval(0.2)
	_intro.finished.connect(_intro_done)


func _intro_done() -> void:
	for i in ORDER.size():
		_disks[i].position = Vector2(DISK_X, ROW_Y[i])
		_titles[i].visible_characters = -1
	_ready_to_pick = true
	_chart.visible = true
	_name.visible = true
	_refresh(true)


func _process(_delta: float) -> void:
	if _leaving:
		return
	var confirm := Input.is_action_just_pressed(&"confirm") or Input.is_action_just_pressed(&"interact") \
			or Input.is_action_just_pressed(&"ui_accept")
	if not _ready_to_pick:
		if confirm and _intro and _intro.is_running():
			_intro.kill()
			_intro_done()
		return
	if Input.is_action_just_pressed(&"move_up") or Input.is_action_just_pressed(&"ui_up") \
			or Input.is_action_just_pressed(&"move_left") or Input.is_action_just_pressed(&"ui_left"):
		_move(-1)
	elif Input.is_action_just_pressed(&"crouch") or Input.is_action_just_pressed(&"ui_down") \
			or Input.is_action_just_pressed(&"move_right") or Input.is_action_just_pressed(&"ui_right"):
		_move(1)
	elif confirm:
		_pick()


func _move(step: int) -> void:
	_index = wrapi(_index + step, 0, ORDER.size())
	Game.play_select()
	_refresh(true)


func _refresh(animate: bool) -> void:
	for i in ORDER.size():
		var on := i == _index and _ready_to_pick
		var color: Color = COLORS[ORDER[i]]
		_titles[i].add_theme_color_override("font_color", color if on else Color(0.5, 0.5, 0.55))
		_disks[i].modulate = Color.WHITE if on or not _ready_to_pick else Color(0.5, 0.5, 0.56)
		var x := DISK_X + (PICKED_SHIFT if on else 0.0)
		if animate:
			create_tween().tween_property(_disks[i], "position:x", x, 0.12).set_ease(Tween.EASE_OUT)
			create_tween().tween_property(_titles[i], "position:x", TITLE_X + (PICKED_SHIFT if on else 0.0), 0.12)
		else:
			_disks[i].position.x = x
	if _ready_to_pick:
		var id: String = ORDER[_index]
		var info: Dictionary = Game.PARTY_INFO[id]
		_chart.show_for(RPG.stats["party"][id], COLORS[id])
		_name.text = info["name"]
		_name.add_theme_color_override("font_color", COLORS[id])


func _pick() -> void:
	_leaving = true
	Game.play_select()
	var id: String = ORDER[_index]
	Game.set_player_character(id)
	if not Game.has_game():
		Game.set_chapter("courtyard")
	# The disk gets "inserted": a little hop, then it slides off to the left.
	var d := _disks[_index]
	var tw := create_tween()
	tw.tween_property(d, "position:y", ROW_Y[_index] - 16.0, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(d, "position:y", ROW_Y[_index], 0.1).set_ease(Tween.EASE_IN)
	tw.tween_property(d, "position:x", -140.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tw.finished
	Game.change_scene(Game.chapter_scene(), 0.8, -1.0)
