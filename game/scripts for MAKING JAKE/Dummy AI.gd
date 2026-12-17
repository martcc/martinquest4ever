extends Node

var randomPull

var facingLeft
signal facingLeft
signal facingRight

signal movement_timer
var approach = 40
var still = 40
var disengage = 20

signal APPROACH
signal STILL
signal DISENGAGE

var activeAttack

func pickAttack():
	randomPull = randi() % 101
	
	if randomPull <= 100:
		activeAttack = "dummyPunch"

func pickMovement():
	pass

func _ready():
	pickAttack()
	pickMovement()
	emit_signal("movement_timer")


func _process(_delta):
	
	var locationPlayer = self.get_parent().get_parent().get_node("Martin_PLAYER").position.x
	var locationSelf = self.get_parent().position.x
	
	if locationPlayer + 200 <= locationSelf:
		facingLeft = true
		emit_signal("facingLeft")
	elif locationPlayer + 200 > locationSelf:
		facingLeft = false
		emit_signal("facingRight")


func _on_Dummy_Movement_Timer_timeout():
	pickMovement()
