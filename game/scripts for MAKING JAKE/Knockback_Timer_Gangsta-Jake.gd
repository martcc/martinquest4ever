extends Timer

var doingSomething = false

func _on_GangstaJake_HITBOX_startKNOCKBACK(facingLeft, knockbackDistance, stunTime):
	if doingSomething == false:
		start(0.1)
		doingSomething = true
	elif doingSomething == true:
		stop()
		start(0.1)


func _on_Knockback_Timer_GangstaJake_timeout():
	stop()
	doingSomething = false
