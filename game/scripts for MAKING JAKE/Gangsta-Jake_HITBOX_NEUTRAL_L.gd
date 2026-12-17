extends CollisionPolygon2D


func _on_GangstaJake_ANIMATION_L_idle_hitbox_L():
	set_disabled(false)
	self.visible = true

func _on_GangstaJake_ANIMATION_L_walk_hitbox_L():
	set_disabled(true)
	self.visible = false

func _on_GangstaJake_ENEMY_trigger_Cuh_L():
	set_disabled(false)
	self.visible = true


func _on_Cuh_Kick_GangstaJake_L_timeout():
	set_disabled(false)
	self.visible = true

func _on_Cuh_Kick_Start_L_timeout():
	set_disabled(true)
	self.visible = false
