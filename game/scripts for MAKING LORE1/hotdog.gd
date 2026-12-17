extends AudioStreamPlayer


func _on_hotdog_finished():
	self.stop()


func _on_hotdogTimer_timeout():
	self.play()
