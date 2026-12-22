extends Timer


var doingSomething = false


func _on_Stun_Timer_timeout():
	stop()
	self.get_parent().modulate = Color(1, 1, 1)
	print("NORMAL")
	self.get_parent().get_node("Martin_ANIMATION").play("idle")
	self.get_parent().get_node("Martin_ANIMATION_L").play("idle")


func _on_Martin_PLAYER_stunTimer_Knock(time):
	if doingSomething == false:
		doingSomething = true
		start(time)
	elif doingSomething == true:
		stop()
		start(time)
