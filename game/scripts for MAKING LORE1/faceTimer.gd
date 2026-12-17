extends Timer


func _on_want_finished():
	start(3)

func _on_faceTimer_timeout():
	stop()
