extends Timer


func _on_Intro_Screen_ANIMATION_startTimer():
	start(30)


func _on_screenSaver_timeout():
	stop()
	self.get_parent().get_node("DVD_Black").visible = true
	self.get_parent().get_node("DVD_Bouncing").visible = true
	self.get_parent().get_node("checkScreen").canClick = true
	self.get_parent().get_node("Intro_Screen_ANIMATION").play("background")
	self.get_parent().get_node("Intro_Click_ANIMATION").play("idle")
