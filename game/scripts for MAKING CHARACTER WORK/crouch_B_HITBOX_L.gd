extends CollisionShape2D


func _on_crouch_B_mid_L_timeout():
	set_disabled(false)
	self.visible = true


func _on_crouch_B_end_L_timeout():
	set_disabled(true)
	self.visible = false
