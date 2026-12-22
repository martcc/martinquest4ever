extends Node

var check1 = false
var check2 = false
var check3 = false
var check4 = false

signal start_timer
signal stop_timer

signal start_button_timer

func _on_Martin_PLAYER_coordinates_launch(x, y):

	
	
	
	
	
	
	
	
	if x == 0 and y == 0 and check1 == false:
		check1 = true
	
	
	
	
	
	
	
	
	
	if x == 0 and y == -1 and check2 == false and check1 == true:
		check2 = true
		emit_signal("start_timer")
	elif x != 0 and y != 0 and check1 == true and check2 == false:
		check1 = false
		emit_signal("stop_timer")
	
	
	
	
	
	
	
	
	
	if x == 1 and y == -1 and check2 == true and check1 == true and check3 == false:
		check3 = true
		emit_signal("start_timer")
	elif x != 0 and y != -1 and check2 == true and check1 == true and check3 == false:
		check1 = false
		check2 = false
		emit_signal("stop_timer")
		
	
	
	
	
	
	
	
	
	if x == 1 and y == 0 and check1 == true and check2 == true and check3 == true and check4 == false:
		emit_signal("stop_timer")
		emit_signal("start_button_timer")
		check1 = false
		check2 = false
		check3 = false
	elif x != 1 and y != -1 and check1 == true and check2 == true and check3 == true and check4 == false:
		emit_signal("stop_timer")
		check1 = false
		check2 = false
		check3 = false


func _on_u_COMBO_timer_L_timeout():
	check1 = false
	check2 = false
	check3 = false
	
