extends Timer


func _on_GangstaJake_HITBOX_damageTimer():
	start(0.125)


func _on_Damage_Flash_GangstaJake_timeout():
	stop()
