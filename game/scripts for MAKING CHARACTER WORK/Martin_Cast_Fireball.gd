extends Node


var FireballOneAvailable = true
var FireballTwoAvailable = true

signal CAST_FIREBALL
signal CAST_FIREBALL_L

signal CAST_FIREBALL2
signal CAST_FIREBALL2_L

signal reduceMana

func _on_Martin_PLAYER_animate_neutral_b(facingLeft):
	if FireballOneAvailable:
		emit_signal("reduceMana")
		FireballOneAvailable = false
		if facingLeft == false:
			emit_signal("CAST_FIREBALL")
		if facingLeft == true:
			emit_signal("CAST_FIREBALL_L")
	
	elif FireballTwoAvailable:
		emit_signal("reduceMana")
		FireballTwoAvailable = false
		if facingLeft == false:
			emit_signal("CAST_FIREBALL2")
		if facingLeft == true:
			emit_signal("CAST_FIREBALL2_L")



func _on_Fireball_FlyTime_timeout():
	FireballOneAvailable = true

func _on_Break_Time_timeout():
	FireballOneAvailable = true

func _on_Fireball_FlyTime2_timeout():
	FireballTwoAvailable = true

func _on_Break_Time2_timeout():
	FireballTwoAvailable = true
