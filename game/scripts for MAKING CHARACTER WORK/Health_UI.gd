extends AnimatedSprite


func _process(_delta):
	self.position.x = get_parent().position.x
