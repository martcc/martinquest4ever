extends Timer


func _on_Martin_HITBOX_DEATH():
	start(4)


func _on_deathTimer_timeout():
	stop()
	get_tree().change_scene("res://Gameover.tscn")
