extends Timer


func _on_tornadoWarmup_timeout():
	start(2)


func _on_tornadoOffscreen_timeout():
	stop()
