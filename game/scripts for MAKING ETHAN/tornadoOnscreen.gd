extends Timer


func _on_tornadoCooldown_timeout():
	start(1)


func _on_tornadoOnscreen_timeout():
	stop()
