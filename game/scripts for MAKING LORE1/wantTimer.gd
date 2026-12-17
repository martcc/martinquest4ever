extends Timer


func _on_know2_finished():
	start(4)


func _on_wantTimer_timeout():
	stop()
