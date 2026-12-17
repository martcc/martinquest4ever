extends Node


var canClick = true
signal startIntro


func _process(delta):
	if canClick == true:
		if Input.is_action_just_pressed("A") or Input.is_action_just_pressed("B") or Input.is_action_just_pressed("POWER") or Input.is_action_just_pressed("Up") or Input.is_action_just_pressed("Down") or Input.is_action_just_pressed("Left") or Input.is_action_just_pressed("Right"):
			canClick = false
			emit_signal("startIntro")
			self.get_parent().get_node("Intro_Click_ANIMATION").play("pressed")
			self.get_parent().get_node("DVD_Black").visible = false
			self.get_parent().get_node("DVD_Bouncing").visible = false
