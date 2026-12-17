extends Sprite


func _on_buttons_firstButton():
	self.get_node("Donut_Selected").visible = true


func _on_Donut_SelectedTimer_timeout():
	self.get_node("Donut_Selected").visible = false


func _on_twitchTimer_timeout():
	self.visible = false
