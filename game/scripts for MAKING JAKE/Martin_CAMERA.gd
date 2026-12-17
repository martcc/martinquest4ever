extends Camera2D

var selfPosition

var Jake1_FIRED = false
signal Jake1_READY

var Jake2_FIRED = false
signal Jake2_READY

func _process(delta):
	selfPosition = self.get_parent().position.x
	if selfPosition >= 814 and Jake1_FIRED == false:
		emit_signal("Jake1_READY")
		Jake1_FIRED = true
	if selfPosition >= 1550 and Jake2_FIRED == false:
		emit_signal("Jake2_READY")
		Jake2_FIRED = true
	
	
