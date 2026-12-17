extends KinematicBody2D

var locationPlayer
var locationSelf
var distanceBetween = 240

var distanceCuh = 63
var distanceBorder1 = 180
var distanceBorder2 = 120

var objective = "nothing"
signal trigger_Cuh
signal trigger_Cuh_L

var decisionLockout = false
var attackLockout = false
var chanceBorder1 = 79
var chanceBorder2 = 9
var chanceAttack = 9
var randomPull

var canMove = true
var canKnock = false
signal stunTimer
var stunTime = 0
var facingLeft

var motion = Vector2()
var knockMotion = Vector2()
signal animate_motion
signal animate_motion_L


func _ready():
	pass



func _process(delta):
	if canKnock == true:
		move_and_slide(knockMotion)
	elif canMove == true:
		move_and_slide(motion)
		locationPlayer = self.get_parent().get_node("Martin_PLAYER").position.x
		locationSelf = self.position.x
		distanceBetween = locationPlayer - locationSelf
		if objective == "Border1" and decisionLockout == false and attackLockout == false:
			if distanceBetween >= 0:
				if distanceBetween >= distanceBorder1 - 1 and distanceBetween <= distanceBorder1 + 1:
					motion.x = 0
				elif distanceBetween <= distanceBorder1:
					motion.x = -50
				elif distanceBetween > distanceBorder1:
					motion.x = 50
				emit_signal("animate_motion_L", motion.x)
			elif distanceBetween < 0:
				if -(distanceBetween) >= distanceBorder1 - 1 and -(distanceBetween) <= distanceBorder1 + 1:
					motion.x = 0
				elif -(distanceBetween) <= distanceBorder1:
					motion.x = 50
				elif -(distanceBetween) > distanceBorder1:
					motion.x = -50
				emit_signal("animate_motion", motion.x)
		elif objective == "Border2" and decisionLockout == false and attackLockout == false:
			if distanceBetween >= 0:
				if distanceBetween >= distanceBorder2 - 1 and distanceBetween <= distanceBorder2 + 1:
					motion.x = 0
				elif distanceBetween <= distanceBorder2:
					motion.x = -25
				elif distanceBetween > distanceBorder2:
					motion.x = 50
				emit_signal("animate_motion_L", motion.x)
			elif distanceBetween < 0:
				if -(distanceBetween) >= distanceBorder2 - 1 and -(distanceBetween) <= distanceBorder2 + 1:
					motion.x = 0
				elif -(distanceBetween) <= distanceBorder2:
					motion.x = 25
				elif -(distanceBetween) > distanceBorder2:
					motion.x = -50
				emit_signal("animate_motion", motion.x)
		elif objective == "Attack" and decisionLockout == false:
			if distanceBetween >= 0:
				if distanceBetween >= distanceCuh - 4 and distanceBetween <= distanceCuh + 4:
					decisionLockout = true
					attackLockout = true
					emit_signal("trigger_Cuh_L")
					motion.x = 0
				elif distanceBetween <= distanceCuh:
					motion.x = -25
				elif distanceBetween > distanceCuh:
					motion.x = 200
				emit_signal("animate_motion_L", motion.x)
			elif distanceBetween < 0:
				if -(distanceBetween) >= distanceCuh - 4 and -(distanceBetween) <= distanceCuh + 4:
					decisionLockout = true
					attackLockout = true
					emit_signal("trigger_Cuh")
					motion.x = 0
				elif -(distanceBetween) <= distanceCuh:
					motion.x = 25
				elif -(distanceBetween) > distanceCuh:
					motion.x = -200
				emit_signal("animate_motion", motion.x)


func _on_DecisionTimer_GangstaJake2_timeout():
	if decisionLockout == false:
		if distanceBetween < 0:
			distanceBetween = -(distanceBetween)
		if distanceBetween >= 0 and distanceBetween <= 63:
			chanceBorder1 = 4
			chanceBorder2 = 9
			chanceAttack = 84
		elif distanceBetween > 63 and distanceBetween <= 120:
			chanceBorder1 = 9
			chanceBorder2 = 14
			chanceAttack = 74
		elif distanceBetween > 120 and distanceBetween <= 180:
			chanceBorder1 = 19
			chanceBorder2 = 14
			chanceAttack = 64
		elif distanceBetween > 180:
			chanceBorder1 = 19
			chanceBorder2 = 19
			chanceAttack = 59
	
	if decisionLockout == false and attackLockout == false:
		randomPull = randi() % 100
		if randomPull <= chanceBorder1:
			objective = "Border1"
		elif randomPull <= chanceBorder1 + chanceBorder2:
			objective = "Border2"
		elif randomPull <= chanceBorder1 + chanceBorder2 + chanceAttack:
			objective = "Attack"

func _on_Cuh_Kick_GangstaJake_timeout():
	decisionLockout = false
	attackLockout = false
	objective = "Border2"


func _on_GangstaJake_HITBOX_startKNOCKBACK(facingLeftvar, knockbackDistance, stun):
	facingLeft = facingLeftvar
	if attackLockout == false:
		stunTime = stun
		canMove = false
		canKnock = true
		decisionLockout = true
		if facingLeft == true:
			knockMotion.x =(-100) * knockbackDistance
		if facingLeft == false:
			knockMotion.x =(100) * knockbackDistance

func _on_Knockback_Timer_GangstaJake_timeout():
	if attackLockout == false:
		knockMotion.x = 0
		emit_signal("stunTimer", stunTime, facingLeft)


func _on_Damage_Flash_GangstaJake_timeout():
	self.modulate = Color(1, 1, 1)


func _on_stunTimer_GangstaJake_timeout():
	if attackLockout == false:
		canMove = true
		canKnock = false
		decisionLockout = false


func _on_Cuh_Kick_GangstaJake_L_timeout():
	decisionLockout = false
	attackLockout = false
	objective = "Border2"
