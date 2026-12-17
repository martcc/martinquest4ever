extends Timer


func _on_leaveTimer_timeout():
	stop()


func _on_buttons_secondButton():
	start(1)
