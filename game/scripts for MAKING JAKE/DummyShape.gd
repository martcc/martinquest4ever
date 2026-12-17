extends CollisionShape2D


func _on_Dummy_uponDEATH():
	set_disabled(true)
	self.visible = false
