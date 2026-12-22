extends Timer


func _on_Ethan_BOSS_startBull_L():
	start(2)


func _on_bull_startTimer_L_timeout():
	stop()
