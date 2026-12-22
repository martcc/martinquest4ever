extends CollisionPolygon2D


func _on_GangstaJake_ENEMY_stunTimer(time, facingLeft):
	if facingLeft == true:
		set_disabled(false)
		self.visible = true
		
		self.get_parent().get_node("Gangsta-Jake_HITBOX_CUH_L").set_disabled(true)
		self.get_parent().get_node("Gangsta-Jake_HITBOX_NEUTRAL_L").set_disabled(true)
		self.get_parent().get_node("Gangsta-Jake_HITBOX_WALK_L").set_disabled(true)
		self.get_parent().get_node("Gangsta-Jake_HITBOX_CUH_L").visible = false
		self.get_parent().get_node("Gangsta-Jake_HITBOX_NEUTRAL_L").visible = false
		self.get_parent().get_node("Gangsta-Jake_HITBOX_WALK_L").visible = false


func _on_stunTimer_GangstaJake_timeout():
	set_disabled(true)
	self.visible = false


func _on_GangstaJake_ENEMY_animate_motion(motion):
	set_disabled(true)
	self.visible = false
	self.get_parent().get_node("Gangsta-Jake_HITBOX_CUH_L").set_disabled(true)
	self.get_parent().get_node("Gangsta-Jake_HITBOX_NEUTRAL_L").set_disabled(true)
	self.get_parent().get_node("Gangsta-Jake_HITBOX_WALK_L").set_disabled(true)
	self.get_parent().get_node("Gangsta-Jake_HITBOX_CUH_L").visible = false
	self.get_parent().get_node("Gangsta-Jake_HITBOX_NEUTRAL_L").visible = false
	self.get_parent().get_node("Gangsta-Jake_HITBOX_WALK_L").visible = false
