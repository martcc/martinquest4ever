extends AnimatedSprite


func _on_B_enterTimer_timeout():
	self.visible = true


func _on_freedom_finished():
	self.play("breanne_twitch")


func _on_twitchTimer_timeout():
	self.visible = false
