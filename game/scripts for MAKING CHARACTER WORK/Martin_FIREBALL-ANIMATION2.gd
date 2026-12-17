extends AnimatedSprite


func _on_neutral_B2_timeout():
	play("fireball")
	self.position.x = 49

func _on_Fireball_FlyTime2_timeout():
	play("idle")


func _on_neutral_B_HITBOX_AREA2_HIT_FIREBALL():
	play("break")

func _on_Break_Time2_timeout():
	play("idle")


func _on_neutral_B2_L_timeout():
	play("fireball")
	self.position.x = -103
