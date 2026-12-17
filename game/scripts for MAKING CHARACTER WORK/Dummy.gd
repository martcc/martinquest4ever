extends Area2D

signal startTIMER

var health = 2000
signal uponDEATH

signal GIVE_POINTS
var pointsAdeath = 150
var lastMoveHit = "nothing"
var diversityBonus = 10

var knockbackResistance = 20
signal startKNOCKBACK

var stunned = false
var stunResistance = 40
var uStunResistance = 80
signal startSTUN
signal uSTUN
signal uSTUN_L

var hitBefore = false
var time2kill = 0

var fastestTime = 6
var midTime = 10

var randomPull


func _process(delta):
	if hitBefore == true:
		time2kill = time2kill + delta
		

func Die():
	emit_signal("uponDEATH")
	self.visible = false
	
	hitBefore = false
	
	
	if time2kill <= fastestTime:
		pointsAdeath = pointsAdeath * 1.5
	elif time2kill <= midTime:
		pointsAdeath = pointsAdeath * 1.25
	
	
	emit_signal("GIVE_POINTS", int(pointsAdeath))

func PassDamage(attackName, damage, knockbackDistance, stunTime, facingLeft):
	
	self.modulate = Color(0.6, 0.3, 0.3)
	emit_signal("startTIMER")
	
	
	randomPull = randi() % 101
	
	
	health = health - damage
	if health <= 0:
		Die()
	
	
	
	if randomPull > knockbackResistance:
		emit_signal("startKNOCKBACK", facingLeft, knockbackDistance)
	
	
	
	if randomPull > stunResistance and stunned == false:
		stunned = true
		if randomPull > uStunResistance:
			if facingLeft == false:
				emit_signal("uSTUN")
			if facingLeft == true:
				emit_signal("uSTUN_L")
		else:
			emit_signal("startSTUN", stunTime)
	
	
	
	if hitBefore == false:
		hitBefore = true


	if lastMoveHit != attackName and lastMoveHit != "nothing":
		pointsAdeath = pointsAdeath + diversityBonus
	lastMoveHit = attackName
	
	
	


func _on_HIT_TIME_timeout():
	self.modulate = Color(1, 1, 1)


func _on_stun_time_timeout():
	stunned = false

func _on_DUMMY_knockdown_time_timeout():
	stunned = false
