extends CollisionShape2D


func _on_neutral_B2_timeout():
	set_disabled(false)
	self.visible = true
	self.position.x = 48

func _on_Fireball_FlyTime2_timeout():
	set_disabled(true)
	self.visible = false

func _on_neutral_B_HITBOX_AREA2_HIT_FIREBALL():
	set_disabled(true)
	self.visible = false


func _on_neutral_B2_L_timeout():
	set_disabled(false)
	self.visible = true
	self.position.x = -104
