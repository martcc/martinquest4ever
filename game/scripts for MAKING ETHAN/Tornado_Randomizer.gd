extends Node

var randomPull


signal shadow1
signal shadow2
signal shadow3
signal shadow4

var times = 0

signal resetTornado

func pickSafe():
	if times < 3:
		randomPull = randi() % 100
		
		if randomPull <= 24:
			emit_signal("shadow1")
		elif randomPull <= 49:
			emit_signal("shadow2")
		elif randomPull <= 74:
			emit_signal("shadow3")
		else:
			emit_signal("shadow4")
		times = times + 1
	else:
		emit_signal("resetTornado")
		times = 0


func _on_tornadoOffscreen_timeout():
	pickSafe()


func _on_TORNADO_pushCounter():
	print("PUSHED")
	pickSafe()
