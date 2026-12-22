extends Timer


func _on_neutral_B2_timeout():
	start(3)


func _on_Fireball_FlyTime2_timeout():
	stop()


func _on_neutral_B_HITBOX_AREA2_HIT_FIREBALL():
	stop()


func _on_neutral_B2_L_timeout():
	start(3)
