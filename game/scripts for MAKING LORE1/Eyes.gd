extends AnimatedSprite


func _on_M_introTimer_timeout():
	self.visible = true


func _on_face_finished():
	play("eyes")


func _on_endTimer_timeout():
	self.visible = false
	get_tree().change_scene("res://Credits.tscn")
