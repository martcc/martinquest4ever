extends Timer


func _on_crouch_A_start_L_timeout():
	start(0.15)


func _on_crouch_A_end_L_timeout():
	stop()
