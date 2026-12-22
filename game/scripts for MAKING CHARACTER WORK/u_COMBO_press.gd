extends Timer
signal canU
signal cantU


func _on_u_COMBO_start_button_timer():
	start(0.2)
	emit_signal("canU")


func _on_u_COMBO_press_timeout():
	stop()
	emit_signal("cantU")
