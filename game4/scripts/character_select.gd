extends Node2D
## Chapter 1 character select: Joseph, Sanjeev or Ben. Left/right to choose, confirm (U, Enter,
## Space, E or A) to pick. Whoever you pick is who wakes up in the courtyard.

const SPOTS := [262.0, 512.0, 762.0]
const FEET_Y := 420.0

var _index := 0
var _leaving := false
var _members: Array[PartyMember] = []
var _names: Array[Label] = []
var _time := 0.0

@onready var arrow: Label = $Arrow


func _ready() -> void:
	_index = maxi(0, Game.PARTY.find(Game.player_character))
	for i in Game.PARTY.size():
		var id: String = Game.PARTY[i]
		var m := PartyMember.new()
		m.id = id
		m.position = Vector2(SPOTS[i], FEET_Y)
		m.facing = -1 if i == 2 else 1
		add_child(m)
		_members.append(m)
		var tag := Label.new()
		tag.text = Game.PARTY_INFO[id]["name"]
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.size = Vector2(240, 24)
		tag.position = Vector2(SPOTS[i] - 120.0, FEET_Y + 24.0)
		tag.add_theme_font_size_override("font_size", 16)
		tag.add_theme_color_override("font_outline_color", Color.BLACK)
		tag.add_theme_constant_override("outline_size", 8)
		add_child(tag)
		_names.append(tag)
	_refresh()


func _process(delta: float) -> void:
	_time += delta
	arrow.position.y = FEET_Y - 250.0 + sin(_time * 6.0) * 6.0
	if _leaving:
		return
	if Input.is_action_just_pressed(&"move_left") or Input.is_action_just_pressed(&"ui_left"):
		_move(-1)
	elif Input.is_action_just_pressed(&"move_right") or Input.is_action_just_pressed(&"ui_right"):
		_move(1)
	elif Input.is_action_just_pressed(&"confirm") or Input.is_action_just_pressed(&"interact") \
			or Input.is_action_just_pressed(&"ui_accept"):
		_pick()


func _move(step: int) -> void:
	_index = wrapi(_index + step, 0, _members.size())
	Game.play_select()
	_refresh()


func _refresh() -> void:
	for i in _members.size():
		var on := i == _index
		var color: Color = Game.PARTY_INFO[Game.PARTY[i]]["color"]
		_members[i].modulate = Color.WHITE if on else Color(0.4, 0.4, 0.45)
		_members[i].sprite.play(&"walk" if on else &"idle")
		_names[i].add_theme_color_override("font_color", color if on else Color(0.45, 0.45, 0.5))
	arrow.position.x = SPOTS[_index] - arrow.size.x / 2.0
	arrow.add_theme_color_override("font_color", Game.PARTY_INFO[Game.PARTY[_index]]["color"])


func _pick() -> void:
	_leaving = true
	Game.play_select()
	var id: String = Game.PARTY[_index]
	Game.set_player_character(id)
	if not Game.has_game():
		Game.set_chapter("courtyard")
	_members[_index].sprite.play(&"idle")
	# Little hop so you see who you picked.
	var tw := create_tween()
	tw.tween_property(_members[_index], "position:y", FEET_Y - 24.0, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(_members[_index], "position:y", FEET_Y, 0.12).set_ease(Tween.EASE_IN)
	await tw.finished
	Game.change_scene(Game.chapter_scene(), 0.8, -1.0)
