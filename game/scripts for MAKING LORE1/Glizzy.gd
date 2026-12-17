extends Sprite


func _on_buttons_secondButton():
	self.get_node("Glizzy_Selected").visible = true


func _on_Glizzy_SelectedTimer_timeout():
	self.get_node("Glizzy_Selected").visible = false


func _on_twitchTimer_timeout():
	self.visible = false
