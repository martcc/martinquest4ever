extends AudioStreamPlayer


func _on_he_is_hereTimer_timeout():
	self.play()


func _on_he_is_here_finished():
	self.stop()
