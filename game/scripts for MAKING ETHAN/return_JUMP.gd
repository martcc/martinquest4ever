extends Timer


func _on_Ethan_BOSS_HANG_returnBOSS():
	start(2)


func _on_return_JUMP_timeout():
	stop()
	self.get_parent().get_parent().get_node("Ethan_BOSS_HITBOX_AREA/Ethan_BOSS_HITBOX_BULL").activate()
