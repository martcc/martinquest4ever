extends AnimatedSprite


func _on_jumpscare_timeout():
	self.visible = true


func _on_leaveTimer_timeout():
	self.visible = false
