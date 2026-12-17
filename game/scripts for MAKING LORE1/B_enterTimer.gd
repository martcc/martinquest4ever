extends Timer


func _on_K_leaveTimer_timeout():
	start(3)


func _on_B_enterTimer_timeout():
	stop()
