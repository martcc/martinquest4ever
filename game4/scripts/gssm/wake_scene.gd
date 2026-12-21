extends CanvasLayer
## Chapter 1 opening (new game only). You come to on the courtyard lawn inside a cloud of darkness:
## only your own character is visible, and the clear spot around you throbs like a headache.
## You talk to yourself, get up, close your eyes (eyelids shut the screen) and count to three.
## The other two lie somewhere else in the courtyard, out of sight in the dark. You open your
## eyes, the picture starts close on you and pulls back over the courtyard with the wind blowing,
## and at the end of the pull-back the other two get up (the level does that part).
##
## Lines are in LINES below. The level calls play() once the screen starts fading in.

## What you say, in order. "player" is whoever you picked.
const LINES := {
	"lying": [["player", "ughhh... my head... it's pounding..."]],
	"standing": [["player", "i need to get it together..."]],
	"eyes_closed": [
		["player", "..."],
		["player", "ok... on three..."],
		["player", "one..."],
		["player", "two..."],
	],
	"eyes_open": [
		["player", "...."],
		["player", "what the fuck?"],
	],
}

## How close the picture starts when you open your eyes, and how long the pull-back takes.
@export var close_zoom := 2.2
@export var zoom_out_time := 4.5
## Extra time on the wide shot, wind still blowing, before the others get up.
@export var linger_time := 1.6
const WIND := preload("res://assets/sfx/wind.wav")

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
	# A slow blink that stays shut.
	await _eyes(0.35, 0.5)
	await _eyes(0.6, 0.35)
	await _eyes(0.0, 0.9)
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
	# The wind dies down by itself while the others get up.
	create_tween().tween_property(wind, "volume_db", -40.0, 3.0).finished.connect(wind.queue_free)
	_rect.visible = false
