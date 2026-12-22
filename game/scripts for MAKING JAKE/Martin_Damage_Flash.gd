extends Timer


func _on_Martin_HITBOX_damageTimer():
	start(0.125)


func _on_Martin_Damage_Flash_timeout():
	stop()
