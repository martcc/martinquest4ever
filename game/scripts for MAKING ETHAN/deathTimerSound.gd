extends Timer


func _on_Martin_HITBOX_DEATH():
	start(1.4)


func _on_deathTimerSound_timeout():
	stop()
	self.get_parent().stop()
