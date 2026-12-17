extends Timer


func _on_Ethan_BOSS_HITBOX_AREA_damageTimer():
	start(0.125)


func _on_damageTimer_timeout():
	stop()
