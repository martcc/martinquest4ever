extends Timer

var regenerationTime = 15

func _ready():
	start(regenerationTime)

func _on_Mana_RegenerationTimer_timeout():
	stop()
	start(regenerationTime)
