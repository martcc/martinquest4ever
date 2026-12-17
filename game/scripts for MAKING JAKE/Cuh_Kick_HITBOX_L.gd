extends CollisionShape2D


func _on_Cuh_Kick_Start_L_timeout():
	set_disabled(false)
	self.visible = true


func _on_Cuh_Kick_End_L_timeout():
	set_disabled(true)
	self.visible = false
