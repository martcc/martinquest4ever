extends AnimatedSprite


func _on_Jeep_Randomizer_Jeep_L():
	play("warning")


func _on_warning_L_timer_timeout():
	play("idle")
