extends Area2D

var targets
var array =[]

var attackName = "red bull dash"
var damage = 30
var knockbackDistance = 20
var stunTime = 2
var facingLeft = false

var dead = false

func _process(_delta):
	if dead == false:
		targets = get_overlapping_areas()
		for targety in targets:
			if targety.get_parent() == self.get_parent().get_parent().get_node("Martin_PLAYER") and false == array.has(targety):
				targety.PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft)
				array.append(targety)


func _on_bull_cooldown_L_timeout():
	array.clear()
