extends Node2D
## The dorm elevator ride (Martin, 2026-12-26): the doors slide open, the party walks in, the doors close, the
## ride (a ding, the motor), and on the other floor the same backwards: the doors open, everyone steps out, the
## doors close behind them. The doors are cut from the area's own background (tools/build_boys_dorm.py
## elevator(): leaves bg x cx-18..cx+18, y 50..112) and slide apart inside the doorway.
## sac_story.gd _elevator_ride drives it. Sounds: tools/sfx_recorded/build_elevator_sfx.py.

const S_DING := preload("res://assets/sfx/elevator_ding.wav")
const S_DOORS := preload("res://assets/sfx/elevator_doors.wav")
const S_RIDE := preload("res://assets/sfx/elevator_ride.wav")
const HALF := 18          # bg px: each leaf's width
const TOP := 50           # bg px: the door top
const BOT := 112          # bg px: the floor line

var level: Node
var cx := 0.0             # the doorway's middle, in world px
var _hole: ColorRect      # the doorway: the lit car inside, the leaves clipped to it
var _left: Sprite2D
var _right: Sprite2D


func setup(lv: Node, x: float) -> void:
	level = lv
	cx = x
	var S: float = lv.SCALE
	var bx := roundf(x / S)
	position = Vector2((bx - HALF) * S, TOP * S)
	_hole = ColorRect.new()
	_hole.size = Vector2(HALF * 2, BOT - TOP)
	_hole.scale = Vector2.ONE * S
	_hole.color = Color(0.86, 0.8, 0.62)   # the car's warm light
	_hole.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	add_child(_hole)
	# the back of the car: a darker panel and a handrail, so it reads as a room
	var back := ColorRect.new()
	back.position = Vector2(3, 6)
	back.size = Vector2(HALF * 2 - 6, BOT - TOP - 6)
	back.color = Color(0.62, 0.56, 0.44)
	_hole.add_child(back)
	var rail := ColorRect.new()
	rail.position = Vector2(3, 34)
	rail.size = Vector2(HALF * 2 - 6, 1)
	rail.color = Color(0.85, 0.85, 0.82)
	_hole.add_child(rail)
	var tex: Texture2D = lv._bg.texture
	_left = _leaf(tex, Rect2(bx - HALF, TOP, HALF, BOT - TOP))
	_right = _leaf(tex, Rect2(bx, TOP, HALF, BOT - TOP))
	_right.position.x = HALF
	lv.add_child(self)
	lv.move_child(self, lv._decals.get_index() + 1)


func _leaf(tex: Texture2D, r: Rect2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	s.region_rect = r
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hole.add_child(s)
	return s


func _sfx(stream: AudioStream, db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	add_child(p)
	p.play()
	return p


func _doors(open: bool) -> void:
	_sfx(S_DOORS, -4.0)
	var tw := create_tween().set_parallel().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_left, "position:x", -HALF + 1.0 if open else 0.0, 1.1)
	tw.tween_property(_right, "position:x", HALF * 2 - 1.0 if open else float(HALF), 1.1)
	await tw.finished


func open() -> void:
	await _doors(true)


func close() -> void:
	await _doors(false)


func ding() -> void:
	_sfx(S_DING, -6.0)


func ride() -> void:
	_sfx(S_RIDE, -2.0)
	# timed, not on the player's finished signal (which never comes without an audio device)
	await get_tree().create_timer(S_RIDE.get_length()).timeout
