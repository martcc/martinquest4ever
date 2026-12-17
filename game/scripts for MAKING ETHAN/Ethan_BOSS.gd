extends KinematicBody2D


var canMove = false
var motion = Vector2()

func CANTMOVE():
	canMove = false

func CANMOVE():
	canMove = true

var enemyLeft
var stage = 1

var randomPull
signal decisionTIMER

signal startBull
signal startBull_L
var canBull = false
var bullmotion = Vector2()
var redPoint
signal attackBull
signal attackBull_L
signal bullREVISION
signal bullREVISION_L
var bullLeft

signal startJake
signal peaceOut_Jake

signal jeepStart

signal tornadoStart

var triggerStage2 = false
signal stage2animation
var triggerStage3 = false
signal stage3animation

signal dead

func pickMove():
	randomPull = randi() % 100
	
	
	if triggerStage2 == true:
		emit_signal("stage2animation")
	elif triggerStage3 == true:
		emit_signal("stage3animation")
	
	
	elif stage == 1:
		if randomPull <= 69:
			canMove = false
			if enemyLeft == false:
				emit_signal("startBull")
			else:
				emit_signal("startBull_L")
		else:
			emit_signal("peaceOut_Jake")
	elif stage == 2:
		if randomPull <= 49:
			canMove = false
			if enemyLeft == false:
				emit_signal("startBull")
			else:
				emit_signal("startBull_L")
		elif randomPull <= 69:
			emit_signal("peaceOut_Jake")
		else:
			emit_signal("jeepStart")
	elif stage == 3:
		if randomPull <= 29:
			canMove = false
			if enemyLeft == false:
				emit_signal("startBull")
			else:
				emit_signal("startBull_L")
		elif randomPull <= 49:
			emit_signal("peaceOut_Jake")
		elif randomPull <= 69:
			emit_signal("jeepStart")
		else:
			emit_signal("tornadoStart")
	elif stage == 4:
		print("Ethan dead as hell")
		self.get_parent().get_node("Ethan_SOUND/phaseOut2").activated = true
		self.get_node("Ethan_Sprung_SOUND").play()
		emit_signal("dead")

func _physics_process(_delta):
	if canBull == true:
		move_and_slide(bullmotion)
		if bullLeft == true:
			if self.position.x <= redPoint:
				canBull = false
				emit_signal("attackBull")
				bullmotion.x = 0
		elif bullLeft == false:
			if self.position.x >= redPoint:
				canBull = false
				emit_signal("attackBull_L")
				bullmotion.x = 0
	if canMove == true:
		move_and_slide(motion)




func _on_bull_startTimer_timeout():
	redPoint = self.get_parent().get_node("Martin_PLAYER").position.x
	if redPoint >= self.position.x:
		redPoint = redPoint - 70
		bullmotion.x = 600
		emit_signal("bullREVISION_L")
		bullLeft = false
	else:
		redPoint = redPoint + 70
		bullmotion.x = -600
		bullLeft = true
	canBull = true

func _on_bull_startTimer_L_timeout():
	redPoint = self.get_parent().get_node("Martin_PLAYER").position.x
	if redPoint >= self.position.x:
		redPoint = redPoint - 70
		bullmotion.x = 600
		bullLeft = false
	else:
		redPoint = redPoint + 70
		bullmotion.x = -600
		emit_signal("bullREVISION")
		bullLeft = true
	canBull = true

func _on_bull_cooldown_timeout():
	emit_signal("decisionTIMER")

func _on_decisionTimer_timeout():
	pickMove()

func _on_bull_cooldown_L_timeout():
	emit_signal("decisionTIMER")


func _on_upDown_JUMP_timeout():
	motion.y = -500
	motion.x = 0
	canMove = true

func _on_JUMP_constant_timeout():
	motion.y = 0
	canMove = false
	emit_signal("startJake")


func _on_Ethan_BOSS_HANG_returnBOSS():
	motion.y = 500
	motion.x = 0
	canMove = true

func _on_return_JUMP_timeout():
	motion.y = 0
	canMove = false

func _on_JUMP_open_timeout():
	self.position.y = 384
	emit_signal("decisionTIMER")


func _on_damageTimer_timeout():
	self.modulate = Color(1, 1, 1)


func _on_Ethan_BOSS_HITBOX_AREA_stage2trigger():
	triggerStage2 = true

func _on_stage2_timeout():
	triggerStage2 = false
	stage = 2
	emit_signal("decisionTIMER")


func _on_Jeep_intro_timeout():
	motion.x = -400
	canMove = true

func _on_Jeep_run_timeout():
	canMove = false
	motion.x = 0

func _on_Jeep_Randomizer_resetJeep():
	motion.x = 400
	canMove = true

func _on_Jeep_outro_timeout():
	canMove = false
	motion.x = 0
	emit_signal("decisionTIMER")


func _on_Ethan_BOSS_HITBOX_AREA_stage3trigger():
	triggerStage3 = true

func _on_stage3_timeout():
	triggerStage3 = false
	stage = 3
	emit_signal("decisionTIMER")


func _on_tornadoWarmup_timeout():
	motion.y = -500
	motion.x = 0
	canMove = true

func _on_tornadoOffscreen_timeout():
	motion.y = 0
	canMove = false


func _on_Tornado_Randomizer_resetTornado():
	motion.y = 500
	motion.x = 0
	canMove = true

func _on_tornadoCooldown_timeout():
	motion.y = 0
	canMove = false

func _on_tornadoOnscreen_timeout():
	self.position.y = 384
	emit_signal("decisionTIMER")


func _on_Ethan_BOSS_HITBOX_AREA_deathtrigger():
	stage = 4
