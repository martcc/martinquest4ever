extends AnimatedSprite


func _on_Jeep_Randomizer_Jeep():
	play("warning")


func _on_warning_timer_timeout():
	play("idle")
