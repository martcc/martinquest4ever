class_name GameOverScreen
extends Control
## The game over screen, copied from the high school game: "CONTINUE?" at the top, the beaten-up
## party on the left, the LED countdown on the right (10 to 0) and the phone call playing over it.
## Any button continues from the last room the player entered (the checkpoint); reaching 0 goes
## back to the main menu. Battle sets GameOverScreen.party to who was in the fight before it opens.

const DIR := "res://assets/gameover/"
const PORTRAITS := "res://assets/party/portraits/"
## The high school game's countdown speed.
const FPS := 6.3

## Who lost the fight: their beaten-up portraits are shown.
static var party: Array = ["joseph", "sanjeev", "ben"]

var _frames: Array[Texture2D] = []
var _frame := 0
var _t := 0.0
var _counting := true
var _done := false
var _counter: TextureRect
var _phone: AudioStreamPlayer
var _shown: Array[Control] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# The lost fight never happened: the save goes back to the moment the room was entered, so
	# both CONTINUE and the main menu's Continue start from there.
	if not Game.restore_checkpoint():
		Game.log_beat("game over: no checkpoint yet, keeping the save as it is")
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var cont := TextureRect.new()
	cont.texture = load(DIR + "continue.png")
	cont.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cont.position = Vector2(168, 40) - cont.texture.get_size() / 2.0
	add_child(cont)
	_shown.append(cont)
	_add_portraits()
	_counter = TextureRect.new()
	_counter.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_counter.stretch_mode = TextureRect.STRETCH_SCALE
	_counter.size = Vector2(350, 408) * 0.809
	_counter.position = Vector2(784, 304) - _counter.size / 2.0
	add_child(_counter)
	_shown.append(_counter)
	_build_countdown()
	_counter.texture = _frames[0]
	_phone = AudioStreamPlayer.new()
	_phone.stream = load(DIR + "phone_call.mp3")
	_phone.volume_db = 0.0   # the file is levelled so the voice sits up with the rest of the game
	add_child(_phone)
	_phone.play()
	Game.log_beat("game over: %s" % ", ".join(party))


## The party side by side where the high school game had Martin's bloody nose.
func _add_portraits() -> void:
	var n := maxi(party.size(), 1)
	var size := 180.0 if n >= 3 else 240.0
	var gap := 10.0
	var total := n * size + (n - 1) * gap
	var x0 := 292.0 - total / 2.0
	for i in party.size():
		var id := String(party[i])
		var box := Control.new()
		box.position = Vector2(x0 + i * (size + gap), 300.0 - size / 2.0)
		box.size = Vector2(size, size)
		add_child(box)
		_shown.append(box)
		for name: String in [id + "_backdrop", id + "_beat", id + "_frame"]:
			var p := PORTRAITS + name + ".png"
			if name == id + "_beat" and not ResourceLoader.exists(p):
				p = PORTRAITS + id + ".png"
			if not ResourceLoader.exists(p):
				continue
			var tr := TextureRect.new()
			tr.texture = load(p)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_SCALE
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.size = box.size
			box.add_child(tr)


## Same frame order as the high school game: each digit fades in ("i"), holds, fades out, then a
## blank, starting from 10.
func _build_countdown() -> void:
	var clear: Texture2D = load(DIR + "timer/clear.jpg")
	for k in 6:
		_frames.append(clear)
	for d in range(10, -1, -1):
		var full: Texture2D = load(DIR + "timer/%d.jpg" % d)
		var dim_path := DIR + "timer/%di.jpg" % d
		var dim: Texture2D = load(dim_path) if ResourceLoader.exists(dim_path) else null
		if dim and d != 10:
			_frames.append(dim)
		for k in 10:
			_frames.append(full)
		if dim:
			_frames.append(dim)
		_frames.append(clear)
	for k in 4:
		_frames.append(clear)


func _process(delta: float) -> void:
	if _done:
		return
	if _counting:
		_t += delta
		while _t >= 1.0 / FPS:
			_t -= 1.0 / FPS
			_frame += 1
			if _frame >= _frames.size():
				_counting = false
				_to_menu()
				return
			_counter.texture = _frames[_frame]
	for a in ["confirm", "attack", "back", "interact"]:
		if InputMap.has_action(a) and Input.is_action_just_pressed(a):
			_continue()
			return


## Pressed a button: the counter stops, the call cuts off, and the party is back in the last room.
func _continue() -> void:
	_done = true
	_counting = false
	_phone.stop()
	var sel := AudioStreamPlayer.new()
	sel.stream = load("res://assets/audio/selecting.mp3")
	add_child(sel)
	sel.play()
	Game.log_beat("game over: continue from %s" % RPG.area)
	await get_tree().create_timer(0.75).timeout
	Game.change_scene(Game.chapter_scene())


## Time ran out: everything goes dark, then the main menu.
func _to_menu() -> void:
	_done = true
	for c in _shown:
		c.visible = false
	Game.log_beat("game over: time ran out")
	await get_tree().create_timer(3.0).timeout
	_phone.stop()
	Game.change_scene(Game.MAIN_MENU)
