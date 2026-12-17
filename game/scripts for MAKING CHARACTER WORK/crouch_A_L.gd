extends Timer


func _on_Martin_PLAYER_animate_crouch_a_L():
	start(0.25)


func _on_crouch_A_L_timeout():
	stop()
