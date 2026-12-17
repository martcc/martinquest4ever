extends Timer


func _on_u_B_mid_L_timeout():
	start(0.125)


func _on_u_B_end_L_timeout():
	stop()
