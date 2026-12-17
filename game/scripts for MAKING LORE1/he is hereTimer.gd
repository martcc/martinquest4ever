extends Timer


func _on_watching_finished():
	start(2)


func _on_he_is_hereTimer_timeout():
	stop()
