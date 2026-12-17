extends AnimatedSprite

var mana = 5

func _on_Martin_PLAYER_animate_crouch_b():
	mana = mana - 1
	if mana == 0:
		play("idle")
	elif mana == 1:
		play("mana1")
	elif mana == 2:
		play("mana2")
	elif mana == 3:
		play("mana3")
	elif mana == 4:
		play("mana4")


func _on_Martin_PLAYER_animate_crouch_b_L():
	mana = mana - 1
	if mana == 0:
		play("idle")
	elif mana == 1:
		play("mana1")
	elif mana == 2:
		play("mana2")
	elif mana == 3:
		play("mana3")
	elif mana == 4:
		play("mana4")


func _on_Martin_PLAYER_animate_u_b_L():
	mana = mana - 2
	if mana == 0:
		play("idle")
	elif mana == 1:
		play("mana1")
	elif mana == 2:
		play("mana2")
	elif mana == 3:
		play("mana3")
	elif mana == 4:
		play("mana4")


func _on_Martin_PLAYER_animate_u_b():
	mana = mana - 2
	if mana == 0:
		play("idle")
	elif mana == 1:
		play("mana1")
	elif mana == 2:
		play("mana2")
	elif mana == 3:
		play("mana3")
	elif mana == 4:
		play("mana4")


func _on_Martin_Cast_Fireball_reduceMana():
	mana = mana - 1
	if mana == 0:
		play("idle")
	elif mana == 1:
		play("mana1")
	elif mana == 2:
		play("mana2")
	elif mana == 3:
		play("mana3")
	elif mana == 4:
		play("mana4")


func _on_Mana_RegenerationTimer_timeout():
	if mana < 5:
		mana = mana + 1
		if mana == 1:
			play("mana1")
		elif mana == 2:
			play("mana2")
		elif mana == 3:
			play("mana3")
		elif mana == 4:
			play("mana4")
		elif mana == 5:
			play("mana5")
