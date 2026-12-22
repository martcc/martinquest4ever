extends Timer


func _on_Dummy_HITBOX_startSTUN(time):
	start(time)


func _on_stun_time_timeout():
	stop()
