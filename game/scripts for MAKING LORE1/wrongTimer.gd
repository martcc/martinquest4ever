extends Timer


func _on_buttons_wrong():
	start(0.5)


func _on_wrongTimer_timeout():
	stop()
