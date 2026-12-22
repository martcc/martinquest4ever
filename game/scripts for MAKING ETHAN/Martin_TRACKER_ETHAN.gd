extends Node


func _process(delta):
	if self.get_parent().position.x >= self.get_parent().get_parent().get_node("Martin_PLAYER").position.x:
		self.get_parent().enemyLeft = false
	else:
		self.get_parent().enemyLeft = true
