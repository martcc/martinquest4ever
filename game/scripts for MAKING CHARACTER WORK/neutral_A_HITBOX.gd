extends CollisionShape2D


func _on_neutral_A_start_neutral_a_start():
	set_disabled(false)
	self.visible = true


func _on_neutral_A_end_neutral_a_stop():
	set_disabled(true)
	self.visible = false
