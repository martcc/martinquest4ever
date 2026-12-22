extends Sprite


func _on_buttons_thirdButton():
	self.get_node("Soda_Selected").visible = true


func _on_Soda_SelectedTimer_timeout():
	self.get_node("Soda_Selected").visible = false


func _on_twitchTimer_timeout():
	self.visible = false
