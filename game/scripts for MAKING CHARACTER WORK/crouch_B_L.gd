extends Timer


func _on_Martin_PLAYER_animate_crouch_b_L():
	start(1)


func _on_crouch_B_L_timeout():
	stop()
