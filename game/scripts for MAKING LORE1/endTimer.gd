extends Timer


func _on_face_finished():
	start(0.05)


func _on_endTimer_timeout():
	stop()
