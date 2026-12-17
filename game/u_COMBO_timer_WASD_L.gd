extends Timer


func _on_u_COMBO_WASD_L_start_timer():
	start(0.2)


func _on_u_COMBO_WASD_L_stop_timer():
	stop()


func _on_u_COMBO_timer_WASD_L_timeout():
	stop()
