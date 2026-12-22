extends Area2D

var targets
var array =[]
var mid = true

var attackName = "crouch_B"
var damage = 20
var knockbackDistance = 6
var stunTime = 0.25

var attackName2 = "crouch B_close"
var damage2 = 15
var knockbackDistance2 = 2
var stunTime2 = 0.25

var facingLeft = true

func _process(_delta):
	targets = get_overlapping_areas()
	for targety in targets:
		if targety != get_node("../Martin_HITBOX") and false == array.has(targety):
			if mid == false:
				targety.PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft)
			if mid == true:
				targety.PassDamage(attackName2, damage2, knockbackDistance2, stunTime2, facingLeft)
			array.append(targety)


func _on_crouch_B_HITBOX_mid_L_mid_disabled_L():
	array.clear()
	mid = false


func _on_crouch_B_L_timeout():
	array.clear()
	mid = true
