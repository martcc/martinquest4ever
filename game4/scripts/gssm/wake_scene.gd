extends CanvasLayer
## Chapter 1 opening (new game only). You come to on the courtyard lawn inside a cloud of darkness:
## only your own character is visible, and the clear spot around you throbs like a headache.
## You talk to yourself, get up, close your eyes (the screen cuts to black) and count to three.
## The other two lie somewhere else in the courtyard, out of sight in the dark. You open your
## eyes, the picture starts close on you and pulls back over the courtyard with the wind blowing,
## and at the end of the pull-back the other two get up (the level does that part). The wind
## settles into the courtyard's background noise, the other two walk over and the three of you
## talk it out (huddle()); then they line up behind you and you can move.
##
## Lines are in LINES below. The level calls play() once the screen starts fading in.

## What you say, in order. "player" is whoever you picked.
const LINES := {
	"lying": [["player", "Ughhh... my head... it's pounding..."]],
	"standing": [["player", "I need to get it together..."]],
	"eyes_closed": [
		["player", "..."],
		["player", "Ok... on three..."],
		["player", "One..."],
		["player", "Two..."],
	],
	"eyes_open": [
		["player", "...."],
		["player", "What the fuck?"],
	],
	# Third entry (optional) = portrait to use for that line instead of the speaker's own.
	"huddle_1": [
		["joseph", "Bro... what happened to the school?", "joseph_old"],
		["sanjeev", "Benjamin, what's going on?"],
		["ben", "Sanjeev. If I knew I would tell you."],
		["ben", "I woke up here, same as you."],
		["sanjeev", "Well... why am I wearing these robes... and..."],
	],
	# (sniff)
	"huddle_2": [
		["sanjeev", "WHAT IS THAT SMELL?"],
		["joseph", "God, that fucking REEKS."],
		["sanjeev", "Benjamin, do you smell that?"],
		["ben", "No, Sanjeev, I don't smell the rotting flesh 10 feet away from us."],
		["joseph", "Guys, seriously."],
		["joseph", "What happened to the school?", "joseph_old"],
		["ben", "I don't know. But it's clear a lot of things have changed since graduation."],
		["joseph", "Does anyone remember how we got here?"],
		["joseph", "Or how we got into these clothes?"],
		["sanjeev", "Joseph, why do you have a yarmulke on? I thought you got arrested at Columbia protesting for Palestine?"],
		["joseph", "Dude, I don't know."],
		["joseph", "I also have this Glizzy Staff?"],
		["ben", "You must be some sort of [b]Glizzy Rabi[/b]."],
		["ben", "And Sanjeev, you're wearing a blue robe, you're, like, the [b]Duke Wizard[/b]?"],
		["sanjeev", "Ok, and what are you?"],
		["ben", "Ummm. [b]Archer Guy[/b]?"],
	],
	# (Ben slips into his shadow)
	"huddle_3": [["sanjeev", "BENJAMIN!"]],
	# (Ben comes back out in the same spot)
	"huddle_4": [
		["sanjeev", "BENJAMIN! DON'T EVER DO THAT AGAIN!"],
		["joseph", "What the hell was that, Benjamin?"],
		["ben", "I have no idea... it just kinda happened."],
		["joseph", "I don't think you're a normal archer. You just slipped into your own shadow."],
		["sanjeev", "[b]The Shadow Born.[/b]"],
		["joseph", "Maybe we can all do stuff like that?"],
		["player", "Now isn't the time to think about that, we need to figure out what the hell is going on."],
		["player", "Let's stick together for now."],
	],
}

## How close the picture starts when you open your eyes, and how long the pull-back takes.
@export var close_zoom := 2.2
@export var zoom_out_time := 4.5
## Extra time on the wide shot, wind still blowing, before the others get up.
@export var linger_time := 1.6
const WIND := preload("res://assets/sfx/wind.wav")
const AMBIENCE := preload("res://assets/sfx/ambience.wav")
const SNIFF := preload("res://assets/sfx/sniff.wav")
## How far from you the other two stand in the huddle.
@export var huddle_gap := 115.0
@export var walk_speed := 200.0

var _ambience: AudioStreamPlayer

