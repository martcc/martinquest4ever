extends AudioStreamPlayer



func _on_wantTimer_timeout():
	self.play()


func _on_want_finished():
	self.stop()
