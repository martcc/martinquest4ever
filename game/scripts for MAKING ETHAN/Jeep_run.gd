extends Timer


func _on_Jeep_intro_timeout():
	start(3)


func _on_Jeep_run_timeout():
	stop()
