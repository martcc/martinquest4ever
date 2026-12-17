extends Timer


func _on_Martin_PLAYER_animate_neutral_a():
	start(0.5)


func _on_neutral_A_timeout():
	stop()
