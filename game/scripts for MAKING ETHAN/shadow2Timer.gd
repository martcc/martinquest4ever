extends Timer


func _on_TORNADO_shadow2():
	start(2)


func _on_shadow2Timer_timeout():
	stop()
	self.get_parent().get_parent().get_node("tornado1").goUp()
	self.get_parent().get_parent().get_node("tornado3").goUp()
	self.get_parent().get_parent().get_node("tornado4").goUp()
