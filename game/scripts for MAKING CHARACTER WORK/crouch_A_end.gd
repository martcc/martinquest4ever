extends Timer
signal crouch_a_stop


func _on_crouch_A_start_crouch_a_start():
	start(0.15)

func _on_crouch_A_end_timeout():
	stop()
	emit_signal("crouch_a_stop")
