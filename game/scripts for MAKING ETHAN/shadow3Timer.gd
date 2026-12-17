extends Timer


func _on_TORNADO_shadow3():
	start(2)


func _on_shadow3Timer_timeout():
	stop()
	self.get_parent().get_parent().get_node("tornado1").goUp()
	self.get_parent().get_parent().get_node("tornado2").goUp()
	self.get_parent().get_parent().get_node("tornado4").goUp()
