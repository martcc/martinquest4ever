extends AnimatedSprite



func _on_Martin_PLAYER_animate_crouch_b():
	play("crouch_b_power")

func _on_crouch_B_timeout():
	play("idle")




func _on_Martin_Cast_Fireball_CAST_FIREBALL():
	play("neutral_b_power")

func _on_neutral_B_timeout():
	play("idle")

func _on_Martin_Cast_Fireball_CAST_FIREBALL2():
	play("neutral_b_power")

func _on_neutral_B2_timeout():
	play("idle")



func _on_Martin_PLAYER_animate_u_b():
	play("u_b_power")

func _on_u_B_timeout():
	play("idle")

