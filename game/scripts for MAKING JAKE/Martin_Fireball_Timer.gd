extends Timer



func _on_Martin_Fireball_startCastingTimer():
	start(1)


func _on_Martin_Fireball_Timer_timeout():
	stop()
