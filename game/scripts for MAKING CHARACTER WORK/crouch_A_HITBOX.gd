extends CollisionShape2D


func _on_crouch_A_start_timeout():
	set_disabled(false)
	self.visible = true


func _on_crouch_A_end_crouch_a_stop():
	set_disabled(true)
	self.visible = false
