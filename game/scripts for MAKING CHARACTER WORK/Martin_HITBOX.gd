extends Area2D

signal damageTimer

var randomPull

var health = 188
signal health_damage

var knockbackResistance = 39
signal startKNOCKBACK
signal stunTime
var canKnockback = true

signal DEATH
var alreadyDead = false

func PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft):
	
	self.get_parent().modulate = Color(0.6, 0.3, 0.3)
	emit_signal("damageTimer")
	
	
	randomPull = randi() % 100
	
	health = health - damage
	emit_signal("health_damage", health)
	if health <= 0:
		if alreadyDead == false:
			alreadyDead = true
			emit_signal("DEATH")
			self.monitorable = false
			self.get_parent().visible = false
	
	if randomPull > knockbackResistance and canKnockback == true:
		emit_signal("startKNOCKBACK", facingLeft, knockbackDistance, stunTime)
	


func _on_Martin_Damage_Flash_timeout():
	self.get_parent().modulate = Color(1, 1, 1)


func _on_Martin_PLAYER_doingMove():
	canKnockback = false

func _on_Martin_PLAYER_doneMove():
	canKnockback = true


func _on_Martin_Cast_Fireball_CAST_FIREBALL():
	canKnockback = false


func _on_Martin_Cast_Fireball_CAST_FIREBALL2():
	canKnockback = false


func _on_Martin_Cast_Fireball_CAST_FIREBALL2_L():
	canKnockback = false


func _on_Martin_Cast_Fireball_CAST_FIREBALL_L():
	canKnockback = false
