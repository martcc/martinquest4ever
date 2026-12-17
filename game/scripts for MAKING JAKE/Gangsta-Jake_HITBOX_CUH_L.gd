extends CollisionPolygon2D


func _on_Cuh_Kick_GangstaJake_L_timeout():
	set_disabled(true)
	self.visible = false


func _on_Cuh_Kick_End_L_timeout():
	set_disabled(false)
	self.visible = true
