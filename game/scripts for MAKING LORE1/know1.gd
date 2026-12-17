extends AudioStreamPlayer


func _on_know1Timer_timeout():
	self.play()


func _on_know1_finished():
	self.stop()
