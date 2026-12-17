extends AudioStreamPlayer


func _on_buttons_wrong():
	self.play()


func _on_wrong_finished():
	self.stop()


func _on_wrongTimer_timeout():
	self.stop()
