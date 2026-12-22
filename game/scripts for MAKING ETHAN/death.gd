extends Timer


func _on_death_timeout():
	stop()
	self.get_parent().get_parent().get_node("Ethan_Sprung_SOUND").stop()
	get_tree().change_scene("res://Lore1.tscn")


func _on_Ethan_BOSS_dead():
	start(5)
