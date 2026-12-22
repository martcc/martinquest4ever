extends Area2D

signal damageTimer
var randomPull

var health = 100

var hitBefore = false

var time2kill = 0
var pointsAdeath = 100
var diversityBonus = 10
signal rewardPoints

var lastMoveHit = "nothing"
var fastestTime = 10
var midTime = 15

signal startKNOCKBACK
var canKnockback = true

signal STOPTIMER
signal DEATHANIMATION

signal STARTTIMER
signal peaceIn

var alreadyDead = false

func Resurect():
	emit_signal("STARTTIMER")
	
	self.get_parent().visible = true
	time2kill = 0
	
	self.get_parent().get_node("Cuh_Kick_HITBOX_AREA").dead = false
	self.get_parent().get_node("Cuh_Kick_HITBOX_AREA_L").dead = false
	self.get_parent().get_node("Gangsta-Jake_ANIMATION").dead = false
	self.get_parent().get_node("Gangsta-Jake_ANIMATION_L").dead = false
	
	
	self.get_parent().canKnock = false
	self.get_parent().decisionLockout = false
	self.get_parent().attackLockout = false
	
	self.monitorable = true
	self.monitoring = true
	self.get_parent().objective = "nothing"
	
	alreadyDead = false
	
	health = 50
	lastMoveHit = "nothing"
	if self.get_parent() == self.get_parent().get_parent().get_node("Gangsta-Jake_ENEMY"):
		self.get_parent().position.x = 1710
		self.get_node("GlitchFIX2").working = true
	else:
		self.get_parent().position.x = 2870
		self.get_node("GlitchFIX").working = true


var sendpointsAdeath = 0

func Die():
	emit_signal("DEATHANIMATION")
	emit_signal("STOPTIMER")
	self.get_parent().objective = "nothing"
	self.get_parent().get_node("Cuh_Kick_HITBOX_AREA").dead = true
	self.get_parent().get_node("Cuh_Kick_HITBOX_AREA_L").dead = true
	self.get_parent().get_node("Gangsta-Jake_ANIMATION").dead = true
	self.get_parent().get_node("Gangsta-Jake_ANIMATION_L").dead = true
	self.monitorable = false
	self.monitoring = false
	
	
	if time2kill <= fastestTime:
		sendpointsAdeath = pointsAdeath * 1.5
	elif time2kill <= midTime:
		sendpointsAdeath = pointsAdeath * 1.25
	else:
		sendpointsAdeath = pointsAdeath
	
	
	if pointsAdeath > 0:
		sendpointsAdeath = sendpointsAdeath +(health * -1)
		sendpointsAdeath = sendpointsAdeath + diversityPoints
	
	emit_signal("rewardPoints", int(sendpointsAdeath))
	
	if pointsAdeath > 0:
		print("HP reduced")
		pointsAdeath = pointsAdeath - 10
		
		
	if pointsAdeath >= 0 and pointsAdeath <= 90:
		if self.get_parent() == self.get_parent().get_parent().get_node("Gangsta-Jake_ENEMY"):
			emit_signal("peaceIn", 1)
		else:
			emit_signal("peaceIn", 2)
	
	sendpointsAdeath = 0

func _process(delta):
	if hitBefore == true:
		time2kill = time2kill + delta


var diversityPoints = 0

func PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft):
	
	self.get_parent().modulate = Color(0.6, 0.3, 0.3)
	emit_signal("damageTimer")
	

	
	health = health - damage
	if health <= 0:
		if alreadyDead == false:
			alreadyDead = true
			Die()
	
	
	
	emit_signal("startKNOCKBACK", facingLeft, knockbackDistance, stunTime)
	
	
	
	
	if hitBefore == false:
		hitBefore = true


	if lastMoveHit != attackName and lastMoveHit != "nothing":
		if pointsAdeath > 0:
			diversityPoints = diversityPoints + diversityBonus
	lastMoveHit = attackName
	


func _on_GangstaJake_ENEMY_trigger_Cuh():
	canKnockback = false

func _on_Cuh_Kick_GangstaJake_timeout():
	canKnockback = true


func _on_DecisionTimer_GangstaJake_timeout():
	pass
