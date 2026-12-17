extends Timer


func _on_Martin_dashTimer_timeout():
	start(4)


func _on_Martin_dashTimer_COOLDOWN_timeout():
	stop()
