extends Timer
signal crouch_a_start

func _on_Martin_PLAYER_animate_crouch_a():
	start(0.05)


func _on_crouch_A_start_timeout():
	stop()
	emit_signal("crouch_a_start")
