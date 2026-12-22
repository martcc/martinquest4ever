extends KinematicBody2D


var motion = Vector2()


func _ready():
	motion.y = -100


func _process(delta):
	move_and_slide(motion)
	if self.position.y <= -2663:
		get_tree().change_scene("res://Intro.tscn")
