extends AnimatedSprite


func _on_Martin_dashTimer_timeout():
	play("stam_fill")

func _on_Martin_PLAYER_dashTimer():
	play("stam_depleat")

func _on_Martin_dashTimer_COOLDOWN_timeout():
	play("stam_full")
