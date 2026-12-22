extends Area2D



var targets
var array =[]

var attackName = "neutral A"
var damage = 15
var knockbackDistance = 4
var stunTime = 0.25
var facingLeft = false


func _process(_delta):
	targets = get_overlapping_areas()
	for targety in targets:
		if targety != get_node("../Martin_HITBOX") and false == array.has(targety):
			targety.PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft)
			array.append(targety)


func _on_neutral_A_timeout():
	array.clear()
