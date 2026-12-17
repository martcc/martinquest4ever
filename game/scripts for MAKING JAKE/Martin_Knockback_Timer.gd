extends Timer

var doingSomething = false

func _on_Martin_HITBOX_startKNOCKBACK(facingLeft, knockbackDistance, time):
	if doingSomething == false:
		start(0.1)
		doingSomething = true
	elif doingSomething == true:
		stop()
		start(0.1)


func _on_Martin_Knockback_Timer_timeout():
	stop()
	doingSomething = false
