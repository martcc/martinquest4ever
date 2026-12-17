extends AnimatedSprite

signal startCastingTimer


func _on_Break_Time2_timeout():
	play("fireball2")


func _on_Fireball_FlyTime2_timeout():
	play("fireball2")


func _on_Martin_Cast_Fireball_CAST_FIREBALL2():
	emit_signal("startCastingTimer")


func _on_Martin_Cast_Fireball_CAST_FIREBALL2_L():
	emit_signal("startCastingTimer")


func _on_Martin_Fireball_Timer2_timeout():
	play("idle")
