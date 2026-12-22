extends Timer

var doingSomething = false

func _on_Dummy_startKNOCKBACK(facingLeft, knockbackDistance):
	if doingSomething == false:
		start(0.1)
		doingSomething = true
	if doingSomething == true:
		stop()
		start(0.1)


func _on_knockbackTIMER_timeout():
	stop()
	doingSomething = false
