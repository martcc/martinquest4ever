extends Timer

var doingSomething = false

func _on_stunTimer_GangstaJake_timeout():
	self.get_parent().get_parent().modulate = Color(1, 1, 1)
	stop()
	doingSomething = false


func _on_GangstaJake_ENEMY_stunTimer(stunTime, facingLeft):
	if doingSomething == true:
		stop()
		start(stunTime)
	if doingSomething == false:
		start(stunTime)
		doingSomething = true

