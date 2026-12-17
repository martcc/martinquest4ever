extends Timer


func _on_know1_finished():
	start(2)

func _on_know2Timer_timeout():
	stop()
