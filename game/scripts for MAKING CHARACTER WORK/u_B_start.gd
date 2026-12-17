extends Timer


func _on_Martin_PLAYER_animate_u_b():
	start(0.75)


func _on_u_B_start_timeout():
	stop()
