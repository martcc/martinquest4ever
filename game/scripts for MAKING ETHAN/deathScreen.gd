extends AnimatedSprite


func _on_Martin_HITBOX_DEATH():
	play("active")
	self.get_node("death_SOUND").play()
	self.get_parent().get_node("UI_Layer").hide()
