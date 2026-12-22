extends Timer


func _on_buttons_thirdButton():
	start(1)


func _on_K_leaveTimer_timeout():
	stop()
