extends Node


var canPick = false
signal firstButton
signal secondButton
signal thirdButton

signal wrong

var correct = ""


func _process(delta):
	if canPick == true:
		if Input.is_action_just_pressed("A"):
			if correct == "Donut":
				emit_signal("firstButton")
				canPick = false
			else:
				print("signalWrong")
				emit_signal("wrong")
			
		elif Input.is_action_just_pressed("B"):
			if correct == "Glizzy":
				emit_signal("secondButton")
				canPick = false
			else:
				print("DSDF")
				emit_signal("wrong")
			
		elif Input.is_action_just_pressed("POWER"):
			if correct == "Soda":
				emit_signal("thirdButton")
				canPick = false
			else:
				print("SIGNAL")
				emit_signal("wrong")


func _on_hotdog_finished():
	correct = "Glizzy"
	canPick = true


func _on_soda_SOUND_finished():
	correct = "Soda"
	canPick = true
