extends Timer


func _on_Ethan_BOSS_decisionTIMER():
	start(2)


func _on_decisionTimer_timeout():
	stop()
