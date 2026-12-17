extends KinematicBody2D


var canMove = false
var motion = Vector2()

signal resetTornado
var towardsGround = true

func goDown():
	print("go down2")
	motion.y = 300
	canMove = true
	self.get_node("tornado2_HITBOX_AREA/tornado2_HITBOX").disabled = false

func goUp():
	motion.y = -300
	canMove = true

func _physics_process(_delta):
	if canMove == true:
		if self.position.y >= 368 and towardsGround == true:
			canMove = false
			motion.y = 0
			towardsGround = false
		elif self.position.y <= -216 and towardsGround == false:
			print("up2")
			canMove = false
			motion.y = 0
			towardsGround = true
			self.get_parent().get_node("shadow2").visible = false
			self.get_node("tornado2_HITBOX_AREA/tornado2_HITBOX").disabled = true
			emit_signal("resetTornado")
		else:
			move_and_slide(motion)
