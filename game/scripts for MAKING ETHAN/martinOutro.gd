extends Timer


func _on_toAgain_send2Stage():
	start(0.75)


func _on_martinOutro_timeout():
	stop()
	get_tree().change_scene("res://Node2D.tscn")
