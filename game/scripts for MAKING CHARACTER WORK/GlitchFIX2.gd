extends Node


var working = false


func _process(delta):
	if working == true:
		if(self.get_parent().get_node("Gangsta-Jake_HITBOX_NEUTRAL").disabled == true) and(self.get_parent().get_node("Gangsta-Jake_HITBOX_WALK").disabled == true) and(self.get_parent().get_node("Gangsta-Jake_HITBOX_CUH").disabled == true) and(self.get_parent().get_node("Gangsta-Jake_HITBOX_STUN").disabled == true):
			if(self.get_parent().get_node("Gangsta-Jake_HITBOX_NEUTRAL_L").disabled == true) and(self.get_parent().get_node("Gangsta-Jake_HITBOX_WALK_L").disabled == true) and(self.get_parent().get_node("Gangsta-Jake_HITBOX_CUH_L").disabled == true) and(self.get_parent().get_node("Gangsta-Jake_HITBOX_STUN_L").disabled == true):
				self.get_parent().get_node("Gangsta-Jake_HITBOX_NEUTRAL").disabled = false
				self.get_parent().get_node("Gangsta-Jake_HITBOX_NEUTRAL").visible = true



func _on_GangstaJake_ENEMY_trigger_Cuh():
	working = false


func _on_GangstaJake_ENEMY_trigger_Cuh_L():
	working = false


func _on_Cuh_Kick_GangstaJake_L_timeout():
	working = true


func _on_Cuh_Kick_GangstaJake_timeout():
	working = true
