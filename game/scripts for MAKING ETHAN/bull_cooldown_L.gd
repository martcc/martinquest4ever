extends Timer


func _on_bull_HIT_L_timeout():
	self.get_parent().get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_BULL_L").activate()
	start(1.5)


func _on_bull_cooldown_L_timeout():
	stop()
