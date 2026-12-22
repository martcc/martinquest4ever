extends Timer


func _on_Martin_PLAYER_dashTimer():
	start(0.5)


func _on_Martin_dashTimer_timeout():
	stop()
