extends CollisionShape2D

signal finalON

var missed = true
var missedCounter = 0

func _on_u_B_start_L_timeout():
	set_disabled(false)
	self.visible = true


func _on_u_B_mid_L_timeout():
	if missed == true:
		set_disabled(true)
		self.visible = false
		emit_signal("finalON")


func _on_u_B_HITBOX_AREA_L_final_START():
	set_disabled(true)
	self.visible = false
	emit_signal("finalON")


func _on_u_B_HITBOX_AREA_L_CONNECTED():
	missedCounter = missedCounter + 1
	if missedCounter == 7:
		missed = false


func _on_u_B_L_timeout():
	missed = true
	missedCounter = 0
