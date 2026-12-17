extends Timer


func _on_warning_L_timer_timeout():
	start(1.5)


func _on_runTimer_L_timeout():
	stop()
