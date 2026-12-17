extends CollisionShape2D
signal mid_disabled


func _on_crouch_B_start_timeout():
	set_disabled(false)
	self.visible = true


func _on_brouch_B_mid_timeout():
	set_disabled(true)
	self.visible = false
	emit_signal("mid_disabled")
