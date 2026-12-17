extends KinematicBody2D


var deadZone = 0.2
var speedMultiplier = 2
var motion = Vector2()
var knockbackMotion = Vector2()
var dashMotion = Vector2()
signal dashTimer
signal animate_MOTION(motion)
signal animate_MOTION_L(motion)
signal coordinates_launch(x, y)

var xAxis = 0
var yAxis = 0

signal animate_crouching
signal stop_animate_crouching
signal animate_crouching_L
signal stop_animate_crouching_L

signal animate_neutral_a
signal animate_crouch_a
signal animate_u_a
signal animate_neutral_a_L
signal animate_crouch_a_L
signal animate_u_a_L

signal animate_neutral_b
signal animate_crouch_b
signal animate_u_b
signal animate_crouch_b_L
signal animate_u_b_L

signal doingMove
signal doneMove

var canMove = true
var canKnock = false
var canDash = false
var ableDash = true
var crouching = false
var facingLeft = false

var canU = false
var canU_L = false

var mana = 5


func _ready():
	randomize()


var CANTMOVE = false

func CANTMOVE():
	CANTMOVE = true
	canMove = false
	canDash = false
	canKnock = false

func CANMOVE():
	CANTMOVE = false
	canMove = true


func _physics_process(_delta):
	if canKnock == true:
		move_and_slide(knockbackMotion)
	elif canDash == true:
		move_and_slide(dashMotion)
	elif canMove == true:
		
		if Input.get_connected_joypads().size() > 0:
			
			xAxis = Input.get_joy_axis(0, JOY_AXIS_0)
			if abs(xAxis) > deadZone:
				if xAxis < 0:
					facingLeft = true
					motion.x = -100 *(speedMultiplier * abs(xAxis))
				if xAxis > 0:
					facingLeft = false
					motion.x = 100 *(speedMultiplier * abs(xAxis))
			else:
				motion.x = 0
				
			yAxis = Input.get_joy_axis(0, JOY_AXIS_1)
			if abs(yAxis) < deadZone:
				yAxis = 0
		
		
		if Input.is_action_pressed("Left"):
			facingLeft = true
			motion.x = -100 *(speedMultiplier * 1)
		if Input.is_action_pressed("Right"):
			facingLeft = false
			motion.x = 100 *(speedMultiplier * 1)
		
		var temp_x = motion.x
		if crouching == true:
			motion.x = 0
		move_and_slide(motion)
		
		if facingLeft == false:
			emit_signal("animate_MOTION", motion)
		if facingLeft == true:
			emit_signal("animate_MOTION_L", motion)
		
		motion.x = temp_x
		var y
		var x
		
		if yAxis < 0:
			y = 1
		elif yAxis > 0:
			y = -1
		else:
			y = 0
		
		if motion.x < 0:
			x = -1
		elif motion.x > 0:
			x = 1
		else:
			x = 0
		
		
		emit_signal("coordinates_launch", x, y)
		
		motion.x = 0
		motion.y = 0
	
	
	
	
	
	
	
	
	
	
	
	
		
		if y == -1:
			crouching = true
			if facingLeft == false:
				emit_signal("animate_crouching")
			if facingLeft == true:
				emit_signal("animate_crouching_L")
		if y != -1 and crouching == true:
			crouching = false
			if facingLeft == false:
				emit_signal("stop_animate_crouching")
			if facingLeft == true:
				emit_signal("stop_animate_crouching_L")
		
		if Input.is_action_pressed("Down"):
			crouching = true
			if facingLeft == false:
				emit_signal("animate_crouching")
			if facingLeft == true:
				emit_signal("animate_crouching_L")
			
		
		
		
		
		canDash = false
		canKnock = false
		if Input.is_action_just_pressed("A"):
			if canU == true:
				canMove = false
				emit_signal("animate_u_a")
				facingLeft = false
			elif canU_L == true:
				canMove = false
				emit_signal("animate_u_a_L")
				facingLeft = true
			elif crouching == true:
				canMove = false
				if facingLeft == false:
					emit_signal("animate_crouch_a")
				if facingLeft == true:
					emit_signal("animate_crouch_a_L")
			elif crouching == false:
				canMove = false
				if facingLeft == false:
					emit_signal("animate_neutral_a")
				if facingLeft == true:
					emit_signal("animate_neutral_a_L")
		
		
		elif Input.is_action_just_pressed("B") and mana > 0:
			canDash = false
			canKnock = false
			mana = mana - 1
			if canU == true:
				if mana != 0:
					mana = mana - 1
					canMove = false
					emit_signal("animate_u_b")
					facingLeft = false
					emit_signal("doingMove")
				else:
					mana = mana + 1
			elif canU_L == true:
				if mana != 0:
					mana = mana - 1
					canMove = false
					emit_signal("animate_u_b_L")
					facingLeft = true
					emit_signal("doingMove")
				else:
					mana = mana + 1
			elif crouching == true:
				canMove = false
				if facingLeft == false:
					emit_signal("animate_crouch_b")
				if facingLeft == true:
					emit_signal("animate_crouch_b_L")
			elif crouching == false:
				mana = mana + 1
				emit_signal("animate_neutral_b", facingLeft)
				
				
		elif Input.is_action_just_pressed("POWER") and ableDash == true:
			canMove = false
			canDash = true
			ableDash = false
			canKnock = false
			if facingLeft == false:
				dashMotion.x = 400
			elif facingLeft == true:
				dashMotion.x = -400
			emit_signal("dashTimer")
	
	


