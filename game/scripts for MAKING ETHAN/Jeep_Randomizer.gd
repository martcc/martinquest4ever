extends Node


var randomPull


signal Jeep_L
signal Jeep
var times = 0

signal resetJeep

func pickJeep():
	if times < 5:
		randomPull = randi() % 100
		
		if randomPull <= 49:
			emit_signal("Jeep_L")
		else:
			emit_signal("Jeep")
		times = times + 1
	else:
		emit_signal("resetJeep")
		times = 0


func _on_Jeep_run_timeout():
	pickJeep()

func _on_Ethans_Jeep_L_resetJeep():
	pickJeep()

func _on_Ethans_Jeep_resetJeep():
	pickJeep()
