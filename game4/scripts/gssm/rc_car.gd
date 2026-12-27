extends Node2D
## Kirtinator in RIDE MODE (Martin, 2026-12-26): on the map he's a little RC car that follows Joseph around,
## a short way behind him, wheels bouncing while he drives. level.gd makes one whenever Kirtinator is online
## (RPG.kirti_on()) and Joseph is in the party. Art: kirtinator_car.png (tools/build_kirtinator.py).

var level: Node
var spr: AnimatedSprite2D
## a little below the party's feet line, so he reads as in front of them (Martin)
const Y_OFF := 16.0
var gap := 70.0
var speed := 300.0
var _driving := false


func setup(lv: Node) -> void:
	level = lv
	spr = lv.make_actor("kirtinator")
	spr.position = Vector2.ZERO
	add_child(spr)
	spr.play(&"car")
	position.y = lv.GROUND_Y + Y_OFF


func _joseph() -> Node2D:
	for m: Node2D in [level.player] + Array(level.followers):
		if m != null and is_instance_valid(m) and String(m.get("id")) == "joseph":
			return m
	return null


func snap() -> void:
	var jo := _joseph()
	if jo != null:
		position.x = jo.position.x - float(jo.get("facing")) * gap
		spr.flip_h = int(jo.get("facing")) < 0


func _process(_delta: float) -> void:
	# drawn last in the party (in front of their legs) without leaving their layer: anyone added later
	# (a follower, a prop) would otherwise end up over him
	var p := get_parent()
	if p != null and get_index() != p.get_child_count() - 1:
		p.move_child.call_deferred(self, -1)


func _physics_process(delta: float) -> void:
	var jo := _joseph()
	if jo == null:
		visible = false
		return
	visible = jo.visible
	var facing := int(jo.get("facing"))
	var target := jo.position.x - facing * gap
	var diff := target - position.x
	if absf(diff) > 10.0:
		_driving = true
	elif absf(diff) < 2.0:
		_driving = false
	if _driving:
		var step := minf(absf(diff), speed * (1.8 if absf(diff) > 240.0 else 1.0) * delta)
		position.x += signf(diff) * step
		spr.flip_h = diff < 0.0
		spr.speed_scale = 1.6
	else:
		spr.flip_h = facing < 0
		spr.speed_scale = 0.5
