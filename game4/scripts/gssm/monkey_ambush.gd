extends Node
## Dr. Monkey's ambush in the jungle (the "bananas" thing, "scene": "monkey_bananas"). She hides in the
## banana pile. Taking a banana makes the pile rumble, a second makes it rumble harder, and on the third
## she jumps out of the pile, bangs her chest and rushes the party: her fight starts.
## The thing's "take_lines" are said after each banana (one list per banana, Martin's text).

const RUMBLE := preload("res://assets/sfx/rumble.wav")
const AREA := "monkey_jungle"
## Where she bursts out of the pile and lands (level px), the pile's top.
const PILE_TOP := Vector2(1784.0, 450.0)
const LAND_X := 1990.0

var level: Node
var thing: Dictionary


func play() -> void:
	var taken := 0
	for k in 3:
		if RPG.has_flag("%s/banana_%d" % [AREA, k + 1]):
			taken = k + 1
	taken += 1
	RPG.set_flag("%s/banana_%d" % [AREA, taken])
	RPG.add_item("Banana", 1)
	level.toast("+ BANANA")
	level._refresh_bag()
	var lines: Array = thing.get("take_lines", [])
	match taken:
		1:
			await _rumble(0.9, 3.0, -10.0)
		2:
			await _rumble(1.8, 8.0, -3.0)
		_:
			await _rumble(1.2, 14.0, 0.0)
	if lines.size() >= taken:
		await level.say_lines(lines[taken - 1])
	if taken >= 3:
		await _burst_out()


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


## She leaps out of the pile, lands, bangs her chest and rushes in: the fight.
func _burst_out() -> void:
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
	spr.play(&"chest_bang")
	await spr.animation_finished
	await get_tree().create_timer(0.3).timeout
	# the rush
	spr.play(&"walk")
	spr.speed_scale = 2.5
	var rush := create_tween()
	rush.tween_property(spr, "position:x", p.position.x + 170.0, 0.55).set_ease(Tween.EASE_IN)
	await rush.finished
	spr.queue_free()
	await level.start_battle_spec({"id": "dr_monkey", "battle": "dr_monkey"})
