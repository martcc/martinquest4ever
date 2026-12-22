extends Timer


func _ready():
	start(2)


func _on_introTimer_timeout():
	stop()
