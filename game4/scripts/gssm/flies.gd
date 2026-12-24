extends Node2D
## Flies buzzing over something rotten: little dark dots darting around in a loose swarm, and a
## buzzing loop that gets louder the closer you are (2D sound, heard from the camera).
## Put it where the swarm should hover; the level adds one for things marked "flies": true.

@export var count := 24
## Size of the swarm (half width, half height) in pixels.
@export var spread := Vector2(150, 80)
## Beyond this distance you hear nothing; it gets louder towards the middle.
@export var hearing_radius := 700.0

## How loud the buzz is (Martin: soft).
const VOLUME_DB := -10.0
## Very soft while "quiet_until" (a flag) isn't set yet: Vishnu's flies, until the party has found him.
const QUIET_DB := -26.0
var quiet_until := ""

const BUZZ := preload("res://assets/sfx/flies.wav")
var _snd: AudioStreamPlayer2D

var _t := 0.0
var _flies: Array[Dictionary] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x)
	for i in count:
		_flies.append({
			"c": Vector2(rng.randf_range(-spread.x, spread.x) * 0.6, rng.randf_range(-spread.y, spread.y) * 0.6),
			"r": Vector2(rng.randf_range(20, 60), rng.randf_range(12, 34)),
			"f": Vector2(rng.randf_range(1.4, 3.2), rng.randf_range(1.9, 4.1)),
			"p": rng.randf() * TAU,
		})
	var snd := AudioStreamPlayer2D.new()
	var loop: AudioStreamWAV = BUZZ.duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = roundi(loop.get_length() * loop.mix_rate)  # whole file (data is compressed, so not bytes / 2)
	snd.stream = loop
	snd.max_distance = hearing_radius
	snd.attenuation = 1.6
	snd.volume_db = QUIET_DB if _quiet() else VOLUME_DB
	add_child(snd)
	snd.play()
	_snd = snd


func _quiet() -> bool:
	return quiet_until != "" and not RPG.has_flag(quiet_until)


func _process(delta: float) -> void:
	_t += delta
	if _snd:
		# eases up to full once the flag is set (after the scene, the buzz comes in slowly)
		_snd.volume_db = move_toward(_snd.volume_db, QUIET_DB if _quiet() else VOLUME_DB, delta * 3.0)
	queue_redraw()


func _draw() -> void:
	for f in _flies:
		var ph: float = f["p"]
		var fr: Vector2 = f["f"]
		var r: Vector2 = f["r"]
		# loopy figure-eight paths with a bit of jitter, like flies darting
		var p: Vector2 = f["c"] + Vector2(sin(_t * fr.x + ph) * r.x, sin(_t * fr.y * 1.3 + ph * 2.0) * r.y) \
				+ Vector2(sin(_t * 23.0 + ph * 5.0), cos(_t * 19.0 + ph * 3.0)) * 2.0
		draw_rect(Rect2(p.round(), Vector2(4, 4)), Color(0.02, 0.02, 0.03))
		# wings catching the light, flickering
		if int(_t * 30.0 + ph * 10.0) % 2 == 0:
			draw_rect(Rect2(p.round() + Vector2(-2, -2), Vector2(3, 2)), Color(0.85, 0.9, 0.95, 0.7))
			draw_rect(Rect2(p.round() + Vector2(3, -2), Vector2(3, 2)), Color(0.85, 0.9, 0.95, 0.7))
