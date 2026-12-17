extends Timer


func _on_freedom_finished():
	start(4)


func _on_twitchTimer_timeout():
	stop()
