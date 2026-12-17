extends Timer


func _on_neutral_A_start_L_timeout():
	start(0.25)


func _on_neutral_A_end_L_timeout():
	stop()
