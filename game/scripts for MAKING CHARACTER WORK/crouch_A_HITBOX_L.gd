extends CollisionShape2D


func _on_crouch_A_start_L_timeout():
	set_disabled(false)
	self.visible = true


func _on_crouch_A_end_L_timeout():
	set_disabled(true)
	self.visible = false
