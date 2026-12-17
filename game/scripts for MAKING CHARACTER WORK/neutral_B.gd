extends Timer


func _on_Martin_Cast_Fireball_CAST_FIREBALL():
	start(1)


func _on_neutral_B_timeout():
	stop()
