extends Area2D

var targets
var array =[]

signal HIT_FIREBALL
var attackName = "fireball"
var damage = 35
var knockbackDistance = 4
var stunTime = 0.5

var facingLeft = false

func _process(_delta):
	targets = get_overlapping_areas()
	for targety in targets:
		if targety != get_node("../Martin_HITBOX") and targety != get_node("../neutral_B_HITBOX_AREA2") and targety != get_node("../neutral_B_HITBOX_AREA") and false == array.has(targety):
			targety.PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft)
			array.append(targety)
			emit_signal("HIT_FIREBALL")


func _on_Fireball_FlyTime2_timeout():
	array.clear()

func _on_Break_Time2_timeout():
	array.clear()

func _on_Martin_Cast_Fireball_CAST_FIREBALL2():
	facingLeft = false

func _on_Martin_Cast_Fireball_CAST_FIREBALL2_L():
	facingLeft = true
