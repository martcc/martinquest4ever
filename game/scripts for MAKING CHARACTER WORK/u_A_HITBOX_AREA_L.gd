extends Area2D

var targets
var array =[]

var attackName = "u_A"
var damage = 55
var knockbackDistance = 20
var stunTime = 0.5
var facingLeft = true

func _process(_delta):
	targets = get_overlapping_areas()
	for targety in targets:
		if targety != get_node("../Martin_HITBOX") and false == array.has(targety):
			targety.PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft)
			array.append(targety)


func _on_u_A_L_timeout():
	array.clear()
