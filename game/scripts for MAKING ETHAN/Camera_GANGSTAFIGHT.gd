extends Camera2D

var Jake1_Dead = false
var Jake2_Dead = false

var inRange = false

var triggeredCamera = false

func _on_Death_TIMER_timeout():
	Jake1_Dead = true


func _on_Death_TIMER2_timeout():
	Jake2_Dead = true


func _process(delta):
	if self.get_parent().get_node("Martin_PLAYER").position.x >= 2400:
		if Jake2_Dead == true and Jake1_Dead == true and triggeredCamera == false:
			triggeredCamera = true
			self.current = true
			
			self.get_parent().get_node("Ethan_BOSS").CANMOVE()
			self.get_parent().get_node("Ethan_BOSS").get_node("Ethan_Intro").MOVE1()
			self.get_node("rumbleIntro_SOUND").play()
			self.get_parent().get_node("Side Walls").get_node("Left1").disabled = false
			
			self.get_parent().get_node("Martin_PLAYER").CANTMOVE()
			self.get_parent().get_node("Martin_PLAYER").get_node("Martin_ANIMATION").BOSSLOCKOUT()
			
			self.get_parent().get_node("Background_SOUND/phaseOut").activated = true
