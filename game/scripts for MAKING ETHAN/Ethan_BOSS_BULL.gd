extends CollisionPolygon2D


func activate():
	self.disabled = false
	self.visible = true
	
	self.get_parent().get_node("Ethan_BOSS_HITBOX_NEUTRAL_L").deactivate()
	self.get_parent().get_node("Ethan_BOSS_HITBOX_WALK_SHARE").deactivate()
	self.get_parent().get_node("Ethan_BOSS_HITBOX_NEUTRAL").deactivate()
	self.get_parent().get_node("Ethan_BOSS_HITBOX_BULL_L").deactivate()


func deactivate():
	self.disabled = true
	self.visible = false
