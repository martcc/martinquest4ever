extends Node

var Score = 0

var One
var Ten
var Hundred
var Thousand
var TenThousand
var HundredThousand
var Million
var TenMillion
var HundredMillion

signal updateOne
signal updateTen
signal updateHundred
signal updateThousand
signal updateTenThousand
signal updateHundredThousand
signal updateMillion
signal updateTenMillion
signal updateHundredMillion

func sortPoints(points):
	Score = Score + points
	points = Score
	One = points % 10
	emit_signal("updateOne", One)
	if points >= 10:
		Ten =(points % 100 - points % 10) / 10
		emit_signal("updateTen", Ten)
	if points >= 100:
		Hundred =(points % 1000 - points % 100) / 100
		emit_signal("updateHundred", Hundred)
	if points >= 1000:
		Thousand =(points % 10000 - points % 1000) / 1000
		emit_signal("updateThousand", Thousand)
	if points >= 10000:
		TenThousand =(points % 100000 - points % 10000) / 10000
		emit_signal("updateTenThousand", TenThousand)
	if points >= 100000:
		HundredThousand =(points % 1000000 - points % 100000) / 100000
		emit_signal("updateHundredThousand", HundredThousand)
	if points >= 1000000:
		Million =(points % 10000000 - points % 1000000) / 1000000
		emit_signal("updateMillion", Million)
	if points >= 10000000:
		TenMillion =(points % 100000000 - points % 10000000) / 10000000
		emit_signal("updateTenMillion", TenMillion)
	if points >= 100000000:
		HundredMillion =(points % 1000000000 - points % 100000000) / 100000000
		emit_signal("updateHundredMillion", HundredMillion)

func _on_Dummy_GIVE_POINTS(points):
	sortPoints(points)


func _on_GangstaJake_HITBOX_rewardPoints(points):
	sortPoints(points)
