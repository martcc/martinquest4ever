extends CollisionPolygon2D


func _on_Martin_PLAYER_stop_animate_crouching_L():
	set_disabled(false)
	self.visible = true


func _on_Martin_PLAYER_animate_crouching_L():
	set_disabled(true)
	self.visible = false


func _on_Martin_PLAYER_animate_MOTION(motion):
	set_disabled(true)
	self.visible = false


func _on_Martin_PLAYER_animate_MOTION_L(motion):
	set_disabled(false)
	self.visible = true


func _on_u_A_start_timeout():
	set_disabled(true)
	self.visible = false


func _on_Martin_Invincible_u_a_L_timeout():
	set_disabled(false)
	self.visible = true



func _on_u_A_start_L_timeout():
	set_disabled(true)
	self.visible = false
