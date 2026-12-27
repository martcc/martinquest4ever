extends Node
## Dr. Monkey's ambush in the jungle (things with "scene": "monkey_bananas"). She hides in the banana
## pile. Anything taken up here (a Hennessy from the crate, Fried Chicken from the KFC bush, a Banana off
## the pile: the thing's "take" item, 3 of each) wakes her a little more: the pile rumbles, the camera
## goes over to it, lingers, and comes back. The first time you take each kind, the leader says what it
## does ("take_says"); then Sanjeev notices the rumbling. The third take of all, she bursts out of the
## pile and screams, Sanjeev begs them to put it back, and she charges: her fight.
## Flags: monkey_jungle/<key>_<n> (each one taken, its picture gone), <key>_out (none left),
## take_<n> (takes of any kind).

const RUMBLE := preload("res://assets/sfx/rumble.wav")
const ROAR := preload("res://assets/sfx/roar.wav")
const AREA := "monkey_jungle"
## Where she bursts out of the pile and lands (level px), the pile's top.
const PILE_TOP := Vector2(1784.0, 450.0)
const LAND_X := 1990.0
## What Sanjeev says after the 1st and 2nd rumble (Martin's lines).
const RUMBLE_LINES := [
	[["sanjeev", "What was that rumbling?"]],
	[["sanjeev", "Ok that one was way louder. What’s going on..."]],
]

var level: Node
var thing: Dictionary


func _count(prefix: String) -> int:
	var n := 0
	while RPG.has_flag("%s/%s_%d" % [AREA, prefix, n + 1]):
		n += 1
	return n


func play() -> void:
	var item := String(thing.get("take", "Banana"))
	var key := String(thing.get("take_key", "banana"))
	var mine := _count(key) + 1
	RPG.set_flag("%s/%s_%d" % [AREA, key, mine])
	if mine >= int(thing.get("take_max", 3)):
		RPG.set_flag("%s/%s_out" % [AREA, key])
	var first_of_kind := mine == 1
	var total := _count("take") + 1
	RPG.set_flag("%s/take_%d" % [AREA, total])
	RPG.add_item(item, 1)
	level.toast("+ " + item.to_upper())
	level._refresh_bag()
	level.refresh_decals()
	level._build_marks()
	# what's said as it's picked up (the bananas: Sanjeev, one line a banana)
	var lines: Array = thing.get("take_lines", [])
	if lines.size() >= mine:
		await level.say_lines(lines[mine - 1])
	await get_tree().create_timer(0.5).timeout
	# the rumble, a beat, then the camera goes to the pile
	match total:
		1:
			await _rumble(0.9, 3.0, -10.0)
		2:
			await _rumble(1.8, 8.0, -3.0)
		_:
			await _rumble(1.4, 14.0, 0.0)
	await get_tree().create_timer(0.6).timeout
	var focus := Node2D.new()
	focus.position.x = level._camera.position.x
	level.add_child(focus)
	level.cam_focus = focus
	var pan := create_tween()
	pan.tween_property(focus, "position:x", PILE_TOP.x, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await pan.finished
	if total >= 3:
		await _burst_out(focus)
		return
	await get_tree().create_timer(1.6).timeout
	var back := create_tween()
	back.tween_property(focus, "position:x", level.player.position.x, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await back.finished
	level.cam_focus = null
	focus.queue_free()
	if first_of_kind and thing.has("take_says"):
		await level.say_lines([["player", String(thing["take_says"])]])
	await level.say_lines(RUMBLE_LINES[total - 1])


func _rumble(time: float, amp: float, db: float) -> void:
	var sfx := AudioStreamPlayer.new()
	sfx.stream = RUMBLE
	sfx.volume_db = db
	add_child(sfx)
	sfx.play()
	sfx.finished.connect(sfx.queue_free)
	_bananas(int(amp), PILE_TOP + Vector2(0, -60))
	await level.shake(time, amp)


## A burst of bananas flying off the pile.
func _bananas(n: int, at: Vector2) -> void:
	for i in n:
		var b := ColorRect.new()
		b.color = Color(0.98, 0.84, 0.2) if i % 3 else Color(0.85, 0.66, 0.12)
		b.size = Vector2(12, 5)
		b.pivot_offset = b.size / 2.0
		b.position = at + Vector2(randf_range(-60, 60), randf_range(-20, 20))
		b.rotation = randf() * TAU
		b.z_index = 50
		level._party.add_child(b)
		var tw := b.create_tween().set_parallel()
		var dx := randf_range(-220, 220)
		tw.tween_property(b, "position:x", b.position.x + dx, 0.7)
		tw.tween_property(b, "rotation", b.rotation + randf_range(-8, 8), 0.7)
		var up := b.create_tween()
		up.tween_property(b, "position:y", b.position.y - randf_range(60, 160), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		up.tween_property(b, "position:y", level.GROUND_Y - 4.0, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		up.tween_interval(1.2)
		up.tween_property(b, "modulate:a", 0.0, 0.4)
		up.tween_callback(b.queue_free)


## She leaps out of the pile, lands, bangs her chest and screams; Sanjeev begs them to put it back;
## she charges at the party (the camera running with her): the fight.
func _burst_out(focus: Node2D) -> void:
	var p: Node2D = level.player
	var spr: AnimatedSprite2D = level.make_actor("dr_monkey")
	spr.flip_h = true   # faces the party (the art faces right)
	spr.position = PILE_TOP
	spr.play(&"pound")
	spr.pause()
	spr.frame = 3   # the leap, arms up (the "pound" frames go crouch, crouch, jump, peak, slam)
	level._party.add_child(spr)
	_rumble(0.8, 16.0, 0.0)
	_bananas(26, PILE_TOP + Vector2(0, -80))
	var arc := create_tween().set_parallel()
	arc.tween_property(spr, "position:x", LAND_X, 0.75)
	var hop := create_tween()
	hop.tween_property(spr, "position:y", PILE_TOP.y - 120.0, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop.tween_property(spr, "position:y", level.GROUND_Y, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await hop.finished
	spr.frame = 4   # the slam
	level.shake(0.5, 10.0)
	await get_tree().create_timer(0.35).timeout
	# the scream
	var roar := AudioStreamPlayer.new()
	roar.stream = ROAR
	add_child(roar)
	roar.play()
	spr.play(&"chest_bang")
	level.shake(1.2, 12.0)
	await spr.animation_finished
	await get_tree().create_timer(0.3).timeout
	await level.say_lines([["sanjeev", "PUT IT BACK PUT IT BACK PUT IT BACK"]])
	# the charge, the camera with her
	level.cam_focus = spr
	focus.queue_free()
	spr.play(&"walk")
	spr.speed_scale = 2.5
	var to := p.position.x + (170.0 if p.position.x < LAND_X else -170.0)
	spr.flip_h = to < spr.position.x
	var rush := create_tween()
	rush.tween_property(spr, "position:x", to, clampf(absf(to - spr.position.x) / 1100.0, 0.5, 1.4)).set_ease(Tween.EASE_IN)
	await rush.finished
	level.cam_focus = null
	spr.queue_free()
	await level.start_battle_spec({"id": "dr_monkey", "battle": "dr_monkey"})
