extends Timer


func _on_leaveTimer_timeout():
	start(3)


func _on_K_enterTimer_timeout():
	stop()
