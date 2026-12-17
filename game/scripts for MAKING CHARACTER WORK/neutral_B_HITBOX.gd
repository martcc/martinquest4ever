extends CollisionShape2D


func _on_neutral_B_timeout():
	set_disabled(false)
	self.visible = true
	self.position.x = 48

func _on_Fireball_FlyTime_timeout():
	set_disabled(true)
	self.visible = false

func _on_neutral_B_HITBOX_AREA_HIT_FIREBALL():
	set_disabled(true)
	self.visible = false

func _on_neutral_B_L_timeout():
	set_disabled(false)
	self.visible = true
	self.position.x = -104

