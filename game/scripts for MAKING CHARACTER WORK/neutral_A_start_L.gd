extends Timer


func _on_Martin_PLAYER_animate_neutral_a_L():
	start(0.15)


func _on_neutral_A_start_L_timeout():
	stop()
