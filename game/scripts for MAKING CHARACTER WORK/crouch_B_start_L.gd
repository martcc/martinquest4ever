extends Timer


func _on_Martin_PLAYER_animate_crouch_b_L():
	start(0.2)



func _on_crouch_B_start_L_timeout():
	stop()
