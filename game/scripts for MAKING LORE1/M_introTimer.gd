extends Timer


func _on_twitchTimer_timeout():
	start(3)


func _on_M_introTimer_timeout():
	stop()
