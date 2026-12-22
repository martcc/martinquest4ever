extends Timer


func _on_checkScreen_startIntro():
	start(0.5)
	self.get_parent().play(0)


func _on_selectTimer_timeout():
	stop()
	self.get_parent().stop()