## Radius of the clear spot around you, in screen pixels.
@export var clear_radius := 170.0
## Soft edge of the clear spot.
@export var edge := 90.0
## Seconds per throb (two beats each, like a pulse).
@export var pulse_period := 1.15
## How much the spot shrinks on a beat.
@export var pulse_amount := 28.0

const SHADER := """
shader_type canvas_item;
uniform vec2 center;      // screen pixels
uniform float radius;
uniform float edge;
uniform float dark = 1.0; // 0 = no darkness at all
uniform float eye_open = 1.0; // 1 open, 0 shut
uniform vec2 screen_size;
void fragment() {
	vec2 p = SCREEN_UV * screen_size;
	float d = distance(p, center);
	float a = smoothstep(radius, radius + edge, d) * dark;
	// eyelids: an eye-shaped opening that closes top and bottom towards the middle
	vec2 q = (SCREEN_UV - vec2(0.5)) * vec2(1.0, screen_size.y / screen_size.x);
	float h = max(eye_open, 0.0001) * 0.42;
	float w = 0.62 + 0.5 * eye_open;
	float lens = (q.y * q.y) / (h * h) + (q.x * q.x) / (w * w);
	// fully open = no lids at all (not even in the corners)
	float lid = smoothstep(0.92, 1.0, lens) * (1.0 - smoothstep(0.9, 1.0, eye_open));
	COLOR = vec4(0.0, 0.0, 0.0, max(a, lid));
}
"""

var level: Node
var _rect: ColorRect
var _mat: ShaderMaterial
var _time := 0.0
var _dark := 1.0
var _radius_scale := 1.0


func _ready() -> void:
	layer = 7  # over the level and its HUD, under the talk box
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect.material = _mat
	_mat.set_shader_parameter("eye_open", 1.0)
	add_child(_rect)
	_update()


func _process(delta: float) -> void:
	_time += delta
	_update()


func _update() -> void:
	if level == null or level.player == null:
		return
	var vp := get_viewport()
	var size := vp.get_visible_rect().size
	var p: PartyMember = level.player
	# middle of the body on screen (a bit lower while lying down)
	var lying: bool = absf(p.sprite.rotation) > 0.3 or (p.sprite.animation == &"wake" and p.sprite.frame == 0)
	var world := p.global_position + Vector2(0, -40.0 if lying else -PartyMember.screen_height(p.id) * 0.5)
	var center := vp.get_canvas_transform() * world
	# heartbeat: two quick throbs then a rest
	var ph := fmod(_time, pulse_period) / pulse_period
	var beat := exp(-pow((ph - 0.08) / 0.05, 2.0)) + 0.7 * exp(-pow((ph - 0.3) / 0.05, 2.0))
	var r := (clear_radius - pulse_amount * beat) * _radius_scale
	_mat.set_shader_parameter("center", center)
	_mat.set_shader_parameter("radius", r)
	_mat.set_shader_parameter("edge", edge)
	_mat.set_shader_parameter("dark", _dark)
	_mat.set_shader_parameter("screen_size", size)


func _eyes(open: float, time: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float): _mat.set_shader_parameter("eye_open", v),
			float(_mat.get_shader_parameter("eye_open")), open, time).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


