extends Timer


func _on_neutral_B_HITBOX_AREA_HIT_FIREBALL():
	start(0.25)


func _on_Break_Time_timeout():
	stop()
