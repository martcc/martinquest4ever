extends Timer


func _on_introTimer_timeout():
	start(0.2)

func _on_jumpscare_timeout():
	stop()
