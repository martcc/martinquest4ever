extends Timer


func _on_K_enterTimer_timeout():
	start(1)

func _on_sodaTimer_timeout():
	stop()
