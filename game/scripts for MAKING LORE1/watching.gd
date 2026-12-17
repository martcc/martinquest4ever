extends AudioStreamPlayer


func _on_watchingTimer_timeout():
	self.play()


func _on_watching_finished():
	self.stop()
