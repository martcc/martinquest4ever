extends KinematicBody2D


var canMove = false
var motion = Vector2()

signal resetJeep

func _physics_process(_delta):
	if canMove == true:
		if self.position.x <= 2380 and towardsSign == true:
			canMove = false
			motion.x = 0
			towardsSign = false
		elif self.position.x >= 3096 and towardsSign == false:
			canMove = false
			motion.x = 0
			towardsSign = true
			self.get_node("Jeep_ANIMATION").visible = false
			print("PART1")
			self.get_node("FOUR_WHEEL_DRIVE_HITBOX_AREA/FOUR_WHEEL_HITBOX").disabled = true
			print("SIGNAL")
			emit_signal("resetJeep")
		else:
			move_and_slide(motion)


var towardsSign = true
var motionMultiplier = 1

func _on_warning_timer_timeout():
	motion.x = -800 * motionMultiplier
	canMove = true

func _on_runTimer_timeout():
	motion.x = 800 * motionMultiplier
	canMove = true
