extends Timer


func _on_Ethan_BOSS_attackBull():
	start(0.1)


func _on_bull_PRE_timeout():
	stop()
