extends Area2D

var targets
var array =[]

var attackName = "cuch kick"
var damage = 10
var knockbackDistance = 5
var stunTime = 0.2
var facingLeft = false

var dead = false

func _process(_delta):
	if dead == false:
		targets = get_overlapping_areas()
		for targety in targets:
			if targety.get_parent() == self.get_parent().get_parent().get_node("Martin_PLAYER") and false == array.has(targety):
				targety.PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft)
				array.append(targety)


func PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft):
	pass


func _on_Cuh_Kick_GangstaJake_L_timeout():
	array.clear()
