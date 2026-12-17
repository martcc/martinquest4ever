extends AnimatedSprite


func _on_introTimer_timeout():
	self.visible = false


func _on_jumpscare_timeout():
	self.visible = false
