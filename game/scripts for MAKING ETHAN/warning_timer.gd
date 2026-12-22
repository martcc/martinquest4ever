extends Timer


func _on_Jeep_Randomizer_Jeep():
	start(1)


func _on_warning_timer_timeout():
	stop()
	self.get_parent().get_parent().get_node("Ethan's Jeep/Jeep_ANIMATION").visible = true
	self.get_parent().get_parent().get_node("Ethan's Jeep/FOUR_WHEEL_DRIVE_HITBOX_AREA/FOUR_WHEEL_HITBOX").disabled = false
