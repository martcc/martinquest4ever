extends AnimatedSprite


func changeHealth(health):
	if health <= 0:
		play("idle")
	elif health <= 4:
		play("health1")
	elif health <= 8:
		play("health2")
	elif health <= 12:
		play("health3")
	elif health <= 16:
		play("health4")
	elif health <= 20:
		play("health5")
	elif health <= 24:
		play("health6")
	elif health <= 28:
		play("health7")
	elif health <= 32:
		play("health8")
	elif health <= 36:
		play("health9")
	elif health <= 40:
		play("health10")
	elif health <= 44:
		play("health11")
	elif health <= 48:
		play("health12")
	elif health <= 52:
		play("health13")
	elif health <= 56:
		play("health14")
	elif health <= 60:
		play("health15")
	elif health <= 64:
		play("health16")
	elif health <= 68:
		play("health17")
	elif health <= 72:
		play("health18")
	elif health <= 76:
		play("health19")
	elif health <= 80:
		play("health20")
	elif health <= 84:
		play("health21")
	elif health <= 88:
		play("health22")
	elif health <= 92:
		play("health23")
	elif health <= 96:
		play("health24")
	elif health <= 100:
		play("health25")
	elif health <= 104:
		play("health26")
	elif health <= 108:
		play("health27")
	elif health <= 112:
		play("health28")
	elif health <= 116:
		play("health29")
	elif health <= 120:
		play("health30")
	elif health <= 124:
		play("health31")
	elif health <= 128:
		play("health32")
	elif health <= 132:
		play("health33")
	elif health <= 136:
		play("health34")
	elif health <= 140:
		play("health35")
	elif health <= 144:
		play("health36")
	elif health <= 148:
		play("health37")
	elif health <= 152:
		play("health38")
	elif health <= 156:
		play("health39")
	elif health <= 160:
		play("health40")
	elif health <= 164:
		play("health41")
	elif health <= 168:
		play("health42")
	elif health <= 172:
		play("health43")
	elif health <= 176:
		play("health44")
	elif health <= 180:
		play("health45")
	elif health <= 184:
		play("health46")
	elif health <= 188:
		play("health47")

func _on_Martin_HITBOX_health_damage(health):
	changeHealth(health)
