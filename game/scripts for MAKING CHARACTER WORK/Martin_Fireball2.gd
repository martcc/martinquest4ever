extends KinematicBody2D

var motion = Vector2()


func _physics_process(_delta):
	move_and_slide(motion)

func _on_neutral_B2_timeout():
	self.visible = true
	self.position.x = get_node("../Martin_PLAYER").position.x
	motion.x = 200


func _on_Fireball_FlyTime2_timeout():
	self.visible = false
	motion.x = 0


func _on_Break_Time2_timeout():
	self.visible = false
	motion.x = 0


func _on_neutral_B2_L_timeout():
	self.visible = true
	self.position.x = get_node("../Martin_PLAYER").position.x
	motion.x = -200
