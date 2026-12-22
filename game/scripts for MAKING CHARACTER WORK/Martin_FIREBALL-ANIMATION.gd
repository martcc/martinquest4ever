extends AnimatedSprite


func _on_neutral_B_timeout():
	play("fireball")
	self.position.x = 49

func _on_Fireball_FlyTime_timeout():
	play("idle")


func _on_neutral_B_HITBOX_AREA_HIT_FIREBALL():
	play("break")

func _on_Break_Time_timeout():
	play("idle")


func _on_neutral_B_L_timeout():
	play("fireball")
	self.position.x = -103

