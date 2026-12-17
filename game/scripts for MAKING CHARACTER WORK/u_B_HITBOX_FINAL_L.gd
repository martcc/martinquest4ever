extends CollisionShape2D


func _on_u_B_HITBOX_L_finalON():
	set_disabled(false)
	self.visible = true


func _on_u_B_end_L_timeout():
	set_disabled(true)
	self.visible = false
