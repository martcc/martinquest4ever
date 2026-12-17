extends AnimatedSprite


signal startTimer


func startTimers():
	play("final_background")
	self.get_parent().get_node("Martin_Intro").position.x = 472
	self.get_parent().get_node("Title_intro").position.x = -472
	self.get_parent().get_node("Intro_Click_ANIMATION").play("press")
	emit_signal("startTimer")


func _on_Title_intro_comeInT():
	startTimers()
