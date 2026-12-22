extends AudioStreamPlayer


func _on_know2Timer_timeout():
	self.play()


func _on_know2_finished():
	self.stop()
