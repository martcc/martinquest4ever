extends CollisionPolygon2D


func activate():
	self.visible = true
	self.disabled = false

func deactivate():
	self.visible = false
	self.disabled = true
