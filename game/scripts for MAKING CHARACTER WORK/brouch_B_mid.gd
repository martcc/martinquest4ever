extends Timer


func _on_crouch_B_start_timeout():
	start(0.2)


func _on_brouch_B_mid_timeout():
	stop()
