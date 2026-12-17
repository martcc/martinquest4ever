extends CollisionPolygon2D




func _on_GangstaJake_ENEMY_stunTimer(time, facingLeft):
	if facingLeft == false:
		set_disabled(false)
		self.visible = true
		
		self.get_parent().get_node("Gangsta-Jake_HITBOX_CUH").set_disabled(true)
		self.get_parent().get_node("Gangsta-Jake_HITBOX_NEUTRAL").set_disabled(true)
		self.get_parent().get_node("Gangsta-Jake_HITBOX_WALK").set_disabled(true)
		self.get_parent().get_node("Gangsta-Jake_HITBOX_CUH").visible = false
		self.get_parent().get_node("Gangsta-Jake_HITBOX_NEUTRAL").visible = false
		self.get_parent().get_node("Gangsta-Jake_HITBOX_WALK").visible = false


func _on_stunTimer_GangstaJake_timeout():
	set_disabled(true)
	self.visible = false


func _on_GangstaJake_ENEMY_animate_motion_L(motion):
	set_disabled(true)
	self.visible = false
	self.get_parent().get_node("Gangsta-Jake_HITBOX_CUH").set_disabled(true)
	self.get_parent().get_node("Gangsta-Jake_HITBOX_NEUTRAL").set_disabled(true)
	self.get_parent().get_node("Gangsta-Jake_HITBOX_WALK").set_disabled(true)
	self.get_parent().get_node("Gangsta-Jake_HITBOX_CUH").visible = false
	self.get_parent().get_node("Gangsta-Jake_HITBOX_NEUTRAL").visible = false
	self.get_parent().get_node("Gangsta-Jake_HITBOX_WALK").visible = false
