extends Timer


func _on_Tornado_Randomizer_resetTornado():
	start(2)


func _on_tornadoCooldown_timeout():
	stop()
