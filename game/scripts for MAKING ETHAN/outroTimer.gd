extends Timer


func _on_checkClick_startOutro():
	start(0.01)


func _on_outroTimer_timeout():
	stop()
	print("AMONG US")
	self.get_node("Select_SOUND").play(0)
