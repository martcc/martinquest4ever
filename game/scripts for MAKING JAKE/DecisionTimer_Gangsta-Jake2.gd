extends Timer


func _on_Martin_CAMERA_Jake2_READY():
	start(0.25)
	self.get_parent().get_node("Gangsta-Jake_HITBOX").monitoring = true
	self.get_parent().get_node("Gangsta-Jake_HITBOX").monitorable = true
	self.get_parent().get_node("Gangsta-Jake_HITBOX").monitoring = true
	self.get_parent().get_node("Gangsta-Jake_HITBOX").monitorable = true
	self.get_parent().visible = true


func _on_GangstaJake_HITBOX_STOPTIMER():
	stop()
	self.get_parent().motion.x = 0
	self.get_parent().get_node("Gangsta-Jake_HITBOX").monitoring = false
	self.get_parent().get_node("Gangsta-Jake_HITBOX").monitorable = false
	self.get_parent().get_node("Cuh_Kick_HITBOX_AREA").monitoring = false
	self.get_parent().get_node("Cuh_Kick_HITBOX_AREA_L").monitoring = false

func _on_DecisionTimer_GangstaJake2_timeout():
	stop()
	start(1)


func _on_GangstaJake_HITBOX_STARTTIMER():
	start(1)
	self.get_parent().get_node("Gangsta-Jake_HITBOX").monitoring = true
	self.get_parent().get_node("Gangsta-Jake_HITBOX").monitorable = true
	self.get_parent().get_node("Cuh_Kick_HITBOX_AREA").monitoring = true
	self.get_parent().get_node("Cuh_Kick_HITBOX_AREA_L").monitoring = true
