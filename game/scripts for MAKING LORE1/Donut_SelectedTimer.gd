extends Timer


func _on_buttons_firstButton():
	start(0.2)


func _on_Donut_SelectedTimer_timeout():
	stop()
