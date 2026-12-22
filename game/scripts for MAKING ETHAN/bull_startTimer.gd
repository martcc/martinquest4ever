extends Timer


func _on_Ethan_BOSS_startBull():
	start(2)


func _on_bull_startTimer_timeout():
	stop()
