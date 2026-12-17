extends Timer


func _on_u_B_end_mid_timeout():
	start(0.125)


func _on_u_B_end_timeout():
	stop()
