extends Timer
signal u_a_stop

func _on_u_A_start_timeout():
	start(0.375)


func _on_u_A_end_timeout():
	stop()
	emit_signal("u_a_stop")
