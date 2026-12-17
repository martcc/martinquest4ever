extends KinematicBody2D


var motion = Vector2()
var canMove = false

signal comeInT


func _process(delta):
	if canMove == true:
		if self.position.x >= 0:
			self.position.x = 0
			canMove = false
			motion.x = 0
			emit_signal("comeInT")
		else:
			move_and_slide(motion)


func _on_checkScreen_startIntro():
	motion.x = 200
	canMove = true
