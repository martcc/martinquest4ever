extends Timer


func _on_bull_PRE_L_timeout():
	self.get_parent().get_node("Bull_HITBOX_L").activate()
	start(0.4)


func _on_bull_HIT_L_timeout():
	self.get_parent().get_node("Bull_HITBOX_L").deactivate()
	stop()
