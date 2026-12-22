extends Timer


func _on_Jeep_Randomizer_resetJeep():
	start(3)


func _on_Jeep_outro_timeout():
	stop()
