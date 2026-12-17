extends AudioStreamPlayer


func _on_freedomTimer_timeout():
	self.play()


func _on_twitchTimer_timeout():
	self.stop()
