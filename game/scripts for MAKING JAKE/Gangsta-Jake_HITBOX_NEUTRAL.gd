extends CollisionPolygon2D


func _on_Cuh_Kick_Start_timeout():
	set_disabled(true)
	self.visible = false

func _on_Cuh_Kick_GangstaJake_timeout():
	set_disabled(false)
	self.visible = true


func _on_GangstaJake_ANIMATION_idle_hitbox():
	set_disabled(false)
	self.visible = true

func _on_GangstaJake_ANIMATION_walk_hitbox():
	set_disabled(true)
	self.visible = false

func _on_GangstaJake_ENEMY_trigger_Cuh():
	set_disabled(false)
	self.visible = true
