extends KinematicBody2D


var motion = Vector2()
var canMove = false
var goingUp = false


var Jake1 = false
var Jake2 = false
var returnFired = false
signal returnBOSS

func _physics_process(_delta):
	if Jake1 == true and Jake2 == true and returnFired == false:
		canMove = true
		returnFired = false
		Jake1 = false
		Jake2 = false
	if canMove == true:
		if goingUp == false:
			move_and_slide(motion)
			if self.position.y >= 225:
				canMove = false
				goingUp = true
				self.get_parent().get_node("Gangsta-Jake_ENEMY/Gangsta-Jake_HITBOX").Resurect()
				self.get_parent().get_node("Gangsta-Jake_ENEMY2/Gangsta-Jake_HITBOX").Resurect()
		if goingUp == true:
			move_and_slide(-motion)
			if self.position.y <= -320:
				emit_signal("returnBOSS")
				canMove = false
				goingUp = false


func _on_Ethan_BOSS_startJake():
	canMove = true
	motion.y = 500


func _on_GangstaJake_HITBOX_peaceIn(number):
	if number == 1:
		Jake1 = true
	if number == 2:
		Jake2 = true
