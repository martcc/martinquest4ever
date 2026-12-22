extends Timer


func _on_B_enterTimer_timeout():
	start(4)


func _on_watchingTimer_timeout():
	stop()
