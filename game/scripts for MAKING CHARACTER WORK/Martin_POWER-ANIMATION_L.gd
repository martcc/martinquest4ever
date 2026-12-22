extends AnimatedSprite



func _on_Martin_PLAYER_animate_crouch_b_L():
	play("crouch_b_power")

func _on_crouch_B_L_timeout():
	play("idle")



func _on_Martin_Cast_Fireball_CAST_FIREBALL_L():
	play("neutral_b_power")

func _on_neutral_B_L_timeout():
	play("idle")

func _on_Martin_Cast_Fireball_CAST_FIREBALL2_L():
	play("neutral_b_power")

func _on_neutral_B2_L_timeout():
	play("idle")



func _on_Martin_PLAYER_animate_u_b_L():
	play("u_b_power")

func _on_u_B_L_timeout():
	play("idle")

