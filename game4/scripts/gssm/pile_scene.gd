extends Node
## The courtyard pile of bodies, when you look at it (no roll). Ben wades into the middle of it
## and you decide whether he keeps looking. NO: he backs out and the others push to find another
## way in. YES: he digs through it, finds something, runs off to throw up, and the other two find
## Dr. Sris (a close-up picture cuts in): it's all the teachers.
## Looking again later just gets Sanjeev's "LET'S FIND A WAY INSIDE!".
##
## Ben's "rifle" (digging) and "puke_in"/"puke" (throwing up) animations come from his strips in
## party_member.gd; without them he crouches in place and throws up a stream of green pixels.
## "player" in a line = whoever you play.

const LINES := {
	"start": [["joseph", "This is disgusting..."]],
	"ben_in": [
		["sanjeev", "BENJAMIN! Get out of there!"],
		["ben", "There might be something useful in here, Sanjeev."],
	],
	"no": [
		["ben", "Alright, relax. I won't go in."],
		["sanjeev", "Stop messing around, Benjamin. Let's find a way inside."],
		["sanjeev", "Maybe we can find help in the school."],
		["joseph", "Well, we won't be able to go this way. The bodies are blocking the door."],
		["sanjeev", "Fine, we'll just find another way in. [b]We can go around.[/b]"],
	],
	"again": [["sanjeev", "LET'S FIND A WAY INSIDE!"]],
	# once they've found the way in (through the gym), "find a way inside" doesn't fit any more
	"again_inside": [["sanjeev", "We already found a way inside. Let's leave them be."]],
	"yes_joseph": [["joseph", "I agree with Benjamin. They could have something useful on them."]],
	"yes_sanjeev": [["sanjeev", "Alright, fine. But be quick. These flies keep landing on my robe."]],
	"digging": [["sanjeev", "This is so gross..."]],
	"is_that": [["ben", "... Is that ..."]],
	"what": [["joseph", "Benjamin? What is it??"]],
	"see": [
		["sanjeev", "Holy shit..."],
		["sanjeev", "No..."],
		["sanjeev", "It can't be..."],
	],
	"sris": [["sanjeev", "Dr. Sris..."]],
	"after": [
		["sanjeev", "These bodies... it's all the teachers..."],
		["joseph", "NO!!!!!!"],
		["joseph", "MRS. BUNN!!!!!!!!!!!!!!!!!!!!!!!!!"],
		["ben", "What sick bastard would do something like this?"],
		["sanjeev", "I don't know what's going on at this school, or why we're here, but something seriously fucked up is happening."],
		["sanjeev", "We need to find a way out of here, Benjamin."],
		["sanjeev", "I have this terrible feeling that something is watching us."],
	],
	"ben_ok": [["ben", "You're right, Sanjeev. I need to keep it together. Let's find a way inside."]],
}

const CLOSEUP := preload("res://assets/gssm/closeup_sris.png")
const REVEAL := preload("res://assets/sfx/reveal.wav")
## High suspense whine that creeps in under the close-up.
const UNEASY := preload("res://assets/sfx/uneasy.wav")
const PUKE := preload("res://assets/sfx/puke.wav")
## When to start puke.wav in puke_in: its retch leads in, so the gush lands on the gush frames.
const PUKE_DELAY := 0.3

@export var walk_speed := 200.0
@export var dig_time := 3.5

var level: Node
var thing: Dictionary
var _puke: CPUParticles2D
var _puking := false


func play() -> void:
	var flag := "courtyard/pile_scene"
	if RPG.has_flag(flag):
		await level.say_lines(LINES["again_inside" if RPG.has_flag("gym/mabel_met") else "again"])
		return
	var ben := _member("ben")
	var san := _member("sanjeev")
	var jo := _member("joseph")
	var friends: Array = level.followers
	for f in friends:
		f.hold = true
	for m in [ben, san, jo]:
		m.scripted = true
	var pile_x := float(thing["x"]) + 30.0

	await level.say_lines(LINES["start"])
	await _walk_to(ben, pile_x)
	ben.face(1)
	for m in [san, jo]:
		m.face_towards(ben.position.x)
	await level.say_lines(LINES["ben_in"])
	var you_are_ben: bool = level.player.id == "ben"
	var yes: bool = await level.dice.ask("SHOULD YOU KEEP LOOKING?" if you_are_ben else "SHOULD BENJAMIN KEEP LOOKING?", "")
	RPG.set_flag(flag)
	if not yes:
		Game.log_beat("gssm: pile, Ben backs out")
		await _walk_to(ben, pile_x - 170.0)
		ben.face_towards(san.position.x)
		await level.say_lines(LINES["no"])
		_release(friends)
		return

	Game.log_beat("gssm: pile, Ben keeps looking")
	RPG.set_flag("courtyard/found_sris")
	await level.say_lines(LINES["yes_sanjeev"] if level.player.id == "sanjeev" else LINES["yes_joseph"])
	# The other two step out to either side of him, so he's never hidden while he digs.
	_walk_to(san, pile_x - 150.0)
	await _walk_to(jo, pile_x + 150.0)
	san.face_towards(ben.position.x)
	jo.face_towards(ben.position.x)
	ben.face(1)
	_start_digging(ben)
	await get_tree().create_timer(1.2).timeout
	await level.say_lines(LINES["digging"])
	await get_tree().create_timer(dig_time).timeout
	await level.say_lines(LINES["is_that"])
	_stop_digging(ben)
	ben.sprite.play(&"idle")
	await get_tree().create_timer(1.6).timeout
	# He bolts to the side and throws up.
	await _walk_to(ben, pile_x - 260.0, 2.4)
	ben.face(-1)
	_puking = true
	_start_puking(ben)
	await get_tree().create_timer(0.6).timeout
	await level.say_lines(LINES["what"])
	# The other two go up to where he was.
	_walk_to(san, pile_x - 40.0)
	await _walk_to(jo, pile_x + 40.0)
	san.face(1)
	jo.face(1)
	await get_tree().create_timer(0.6).timeout
	await level.say_lines(LINES["see"])
	var whine := AudioStreamPlayer.new()
	whine.stream = UNEASY
	whine.volume_db = -6.0
	add_child(whine)
	whine.play()
	var pic := await _show_closeup()
	await level.say_lines(LINES["sris"])
	var boom := AudioStreamPlayer.new()
	boom.stream = REVEAL
	boom.volume_db = -2.0
	add_child(boom)
	boom.play()
	await get_tree().create_timer(1.6).timeout
	pic.queue_free()   # hard cut back
	var fade := create_tween()
	fade.tween_property(whine, "volume_db", -60.0, 0.4)
	fade.tween_callback(whine.queue_free)
	await get_tree().create_timer(0.5).timeout
	san.face_towards(ben.position.x)
	jo.face_towards(ben.position.x)
	await level.say_lines(LINES["after"])
	_stop_puking(ben)
	ben.face_towards(san.position.x)
	await get_tree().create_timer(0.8).timeout
	await level.say_lines(LINES["ben_ok"])
	if boom.playing:
		await boom.finished
	_release(friends)


