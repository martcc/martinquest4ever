extends AnimatedSprite

var moving = false



func _on_Martin_PLAYER_animate_MOTION_L(motion):
	self.visible = true
	get_node("../Martin_ANIMATION").visible = false
	if motion.x != 0:
		if moving == false:
			play("walk")
			moving = true
	if motion.x == 0:
		if moving == true:
			play("idle")
			moving = false


func _on_Martin_PLAYER_animate_crouching_L():
	self.visible = true
	get_node("../Martin_ANIMATION").visible = false
	play("idle_crouch")
	moving = false

func _on_Martin_PLAYER_stop_animate_crouching_L():
	self.visible = true
	get_node("../Martin_ANIMATION").visible = false
	play("idle")
	moving = false





func _on_Martin_PLAYER_animate_neutral_a_L():
	play("neutral_A")

func _on_neutral_A_L_timeout():
	play("idle")



func _on_Martin_PLAYER_animate_crouch_a_L():
	play("crouch_A")

func _on_crouch_A_L_timeout():
	play("idle_crouch")



func _on_Martin_PLAYER_animate_u_a_L():
	self.visible = true
	get_node("../Martin_ANIMATION").visible = false
	play("u_A")

func _on_u_A_L_timeout():
	play("idle")





func _on_u_A_start_L_timeout():
	self.modulate = Color(0.5, 0.5, 0.5)

func _on_Martin_Invincible_u_a_L_timeout():
	self.modulate = Color(1, 1, 1)





func _on_Martin_PLAYER_animate_crouch_b_L():
	play("crouch_B")

func _on_crouch_B_L_timeout():
	play("idle_crouch")



func _on_Martin_Cast_Fireball_CAST_FIREBALL2_L():
	play("neutral_B")

func _on_neutral_B2_L_timeout():
	play("idle")
	get_node("../Martin_HITBOX").canKnockback = true

func _on_Martin_Cast_Fireball_CAST_FIREBALL_L():
	play("neutral_B")

func _on_neutral_B_L_timeout():
	play("idle")
	get_node("../Martin_HITBOX").canKnockback = true



func _on_Martin_PLAYER_animate_u_b_L():
	self.visible = true
	get_node("../Martin_ANIMATION").visible = false
	play("u_B")

func _on_u_B_L_timeout():
	play("idle")



func _on_Martin_PLAYER_stun_L():
	self.visible = true
	get_node("../Martin_ANIMATION").visible = false
	play("stun")
