extends Timer


func _on_warning_timer_timeout():
	start(1.5)


func _on_runTimer_timeout():
	stop()
