extends AudioStreamPlayer


func _on_sodaTimer_timeout():
	self.play()


func _on_soda_SOUND_finished():
	self.stop()
