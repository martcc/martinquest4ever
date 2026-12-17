extends Timer


signal send2Start


func _ready():
	start(22.3)


func _on_toStart_timeout():
	stop()
	self.get_parent().get_node("toAgain").alreadyPressed = true
	self.get_parent().get_node("gameover_Counter").visible = false
	self.get_parent().get_node("gameover_Martin").visible = false
	self.get_parent().get_node("gameover_Continue").visible = false
	emit_signal("send2Start")
