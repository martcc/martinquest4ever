extends Area2D


signal damageTimer

var health = 1184
signal updateHealth

var stage2FIRED = false
var stage3FIRED = false
var deathFIRED = false

signal stage2trigger
signal stage3trigger
signal deathtrigger

var canDamage = true


func deactivateAll():
	self.get_node("Ethan_BOSS_HITBOX_NEUTRAL_L").deactivate()
	self.get_node("Ethan_BOSS_HITBOX_NEUTRAL").deactivate()
	self.get_node("Ethan_BOSS_HITBOX_WALK_SHARE").deactivate()
	self.get_node("Ethan_BOSS_HITBOX_BULL").deactivate()
	self.get_node("Ethan_BOSS_HITBOX_BULL_L").deactivate()

func PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft):
	
	self.get_parent().modulate = Color(0.6, 0.3, 0.3)
	emit_signal("damageTimer")
	
	
	if canDamage == true:
		health = health - damage
	
	if stage2FIRED == false and health <= 792:
		stage2FIRED = true
		health = 792
		canDamage = false
		emit_signal("stage2trigger")
	
	if stage3FIRED == false and health <= 400:
		stage3FIRED = true
		health = 400
		canDamage = false
		emit_signal("stage3trigger")
	
	if deathFIRED == false and health <= 0:
		deathFIRED = true
		emit_signal("deathtrigger")
	
	emit_signal("updateHealth", health)
