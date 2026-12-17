extends Timer


func _on_Martin_PLAYER_animate_u_a():
	start(0.5)


func _on_u_A_start_timeout():
	stop()
