extends Area2D

var targets
var array =[]

var counter = 1
var finalHIT = false
signal start_framecounter
signal final_START
signal CONNECTED

var attackName = "u_B"
var damage = 5
var knockbackDistance = 0
var stunTime = 0.125

var attackName2 = "u_B_final"
var damage2 = 40
var knockbackDistance2 = 15
var stunTime2 = 0.5

var facingLeft = true

func _process(_delta):
	targets = get_overlapping_areas()
	for targety in targets:
		if targety != get_node("../Martin_HITBOX") and false == array.has(targety):
			if finalHIT == false:
				targety.PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft)
				array.append(targety)
				emit_signal("start_framecounter")
				emit_signal("CONNECTED")
			else:
				targety.PassDamage(attackName2, damage2, knockbackDistance2, stunTime2, facingLeft)
				array.append(targety)


func _on_u_B_HITBOX_L_finalON():
	finalHIT = true
	array.clear()


func _on_u_B_L_timeout():
	array.clear()
	counter = 1
	finalHIT = false


func _on_u_B_framecounter_L_timeout():
	if counter < 7:
		emit_signal("start_framecounter")
		array.clear()
		counter = counter + 1
	else:
		finalHIT = true
		emit_signal("final_START")
