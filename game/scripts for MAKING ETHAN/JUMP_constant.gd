extends Timer


func _on_upDown_JUMP_timeout():
	start(2)


func _on_JUMP_constant_timeout():
	stop()
