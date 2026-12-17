extends AudioStreamPlayer


func _ready():
	self.play()


func _on_twitchTimer_timeout():
	self.stop()
