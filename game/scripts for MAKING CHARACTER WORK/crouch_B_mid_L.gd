extends Timer


func _on_crouch_B_start_L_timeout():
	start(0.2)


func _on_crouch_B_mid_L_timeout():
	stop()
