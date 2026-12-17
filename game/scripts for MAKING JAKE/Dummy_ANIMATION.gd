extends AnimatedSprite


func _on_Dummy_HITBOX_uSTUN():
	play("ultra_stun")


func _on_DUMMY_knockdown_time_timeout():
	play("idle")
