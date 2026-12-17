extends AnimatedSprite


var canMotion = true

signal walk_hitbox_L
signal idle_hitbox_L

var facingLeft

var dead = false

func _on_GangstaJake_ENEMY_animate_motion_L(motion):
	if dead == false:
		self.visible = true
		get_node("../Gangsta-Jake_ANIMATION").visible = false
		if canMotion == true:
			if motion != 0:
				play("cryp_walk")
				emit_signal("walk_hitbox_L")
			if motion == 0:
				play("idle")
				emit_signal("idle_hitbox_L")


func _on_GangstaJake_ENEMY_trigger_Cuh_L():
	if dead == false:
		canMotion = false
		play("cuh_kick")


func _on_Cuh_Kick_GangstaJake_L_timeout():
	if dead == false:
		play("idle")
		canMotion = true


func _on_stunTimer_GangstaJake_timeout():
	if dead == false:
		if facingLeft == true:
			play("idle")
			canMotion = true

func _on_GangstaJake_ENEMY_stunTimer(stun, facingLeftvar):
	if dead == false:
		facingLeft = facingLeftvar
		if facingLeftvar == true:
			canMotion = false
			play("stun")


func _on_GangstaJake_HITBOX_STARTTIMER():
	play("idle")