func _on_u_COMBO_press_canU():
	canU = true
	
func _on_u_COMBO_press_cantU():
	canU = false



func _on_neutral_A_timeout():
	if inStun == false:
		canMove = true

func _on_crouch_A_timeout():
	if inStun == false:
		canMove = true

func _on_u_A_timeout():
	if inStun == false:
		canMove = true

func _on_crouch_B_timeout():
	if inStun == false:
		canMove = true

func _on_neutral_A_L_timeout():
	if inStun == false:
		canMove = true

func _on_crouch_A_L_timeout():
	if inStun == false:
		canMove = true


func _on_u_COMBO_press_L_canU_L():
	canU_L = true

func _on_u_COMBO_press_L_timeout():
	canU_L = false



func _on_u_A_L_timeout():
	if inStun == false:
		canMove = true

func _on_crouch_B_L_timeout():
	if inStun == false:
		canMove = true

func _on_Martin_Cast_Fireball_CAST_FIREBALL():
	canMove = false

func _on_Martin_Cast_Fireball_CAST_FIREBALL_L():
	canMove = false

func _on_Martin_Cast_Fireball_CAST_FIREBALL2():
	canMove = false

func _on_Martin_Cast_Fireball_CAST_FIREBALL2_L():
	canMove = false

func _on_neutral_B_timeout():
	if inStun == false:
		canMove = true

func _on_neutral_B2_timeout():
	if inStun == false:
		canMove = true

func _on_neutral_B_L_timeout():
	if inStun == false:
		canMove = true

func _on_neutral_B2_L_timeout():
	if inStun == false:
		canMove = true

func _on_u_B_timeout():
	if inStun == false:
		canMove = true
	emit_signal("doneMove")

func _on_u_B_L_timeout():
	if inStun == false:
		canMove = true
	emit_signal("doneMove")



func _on_Martin_Cast_Fireball_reduceMana():
	mana = mana - 1

func _on_Mana_RegenerationTimer_timeout():
	if mana < 5:
		mana = mana + 1



var stunTimeKnock
var facingLeftKnock
var inStun = false


func _on_Martin_HITBOX_startKNOCKBACK(facingLeft, knockbackDistance, STUNtime):
	canMove = false
	canKnock = true
	if facingLeft == true:
		knockbackMotion.x =(-100) * knockbackDistance
	if facingLeft == false:
		knockbackMotion.x =(100) * knockbackDistance
	stunTimeKnock = STUNtime
	facingLeftKnock = facingLeft



signal stunTimer_Knock
signal stun
signal stun_L

func _on_Martin_Knockback_Timer_timeout():
	if inStun == false:
		canMove = true
	canKnock = false
	knockbackMotion.x = 0
	if stunTimeKnock > 0 and inStun == false:
		self.get_node("Martin_ANIMATION").moving = false
		self.get_node("Martin_ANIMATION_L").moving = false
		inStun = true
		canMove = false
		if facingLeftKnock == true:
			emit_signal("stun")
		elif facingLeftKnock == false:
			emit_signal("stun_L")
		emit_signal("stunTimer_Knock", stunTimeKnock)


func _on_Martin_dashTimer_timeout():
	if CANTMOVE == false:
		if inStun == false:
			canMove = true
		canKnock = false
		canDash = false


func _on_Martin_dashTimer_COOLDOWN_timeout():
	ableDash = true


func _on_Stun_Timer_timeout():
	if CANTMOVE == false:
			canMove = true
			inStun = false


func _on_Martin_HITBOX_DEATH():
	CANTMOVE()
	self.get_node("Martin_ANIMATION").BOSSLOCKOUT()



func _on_u_COMBO_press_WASD_canU():
	canU = true

func _on_u_COMBO_press_WASD_cantU():
	canU = false




func _on_u_COMBO_press_WASD_L_canU_L():
	canU_L = true

func _on_u_COMBO_press_WASD_L_cantU_L():
	canU_L = false



func _on_u_COMBO_press_L_canU():
	canU_L = true

func _on_u_COMBO_press_L_cantU():
	canU_L = false

