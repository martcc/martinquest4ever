extends Timer


func _on_checkClick_startOutro():
	start(0.5)


func _on_selectTimer2_timeout():
	stop()
	self.get_parent().stop()
	print("Changing")
	get_tree().change_scene("res://Node2D.tscn")