func play() -> void:
	var p: PartyMember = level.player
	await get_tree().create_timer(2.6).timeout
	await level.say_lines(LINES["lying"])
	await p.get_up(1.1)
	await get_tree().create_timer(0.4).timeout
	await level.say_lines(LINES["standing"])
	# Eyes shut: the screen just cuts to black (no eyelids closing; they only open).
	_mat.set_shader_parameter("eye_open", 0.0)
	await get_tree().create_timer(0.8).timeout
	await level.say_lines(LINES["eyes_closed"])
	# Eyes open: the picture is close on you, and the darkness is gone.
	var cam: Camera2D = level._camera
	var follow_y := cam.position.y
	cam.zoom = Vector2(close_zoom, close_zoom)
	cam.position = Vector2(p.position.x, p.position.y - PartyMember.screen_height(p.id) * 0.5)
	cam.reset_smoothing()
	_dark = 0.0
	await get_tree().create_timer(0.9).timeout
	await _eyes(0.5, 0.25)
	await _eyes(0.3, 0.2)
	await _eyes(1.0, 0.6)
	await level.say_lines(LINES["eyes_open"])
	# Pull back over the courtyard, wind blowing.
	var wind := AudioStreamPlayer.new()
	wind.stream = WIND
	wind.volume_db = -30.0
	add_child(wind)
	wind.play()
	create_tween().tween_property(wind, "volume_db", -8.0, 1.5)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cam, "zoom", Vector2.ONE, zoom_out_time)
	tw.tween_property(cam, "position:y", follow_y, zoom_out_time)
	await tw.finished
	await get_tree().create_timer(linger_time).timeout
	# The gust dies down into the courtyard's background noise (a quiet loop that stays on
	# while you're in the courtyard).
	_ambience = AudioStreamPlayer.new()
	var loop: AudioStreamWAV = AMBIENCE.duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = roundi(loop.get_length() * loop.mix_rate)  # whole file (data is compressed, so not bytes / 2)
	_ambience.stream = loop
	_ambience.volume_db = -40.0
	add_child(_ambience)
	_ambience.play()
	create_tween().tween_property(_ambience, "volume_db", -20.0, 3.0)
	create_tween().tween_property(wind, "volume_db", -40.0, 3.0).finished.connect(wind.queue_free)
	_rect.visible = false


## After everyone is up: the other two walk over, the talk, then they fall in behind you.
func huddle() -> void:
	var p: PartyMember = level.player
	var friends: Array = level.followers
	# whoever is left of you stands on your left, the other on your right
	var left: PartyMember = friends[0] if friends[0].position.x < friends[1].position.x else friends[1]
	var right: PartyMember = friends[1] if left == friends[0] else friends[0]
	await get_tree().create_timer(0.4).timeout
	_walk_to(left, p.position.x - huddle_gap)
	await _walk_to(right, p.position.x + huddle_gap)
	await get_tree().create_timer(0.4).timeout
	for f in friends:
		f.face_towards(p.position.x)
	await level.say_lines(LINES["huddle_1"])
	var sniff := AudioStreamPlayer.new()
	sniff.stream = SNIFF
	sniff.volume_db = -4.0
	add_child(sniff)
	sniff.play()
	await sniff.finished
	sniff.queue_free()
	await get_tree().create_timer(0.35).timeout
	await level.say_lines(LINES["huddle_2"])
	var ben := _member("ben")
	# Scripted, so nothing snaps him back to idle mid-melt (as the leader he'd otherwise be reset).
	ben.scripted = true
	await _sink(ben)
	await level.say_lines(LINES["huddle_3"])
	await _rise(ben)
	ben.scripted = false
	await level.say_lines(LINES["huddle_4"])
	# From here on they follow you again.
	for f in friends:
		f.hold = false


## The ambience fades out once you leave the courtyard; then this node goes.
func _physics_process(_delta: float) -> void:
	if _ambience and level and level.area_id != "courtyard":
		var a := _ambience
		_ambience = null
		create_tween().tween_property(a, "volume_db", -50.0, 1.5).finished.connect(queue_free)


func _member(id: String) -> PartyMember:
	if level.player.id == id:
		return level.player
	for f in level.followers:
		if f.id == id:
			return f
	return null


func _walk_to(m: PartyMember, x: float) -> void:
	var d := absf(x - m.position.x)
	if d < 4.0:
		return
	m.face(1 if x > m.position.x else -1)
	m.sprite.play(&"walk")
	var tw := create_tween()
	tw.tween_property(m, "position:x", x, d / walk_speed)
	await tw.finished
	m.sprite.play(&"idle")


## Ben melts into his own shadow and comes back up in the same spot (his battle "shadow" strip).
func _sink(m: PartyMember) -> void:
	await _frames(m, [0, 1, 2, 3, 4, 5, 6], 0.09)
	await get_tree().create_timer(0.5).timeout


func _rise(m: PartyMember) -> void:
	await _frames(m, [6, 5, 4, 3, 2, 1, 0], 0.08)
	m.sprite.play(&"idle")


func _frames(m: PartyMember, frames: Array, step: float) -> void:
	if not m.sprite.sprite_frames.has_animation(&"shadow"):
		return
	m.sprite.play(&"shadow")
	m.sprite.pause()
	for f in frames:
		m.sprite.frame = f
		await get_tree().create_timer(step).timeout
