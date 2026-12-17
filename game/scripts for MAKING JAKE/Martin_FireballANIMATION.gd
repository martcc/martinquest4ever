extends AnimatedSprite

signal startCastingTimer


func _on_Fireball_FlyTime_timeout():
	play("fireball")


func _on_Break_Time_timeout():
	play("fireball")


func _on_Martin_Cast_Fireball_CAST_FIREBALL():
	emit_signal("startCastingTimer")


func _on_Martin_Cast_Fireball_CAST_FIREBALL_L():
	emit_signal("startCastingTimer")


func _on_Martin_Fireball_Timer_timeout():
	play("idle")
