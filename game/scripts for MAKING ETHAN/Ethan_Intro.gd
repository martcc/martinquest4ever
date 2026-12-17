extends Node

var intervals = 0
var moving = true

signal Intro_Timer

func MOVE1():
	get_parent().motion.x = -50
	get_parent().get_node("Ethan_ANIMATION").play("walk")
	emit_signal("Intro_Timer")
	intervals = intervals + 1

func _on_Intro_TIMER_timeout():
	if intervals < 3:
		if moving == true:
			get_parent().motion.x = 0
			get_parent().get_node("Ethan_ANIMATION").play("intro")
			moving = false
			intervals = intervals + 1
			self.get_parent().get_parent().get_node("Camera_GANGSTAFIGHT/rumbleIntro_SOUND").stop()
			
		elif moving == false:
			get_parent().get_node("Ethan_ANIMATION").play("idle")
			moving = true
			intervals = intervals + 1
			get_parent().get_node("Ethan_Intro/Intro_TIMER").stop()
			self.get_parent().get_parent().get_node("UI_Layer").get_node("Gangsta_Ethan_Health").play("149")
			self.get_parent().get_parent().get_node("UI_Layer").get_node("Gangsta_Ethan_Background").play("background")
			self.get_parent().get_parent().get_node("UI_Layer").get_node("Gangsta_Ethan_Portrait").play("portrait")
			self.get_parent().get_parent().get_node("Martin_PLAYER").CANMOVE()
			self.get_parent().get_parent().get_node("Martin_PLAYER").get_node("Martin_HITBOX").knockbackResistance = 0
			self.get_parent().get_parent().get_node("Ethan_SOUND").play()
			
			
			self.get_parent().get_node("Ethan_BOSS_HITBOX_AREA/Ethan_BOSS_HITBOX_NEUTRAL").activate()
			
			self.get_parent().pickMove()
