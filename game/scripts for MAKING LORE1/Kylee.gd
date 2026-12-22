extends AnimatedSprite


func _on_K_enterTimer_timeout():
	self.visible = true


func _on_K_leaveTimer_timeout():
	self.visible = false
