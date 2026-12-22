class_name BloodPool
extends Node2D
## A pool of blood that slowly spreads under a body, plus a splatter burst on impact.

@export var final_radius := 70.0
@export var spread_time := 5.0

var radius := 3.0
var _blobs: Array[Vector3] = []  # x offset, y offset, size factor


func _ready() -> void:
	for i in 6:
		_blobs.append(Vector3(randf_range(-0.9, 0.9), randf_range(-0.12, 0.12), randf_range(0.35, 0.7)))
	var tw := create_tween()
	tw.tween_property(self, "radius", final_radius, spread_time).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_burst()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var dark := Color(0.28, 0.0, 0.02, 0.95)
	var wet := Color(0.45, 0.02, 0.05, 0.9)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, radius, dark)
	for b in _blobs:
		draw_circle(Vector2(b.x * radius, b.y * radius * 4.0), radius * b.z, dark)
	draw_circle(Vector2(-radius * 0.15, -radius * 0.1), radius * 0.45, wet)


func _burst() -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 48
	p.lifetime = 0.9
	p.explosiveness = 0.95
	p.direction = Vector2(0, -1)
	p.spread = 75.0
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 300.0
	p.gravity = Vector2(0, 900)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color = Color(0.5, 0.0, 0.03)
	p.position = Vector2(0, -8)
	add_child(p)
	p.emitting = true
