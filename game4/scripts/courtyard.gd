extends Node2D
## PLACEHOLDER for chapter 1: everyone wakes up in the courtyard of a nuked GSSM, dressed as
## adventurers. You wake up as whoever you picked on the character select (Joseph, Sanjeev or
## Ben); the other two are standing around. Walk up to one and press U to talk.
## The real art and story come from Martin's D&D campaign.

@export var level_width := 2400.0
@export var ground_y := 536.0
@export var player_start_x := 420.0
## Where the other two stand.
@export var friend_spots: Array[float] = [190.0, 660.0]
## How close you have to be to talk to someone.
@export var talk_distance := 110.0

const TALK_BOX := preload("res://scripts/ui/talk_box.gd")
## Voice blip pitch per character.
const VOICE_PITCH := {"joseph": 0.75, "sanjeev": 0.85, "ben": 0.65}

var player: PartyMember
var friends: Array[PartyMember] = []
var _near: PartyMember = null
var _talking := false
var _prompt: Label
var _talk_box: CanvasLayer

@onready var camera: Camera2D = $Camera
@onready var caption: Label = $UI/Caption
@onready var party: Node2D = $Party


func _ready() -> void:
	Game.set_chapter("courtyard")
	var me: String = Game.player_character if Game.PARTY.has(Game.player_character) else Game.PARTY[0]
	var spot := 0
	for id: String in Game.PARTY:
		var m := PartyMember.new()
		m.id = id
		m.name = id.capitalize()
		if id == me:
			m.position = Vector2(player_start_x, ground_y)
			m.min_x = 60.0
			m.max_x = level_width - 60.0
			player = m
		else:
			m.position = Vector2(friend_spots[spot], ground_y)
			spot += 1
			friends.append(m)
		party.add_child(m)
	for f in friends:
		f.face_towards(player.position.x)
	party.move_child(player, -1)  # player drawn in front

	_prompt = Label.new()
	_prompt.text = "U"
	_prompt.size = Vector2(40, 24)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 16)
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 8)
	_prompt.visible = false
	add_child(_prompt)
	_talk_box = TALK_BOX.new()
	add_child(_talk_box)

	camera.position = Vector2(player.position.x, 300.0)
	camera.reset_smoothing()
	player.lie_down()
	caption.modulate.a = 0.0
	Game.fade_to(0.0, 2.0)
	Game.log_beat("courtyard: woke up as " + me)
	await get_tree().create_timer(0.8).timeout
	create_tween().tween_property(caption, "modulate:a", 1.0, 1.0)
	await get_tree().create_timer(2.2).timeout
	await player.get_up()
	player.controllable = true


func _process(delta: float) -> void:
	camera.position.x = lerpf(camera.position.x, player.position.x, 1.0 - exp(-6.0 * delta))
	_near = null
	if player.controllable and not _talking:
		var best := talk_distance
		for f in friends:
			var d := absf(f.position.x - player.position.x)
			if d <= best:
				best = d
				_near = f
	_prompt.visible = _near != null
	if _near:
		_prompt.position = _near.position + Vector2(-20, -PartyMember.screen_height(_near.id) - 36 + sin(Time.get_ticks_msec() / 150.0) * 3.0)


func _unhandled_input(event: InputEvent) -> void:
	if _near and not _talking and event.is_action_pressed(&"interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_talk_to(_near)


func _talk_to(friend: PartyMember) -> void:
	_talking = true
	player.controllable = false
	player.face_towards(friend.position.x)
	friend.face_towards(player.position.x)
	var info: Dictionary = Game.PARTY_INFO[friend.id]
	Game.log_beat("courtyard: %s says \"%s\"" % [info["name"], info["line"]])
	await _talk_box.say(info["name"], info["color"], info["line"], VOICE_PITCH.get(friend.id, 0.8), friend.id)
	player.controllable = true
	_talking = false
