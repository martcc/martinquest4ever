extends Timer


func _on_Dummy_startTIMER():
	start(0.1)


func _on_HIT_TIME_timeout():
	stop()
