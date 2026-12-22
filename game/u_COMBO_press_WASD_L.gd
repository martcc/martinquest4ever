extends Timer
signal canU_L
signal cantU_L


func _on_u_COMBO_WASD_L_start_button_timer():
	start(0.2)
	emit_signal("canU_L")


func _on_u_COMBO_press_WASD_L_timeout():
	stop()
	emit_signal("cantU_L")
