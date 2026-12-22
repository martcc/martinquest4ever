extends Timer


var activated = false
var time = 0


func _process(delta):
	if activated == true:
		time = time + delta
		self.get_parent().volume_db = -22 -(5 * time)
		
		if time > 2:
			self.get_parent().stop()
			activated = false
			time = 0


func _on_Martin_HITBOX_DEATH():
	self.get_parent().stop()
