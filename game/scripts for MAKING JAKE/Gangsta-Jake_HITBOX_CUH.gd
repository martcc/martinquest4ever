extends CollisionPolygon2D


func _on_Cuh_Kick_Start_timeout():
	set_disabled(true)
	self.visible = false

func _on_Cuh_Kick_End_timeout():
	set_disabled(false)
	self.visible = true

func _on_Cuh_Kick_GangstaJake_timeout():
	set_disabled(true)
	self.visible = false
