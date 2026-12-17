extends Timer


func _on_GangstaJake_HITBOX_STOPTIMER():
	start(1)


func _on_Death_TIMER_timeout():
	stop()
	self.get_parent().get_parent().visible = false
