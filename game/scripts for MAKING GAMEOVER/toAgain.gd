extends Node


signal send2Stage
var alreadyPressed = false

func _process(delta):
	if Input.is_action_just_pressed("A") or Input.is_action_just_pressed("B") or Input.is_action_just_pressed("POWER"):
		if alreadyPressed == false:
			alreadyPressed = true
			self.get_parent().get_node("gameover_Counter").stop()
			self.get_parent().get_node("gameover_Martin").play("2")
			self.get_parent().get_node("phoneFella_SOUND").stop()
			self.get_node("selectSOUND/selectSOUNDTIMER").startTimer()
			emit_signal("send2Stage")