func _release(friends: Array) -> void:
	for m in [level.player] + friends:
		m.scripted = false
		m.sprite.speed_scale = 1.0
		m.sprite.play(&"idle")
	for f in friends:
		f.hold = false


func _member(id: String) -> PartyMember:
	if level.player.id == id:
		return level.player
	for f in level.followers:
		if f.id == id:
			return f
	return null


func _walk_to(m: PartyMember, x: float, speed_mul := 1.0) -> void:
	var d := absf(x - m.position.x)
	if d < 4.0:
		return
	m.face(1 if x > m.position.x else -1)
	m.sprite.play(&"walk")
	m.sprite.speed_scale = speed_mul
	var tw := create_tween()
	tw.tween_property(m, "position:x", x, d / (walk_speed * speed_mul))
	await tw.finished
	m.sprite.speed_scale = 1.0
	m.sprite.play(&"idle")


func _start_digging(ben: PartyMember) -> void:
	if ben.sprite.sprite_frames.has_animation(&"rifle"):
		ben.sprite.play(&"rifle")
	else:
		# stand-in: crouched, shuffling in place
		ben.sprite.play(&"crouch_walk")


func _stop_digging(ben: PartyMember) -> void:
	ben.sprite.stop()


func _start_puking(ben: PartyMember) -> void:
	var frames := ben.sprite.sprite_frames
	if frames.has_animation(&"puke"):
		# "puke_in": hand to mouth and the one real heave that leaves the puddle (the sound goes
		# with it, once); "puke" then loops dry heaves over the puddle.
		if frames.has_animation(&"puke_in"):
			ben.sprite.play(&"puke_in")
			var sfx := AudioStreamPlayer.new()
			sfx.stream = PUKE
			sfx.volume_db = -3.0
			add_child(sfx)
			get_tree().create_timer(PUKE_DELAY).timeout.connect(sfx.play)
			sfx.finished.connect(sfx.queue_free)
			await ben.sprite.animation_finished
		if _puking:
			ben.sprite.play(&"puke")
		return
	ben.sprite.play(&"crouch")
	_puke = CPUParticles2D.new()
	_puke.amount = 60
	_puke.lifetime = 0.7
	_puke.position = Vector2(-26.0, -PartyMember.screen_height(ben.id) * 0.45)
	_puke.direction = Vector2(-0.4, 1.0)
	_puke.spread = 14.0
	_puke.gravity = Vector2(0, 900)
	_puke.initial_velocity_min = 60.0
	_puke.initial_velocity_max = 120.0
	_puke.scale_amount_min = 3.0
	_puke.scale_amount_max = 5.0
	var g := Gradient.new()
	g.set_color(0, Color(0.72, 0.78, 0.25))
	g.set_color(1, Color(0.5, 0.55, 0.15, 0.0))
	_puke.color_ramp = g
	ben.add_child(_puke)
	_puke.emitting = true


func _stop_puking(ben: PartyMember) -> void:
	_puking = false
	if _puke:
		_puke.emitting = false
		get_tree().create_timer(1.0).timeout.connect(_puke.queue_free)
		_puke = null
	ben.sprite.play(&"idle")


## The close-up cuts in over everything and slowly pushes in. Returns its layer (free it to cut back).
func _show_closeup() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 8   # over the level and HUD, under the talk box
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var pic := TextureRect.new()
	pic.texture = CLOSEUP
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	var size := get_viewport().get_visible_rect().size
	pic.size = size
	pic.pivot_offset = size * Vector2(0.5, 0.45)
	layer.add_child(pic)
	add_child(layer)
	create_tween().tween_property(pic, "scale", Vector2(1.12, 1.12), 9.0)
	await get_tree().create_timer(0.8).timeout
	return layer
