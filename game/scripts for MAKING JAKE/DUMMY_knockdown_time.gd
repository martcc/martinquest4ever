extends Timer


func _on_Dummy_HITBOX_uSTUN():
	start(1)

func _on_Dummy_HITBOX_uSTUN_L():
	start(1)


func _on_DUMMY_knockdown_time_timeout():
	stop()
