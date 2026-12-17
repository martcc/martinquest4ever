extends AnimatedSprite


func _on_Martin_SCORE_updateHundredThousand(number):
	if number == 0:
		play("0")
	elif number == 1:
		play("1")
	elif number == 2:
		play("2")
	elif number == 3:
		play("3")
	elif number == 4:
		play("4")
	elif number == 5:
		play("5")
	elif number == 6:
		play("6")
	elif number == 7:
		play("7")
	elif number == 8:
		play("8")
	elif number == 9:
		play("9")
