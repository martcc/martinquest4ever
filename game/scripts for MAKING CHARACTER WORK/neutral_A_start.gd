extends Timer
signal neutral_a_start


func _on_Martin_PLAYER_animate_neutral_a():
	start(0.15)


func _on_neutral_A_start_timeout():
	stop()
	emit_signal("neutral_a_start")
