extends Node


var canClick = false
signal startOutro


func _process(delta):
	if canClick == true:
		if Input.is_action_just_pressed("A") or Input.is_action_just_pressed("B") or Input.is_action_just_pressed("POWER") or Input.is_action_just_pressed("Up") or Input.is_action_just_pressed("Down") or Input.is_action_just_pressed("Left") or Input.is_action_just_pressed("Right"):
			canClick = false
			emit_signal("startOutro")
			self.get_parent().get_node("Intro_Click_ANIMATION").play("pressed")


func _on_Intro_Screen_ANIMATION_startTimer():
	canClick = true


func _on_screenSaver_timeout():
	canClick = false
