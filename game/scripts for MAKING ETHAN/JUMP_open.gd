extends Timer


func _on_return_JUMP_timeout():
	start(0.1)


func _on_JUMP_open_timeout():
	stop()
