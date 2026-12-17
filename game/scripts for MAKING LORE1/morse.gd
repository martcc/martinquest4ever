extends AudioStreamPlayer


func _on_freedom_finished():
	self.play()


func _on_morse_finished():
	self.stop()


func _on_twitchTimer_timeout():
	self.stop()
