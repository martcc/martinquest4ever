extends AnimatedSprite


func _on_Ethan_BOSS_startBull():
	self.visible = true
	self.get_parent().get_node("Ethan_ANIMATION_L").visible = false
	play("bull_start")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_NEUTRAL").activate()


func _on_bull_startTimer_timeout():
	play("walk")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_WALK_SHARE").activate()


func _on_Ethan_BOSS_attackBull():
	play("bull_attack")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").deactivateAll()


func _on_bull_cooldown_timeout():
	play("idle")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_NEUTRAL").activate()


func _on_Ethan_BOSS_bullREVISION():
	self.visible = true
	self.get_parent().get_node("Ethan_ANIMATION_L").visible = false
	play("walk")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_WALK_SHARE").activate()


func _on_Ethan_BOSS_peaceOut_Jake():
	self.visible = true
	self.get_parent().get_node("Ethan_ANIMATION_L").visible = false
	play("peace_out")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").deactivateAll()


func _on_Ethan_BOSS_HANG_returnBOSS():
	play("falling")

func _on_JUMP_open_timeout():
	play("idle")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_NEUTRAL").activate()
	


func _on_Ethan_BOSS_stage2animation():
	self.visible = true
	self.get_parent().get_node("Ethan_ANIMATION_L").visible = false
	play("pop_soda")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").deactivateAll()

func _on_stage2_timeout():
	play("idle")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_NEUTRAL").activate()
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").canDamage = true


func _on_Ethan_BOSS_jeepStart():
	self.visible = true
	self.get_parent().get_node("Ethan_ANIMATION_L").visible = false
	play("intro")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").deactivateAll()

func _on_Jeep_intro_timeout():
	play("walk")


func _on_Ethan_BOSS_stage3animation():
	self.visible = true
	self.get_parent().get_node("Ethan_ANIMATION_L").visible = false
	play("deadlift")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").deactivateAll()

func _on_stage3_timeout():
	play("idle")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_NEUTRAL").activate()
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").canDamage = true


func _on_Ethan_BOSS_tornadoStart():
	self.visible = true
	self.get_parent().get_node("Ethan_ANIMATION_L").visible = false
	play("tornado")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").deactivateAll()


func _on_Tornado_Randomizer_resetTornado():
	self.visible = true
	self.get_parent().get_node("Ethan_ANIMATION_L").visible = false
	play("tornado_return")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").deactivateAll()

func _on_tornadoOnscreen_timeout():
	play("idle")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_NEUTRAL").activate()


func _on_Jeep_outro_timeout():
	play("idle")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").get_node("Ethan_BOSS_HITBOX_NEUTRAL").activate()

func _on_death_timeout():
	self.visible = false
	play("idle")

func _on_Ethan_BOSS_dead():
	self.visible = true
	self.get_parent().get_node("Ethan_ANIMATION_L").visible = false
	play("death")
	self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA").deactivateAll()
