extends AnimatedSprite


var canMotion = true

signal walk_hitbox
signal idle_hitbox

var facingLeft
var dead = false

func _on_GangstaJake_ENEMY_animate_motion(motion):
	if dead == false:
		self.visible = true
		get_node("../Gangsta-Jake_ANIMATION_L").visible = false
		if canMotion == true:
			if motion != 0:
				play("cryp_walk")
				emit_signal("walk_hitbox")
			if motion == 0:
				play("idle")
				emit_signal("idle_hitbox")
	

func _on_GangstaJake_ENEMY_trigger_Cuh():
	if dead == false:
		canMotion = false
		play("cuh_kick")

func _on_Cuh_Kick_GangstaJake_timeout():
	if dead == false:
		play("idle")
		canMotion = true


func _on_GangstaJake_ENEMY_stunTimer(stunTime, facingLeftvar):
	if dead == false:
		facingLeft = facingLeftvar
		if facingLeft == false:
			canMotion = false
			play("stun")

func _on_stunTimer_GangstaJake_timeout():
	if dead == false:
		if facingLeft == false:
			play("idle")
			canMotion = true

func _on_GangstaJake_HITBOX_DEATHANIMATION():
	self.visible = true
	get_node("../Gangsta-Jake_ANIMATION_L").visible = false
	get_node("../Gangsta-Jake_ANIMATION_L").dead = true
	dead = true
	play("dead as hell")


func _on_GangstaJake_HITBOX_STARTTIMER():
	play("idle")
