extends Timer


func _on_jumpscare_timeout():
	start(1)


func _on_hotdogTimer_timeout():
	stop()
