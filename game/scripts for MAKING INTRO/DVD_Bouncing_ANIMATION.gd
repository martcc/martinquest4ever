extends AnimatedSprite


var counter = 0
var hasCollided = false


func slide():
	counter = counter + 1
	if counter == 1:
		play("1")
	if counter == 2:
		play("2")
	if counter == 3:
		play("3")
	if counter == 4:
		play("4")
	if counter == 5:
		play("5")
	if counter == 6:
		play("6")
	if counter == 7:
		play("7")
		counter = 0
	hasCollided = false
	


func _process(delta):
	if hasCollided == false:
		if self.get_parent().position.x <= 80:
			hasCollided = true
			self.get_parent().motion.x = 100
			slide()
		elif self.get_parent().position.x >= 944:
			hasCollided = true
			self.get_parent().motion.x = -100
			slide()
		elif self.get_parent().position.y <= 42:
			hasCollided = true
			self.get_parent().motion.y = 100
			slide()
		elif self.get_parent().position.y >= 557:
			hasCollided = true
			self.get_parent().motion.y = -100
			slide()
