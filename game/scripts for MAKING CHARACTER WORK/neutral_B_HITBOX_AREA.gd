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
		if targety != get_parent().get_parent().get_node("Martin_PLAYER").get_node("Martin_HITBOX") and targety != self.get_parent().get_parent().get_node("Martin_Fireball2/neutral_B_HITBOX_AREA2") and targety != self.get_parent().get_parent().get_node("Martin_Fireball/neutral_B_HITBOX_AREA") and false == array.has(targety):
			targety.PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft)
			array.append(targety)
			emit_signal("HIT_FIREBALL")


func _on_Fireball_FlyTime_timeout():
	array.clear()

func _on_Break_Time_timeout():
	array.clear()

func _on_Martin_Cast_Fireball_CAST_FIREBALL():
	facingLeft = false

func _on_Martin_Cast_Fireball_CAST_FIREBALL_L():
	facingLeft = true
