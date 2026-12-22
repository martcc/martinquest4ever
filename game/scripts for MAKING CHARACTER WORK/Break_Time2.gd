extends Timer


func _on_neutral_B_HITBOX_AREA2_HIT_FIREBALL():
	start(0.25)


func _on_Break_Time2_timeout():
	stop()
