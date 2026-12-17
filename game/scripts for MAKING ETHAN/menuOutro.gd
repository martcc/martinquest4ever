extends Timer


func _on_toStart_send2Start():
	start(3)


func _on_menuOutro_timeout():
	stop()
	get_tree().change_scene("res://Intro.tscn")
