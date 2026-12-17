extends AnimatedSprite

var moving = false

func BOSSLOCKOUT():
	self.visible = true
	get_node("../Martin_ANIMATION_L").visible = false
	play("idle")

func _on_Martin_PLAYER_animate_MOTION(motion):
	self.visible = true
	get_node("../Martin_ANIMATION_L").visible = false
	if motion.x != 0:
		if moving == false:
			play("walk")
			moving = true
	if motion.x == 0:
		if moving == true:
			play("idle")
			moving = false


func _on_Martin_PLAYER_animate_crouching():
	self.visible = true
	get_node("../Martin_ANIMATION_L").visible = false
	play("idle_crouch")
	moving = false

func _on_Martin_PLAYER_stop_animate_crouching():
	self.visible = true
	get_node("../Martin_ANIMATION_L").visible = false
	play("idle")
	moving = false





func _on_Martin_PLAYER_animate_neutral_a():
	play("neutral_A")

func _on_neutral_A_timeout():
	play("idle")
	moving = false



func _on_Martin_PLAYER_animate_crouch_a():
	play("crouch_A")

func _on_crouch_A_timeout():
	play("idle_crouch")



func _on_Martin_PLAYER_animate_u_a():
	self.visible = true
	get_node("../Martin_ANIMATION_L").visible = false
	play("u_A")

func _on_u_A_timeout():
	play("idle")
	moving = false





func _on_Martin_PLAYER_animate_crouch_b():
	play("crouch_B")

func _on_crouch_B_timeout():
	play("idle_crouch")





func _on_u_A_start_timeout():
	self.modulate = Color(0.5, 0.5, 0.5)

func _on_Martin_Invincible_u_a_timeout():
	self.modulate = Color(1, 1, 1)





func _on_Martin_Cast_Fireball_CAST_FIREBALL():
	play("neutral_B")

func _on_neutral_B_timeout():
	play("idle")
	moving = false
	get_node("../Martin_HITBOX").canKnockback = true

func _on_Martin_Cast_Fireball_CAST_FIREBALL2():
	play("neutral_B")

func _on_neutral_B2_timeout():
	play("idle")
	moving = false
	get_node("../Martin_HITBOX").canKnockback = true



func _on_Martin_PLAYER_animate_u_b():
	self.visible = true
	get_node("../Martin_ANIMATION_L").visible = false
	play("u_B")

func _on_u_B_timeout():
	play("idle")
	moving = false



func _on_Martin_PLAYER_stun():
	self.visible = true
	get_node("../Martin_ANIMATION_L").visible = false
	play("stun")
