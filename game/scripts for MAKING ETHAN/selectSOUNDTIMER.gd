extends Timer


func startTimer():
	start(0.5)
	self.get_parent().play()


func _on_selectSOUNDTIMER_timeout():
	stop()
	self.get_parent().stop()
