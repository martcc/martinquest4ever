extends Timer


func _on_Ethan_BOSS_tornadoStart():
	start(1)


func _on_tornadoWarmup_timeout():
	stop()
