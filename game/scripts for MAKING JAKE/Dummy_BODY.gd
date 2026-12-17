extends KinematicBody2D

var motion = Vector2()
var knockbackMotion = Vector2()

var canMove = true
var COMPLETE_LOCKOUT = false

signal stunTimer

func _physics_process(_delta):
	if COMPLETE_LOCKOUT == false:
		if canMove == true:
			move_and_slide(motion)
		elif canMove == false:
			move_and_slide(knockbackMotion)


func _on_Dummy_startKNOCKBACK(facingLeft, knockbackDistance):
	canMove = false
	if facingLeft == true:
		knockbackMotion.x =(-100) * knockbackDistance
	if facingLeft == false:
		knockbackMotion.x =(100) * knockbackDistance


func _on_knockbackTIMER_timeout():
	knockbackMotion.x = 0
	canMove = true


func _on_Dummy_AI_APPROACH(facingLeft):
	if facingLeft == true:
		motion.x = -75
	elif facingLeft == false:
		motion.x = 75


func _on_Dummy_AI_DISENGAGE(facingLeft):
	if facingLeft == true:
		motion.x = 75
	elif facingLeft == false:
		motion.x = -75

func _on_Dummy_AI_STILL(facingLeft):
	if facingLeft == true:
		motion.x = 0
	elif facingLeft == false:
		motion.x = 0


func _on_Dummy_HITBOX_startSTUN(time):
	canMove = false

func _on_stun_time_timeout():
	canMove = true
	self.modulate = Color(1, 1, 1)


func _on_Dummy_HITBOX_uSTUN():
	COMPLETE_LOCKOUT = true

func _on_DUMMY_knockdown_time_timeout():
	COMPLETE_LOCKOUT = false
	self.modulate = Color(1, 1, 1)
