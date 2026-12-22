extends Timer


func _on_M_introTimer_timeout():
	start(1)


func _on_know1Timer_timeout():
	stop()
