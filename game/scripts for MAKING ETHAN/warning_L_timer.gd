extends Timer


func _on_Jeep_Randomizer_Jeep_L():
	start(1)


func _on_warning_L_timer_timeout():
	stop()
	self.get_parent().get_parent().get_node("Ethan's Jeep_L/Jeep_ANIMATION_L").visible = true
	self.get_parent().get_parent().get_node("Ethan's Jeep_L/FOUR_WHEEL_DRIVE_HITBOX_AREA_L/FOUR_WHEEL_HITBOX_L").disabled = false
