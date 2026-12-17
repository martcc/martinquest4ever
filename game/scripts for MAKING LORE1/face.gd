extends AudioStreamPlayer


func _on_faceTimer_timeout():
	self.play()


func _on_face_finished():
	self.stop()
