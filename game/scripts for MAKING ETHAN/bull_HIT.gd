extends Timer


func _on_bull_PRE_timeout():
	self.get_parent().get_node("Bull_HITBOX").activate()
	start(0.4)


func _on_bull_HIT_timeout():
	self.get_parent().get_node("Bull_HITBOX").deactivate()
	stop()
