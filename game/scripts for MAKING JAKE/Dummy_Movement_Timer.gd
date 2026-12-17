extends Timer


func _on_Dummy_AI_movement_timer():
	start(1)


func _on_Dummy_Movement_Timer_timeout():
	stop()
	start(1)
