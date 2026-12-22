extends Timer
signal neutral_a_stop


func _on_neutral_A_start_neutral_a_start():
	start(0.25)


func _on_neutral_A_end_timeout():
	stop()
	emit_signal("neutral_a_stop")
