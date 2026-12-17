extends Timer


func _on_neutral_B_timeout():
	start(3)


func _on_Fireball_FlyTime_timeout():
	stop()


func _on_neutral_B_HITBOX_AREA_HIT_FIREBALL():
	stop()


func _on_neutral_B_L_timeout():
	start(3)
