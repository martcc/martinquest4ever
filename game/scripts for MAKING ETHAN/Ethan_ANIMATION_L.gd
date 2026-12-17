extends AnimatedSprite


func _on_Ethan_BOSS_startBull_L():
	self.visible = true
	self.get_parent().get_node("Ethan_ANIMATION").visible = false
	play("bull_start")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_NEUTRAL_L").activate()


func _on_bull_startTimer_L_timeout():
	play("walk")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_WALK_SHARE").activate()


func _on_Ethan_BOSS_attackBull_L():
	play("bull_attack")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").deactivateAll()


func _on_bull_cooldown_L_timeout():
	play("idle")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_NEUTRAL_L").activate()


func _on_Ethan_BOSS_bullREVISION_L():
	self.visible = true
	self.get_parent().get_node("Ethan_ANIMATION").visible = false
	play("walk")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_WALK_SHARE").activate()
