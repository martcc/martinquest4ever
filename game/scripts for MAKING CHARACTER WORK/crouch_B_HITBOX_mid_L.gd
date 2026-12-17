extends CollisionShape2D
signal mid_disabled_L


func _on_crouch_B_start_L_timeout():
	set_disabled(false)
	self.visible = true

func _on_crouch_B_mid_L_timeout():
	set_disabled(true)
	self.visible = false
	emit_signal("mid_disabled_L")
