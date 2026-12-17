extends Area2D

var targets
var array =[]

var attackName = "tornado2"
var damage = 20
var knockbackDistance = 20
var stunTime = 1
var facingLeft = false

var dead = false

func _process(_delta):
	if dead == false:
		targets = get_overlapping_areas()
		for targety in targets:
			if targety.get_parent() == self.get_parent().get_parent().get_parent().get_node("Martin_PLAYER") and false == array.has(targety):
				targety.PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft)
				array.append(targety)
				self.get_parent().visible = false


func arrayClearing():
	array.clear()
	self.get_parent().visible = true
