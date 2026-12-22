extends CollisionPolygon2D


func _on_u_A_start_timeout():
	set_disabled(false)
	self.visible = true


func _on_u_A_end_u_a_stop():
	set_disabled(true)
	self.visible = false
