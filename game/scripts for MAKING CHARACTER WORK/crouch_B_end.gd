extends Timer


func _on_brouch_B_mid_timeout():
	start(0.4)


func _on_crouch_B_end_timeout():
	stop()
