extends Timer


func _on_u_B_HITBOX_AREA_L_start_framecounter():
	start(0.125)



func _on_u_B_framecounter_L_timeout():
	stop()
