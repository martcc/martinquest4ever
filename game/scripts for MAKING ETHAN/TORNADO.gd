extends Node


signal shadow1
signal shadow2
signal shadow3
signal shadow4

var shadow = 0

func shadow1():
	print(1)
	shadow = 1
	self.get_node("shadow2").visible = true
	self.get_node("shadow3").visible = true
	self.get_node("shadow4").visible = true
	
	self.get_node("tornado2").goDown()
	self.get_node("tornado3").goDown()
	self.get_node("tornado4").goDown()
	
	emit_signal("shadow1")
func shadow2():
	print(2)
	shadow = 2
	self.get_node("shadow1").visible = true
	self.get_node("shadow3").visible = true
	self.get_node("shadow4").visible = true
	
	self.get_node("tornado1").goDown()
	self.get_node("tornado3").goDown()
	self.get_node("tornado4").goDown()
	
	emit_signal("shadow2")
func shadow3():
	print(3)
	shadow = 3
	self.get_node("shadow1").visible = true
	self.get_node("shadow2").visible = true
	self.get_node("shadow4").visible = true
	
	self.get_node("tornado1").goDown()
	self.get_node("tornado2").goDown()
	self.get_node("tornado4").goDown()
	
	emit_signal("shadow3")
func shadow4():
	print(4)
	shadow = 4
	self.get_node("shadow1").visible = true
	self.get_node("shadow2").visible = true
	self.get_node("shadow3").visible = true
	
	self.get_node("tornado1").goDown()
	self.get_node("tornado2").goDown()
	self.get_node("tornado3").goDown()
	
	emit_signal("shadow4")


func _on_Tornado_Randomizer_shadow1():
	shadow1()


func _on_Tornado_Randomizer_shadow2():
	shadow2()


func _on_Tornado_Randomizer_shadow3():
	shadow3()


func _on_Tornado_Randomizer_shadow4():
	shadow4()


signal pushCounter
var Done1 = false
var Done2 = false
var Done3 = false
var Done4 = false


func checkReq():
	print("SHADOW:")
	print(shadow)
	if shadow == 1:
		print("entered1")
		if Done2 == true and Done3 == true and Done4 == true:
			Done2 = false
			Done3 = false
			Done4 = false
			shadow = 0
			emit_signal("pushCounter")
	elif shadow == 2:
		print("entered2")
		if Done1 == true and Done3 == true and Done4 == true:
			Done1 = false
			Done3 = false
			Done4 = false
			shadow = 0
			emit_signal("pushCounter")
	elif shadow == 3:
		print("entered3")
		if Done1 == true and Done2 == true and Done4 == true:
			Done1 = false
			Done2 = false
			Done4 = false
			shadow = 0
			emit_signal("pushCounter")
	elif shadow == 4:
		print("entered4")
		if Done1 == true and Done2 == true and Done3 == true:
			Done1 = false
			Done2 = false
			Done3 = false
			shadow = 0
			emit_signal("pushCounter")


func _on_tornado1_resetTornado():
	Done1 = true
	checkReq()

func _on_tornado2_resetTornado():
	Done2 = true
	checkReq()

func _on_tornado3_resetTornado():
	Done3 = true
	checkReq()

func _on_tornado4_resetTornado():
	Done4 = true
	checkReq()


func _on_TORNADO_pushCounter():
	self.get_node("tornado1/tornado1_HITBOX_AREA").arrayClearing()
	self.get_node("tornado2/tornado2_HITBOX_AREA").arrayClearing()
	self.get_node("tornado3/tornado3_HITBOX_AREA").arrayClearing()
	self.get_node("tornado4/tornado4_HITBOX_AREA").arrayClearing()
