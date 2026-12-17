extends Timer


func _on_buttons_secondButton():
	start(0.2)


func _on_Glizzy_SelectedTimer_timeout():
	stop()
