extends KinematicBody2D

var motion = Vector2()

func _ready():
	motion.x = 100
	motion.y = 100

func _process(delta):
	move_and_slide(motion)
