extends Timer


func _on_GangstaJake_HITBOX_DEATHANIMATION():
	start(1)


func _on_Death_TIMER2_timeout():
	stop()
	self.get_parent().get_parent().visible = false
