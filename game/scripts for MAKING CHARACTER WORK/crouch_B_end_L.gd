extends Timer


func _on_crouch_B_mid_L_timeout():
	start(0.4)


func _on_crouch_B_end_L_timeout():
	stop()
