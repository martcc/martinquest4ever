extends Node
## Global helper, autoloaded as "Game": story flags, saving, scene changes with fades,
## fullscreen toggle and the "press any button" check used by the menus.

const SAVE_PATH := "user://save.cfg"
## Autopilot test runs use their own save so they never touch a real one.
const AUTOPILOT_SAVE_PATH := "user://save_autopilot.cfg"

const SCREENSAVER := "res://scenes/screensaver.tscn"
const TITLE := "res://scenes/title.tscn"
const PROLOGUE := "res://scenes/tutorial.tscn"
const MAIN_MENU := "res://scenes/main_menu.tscn"
const CHARACTER_SELECT := "res://scenes/character_select.tscn"

## Chapter 1 party (Martin isn't in it). The player picks one in the character select and wakes
## up as him; the other two are in the courtyard and say their line when you press E next to them.
const PARTY := ["joseph", "sanjeev", "ben"]
const PARTY_INFO := {
	"joseph": {"name": "JOSEPH", "color": Color(0.97, 0.96, 0.88), "line": "Bro... what happened to the school?"},
	"sanjeev": {"name": "SANJEEV", "color": Color(0.0, 0.325, 0.608), "line": "Where are we? What's going on?"},
	"ben": {"name": "BEN", "color": Color(0.45, 0.52, 0.3), "line": "I'm a stupid monkey."},
}
## The black screen with the three typed quotes between the intro and the main menu.
const QUOTES := "res://scenes/quotes.tscn"

## Where "Continue" takes you, per saved chapter.
const CHAPTER_SCENES := {
	"courtyard": "res://scenes/gssm.tscn",
	"gssm": "res://scenes/gssm.tscn",
}

## How the prologue ended: "", "skinwalker", "martin_died", "protect_yes" or "protect_no".
## Empty means the intro has never been finished, so the game boots into it.
var prologue_outcome := ""
## The chapter the main game is at ("" until New Game is picked). Continue loads it.
var chapter := ""
## Who the player is in chapter 1 ("joseph", "sanjeev" or "ben"); picked on the character select.
var player_character := "joseph"
## Test start: which point of the prologue to jump to ("" = from the beginning).
## Set by the test menu (F9) or `-- --start=<point>`; the prologue reads and clears it.
var test_start := ""
## True when the dev autopilot is driving (turns on story logging).
var autopilot := false
## While a named save from the F9 menu is loaded, the game keeps saving here instead of
## save.cfg, so loading one never touches the real save. Empty: the normal save.
var save_override := ""

var _fade_layer: CanvasLayer
var _fade: ColorRect
var _changing := false
var _ui_sound: AudioStreamPlayer

const SELECT_SOUND := preload("res://assets/audio/selecting.mp3")
const DISC_ERROR_SOUND := preload("res://assets/sfx/disc_error.wav")
const DISC_FREEZE_SHADER := preload("res://shaders/disc_freeze.gdshader")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.modulate.a = 0.0
	_fade_layer.add_child(_fade)
	_ui_sound = AudioStreamPlayer.new()
	_ui_sound.volume_db = -14.0
	add_child(_ui_sound)
	_start_dev_autopilot()
	_load()
	_start_dev_menu()


## Menu "select" blip. Lives here so it keeps playing across scene changes.
func play_select() -> void:
	_ui_sound.stream = SELECT_SOUND
	_ui_sound.play()


func _start_dev_autopilot() -> void:
	# Testing aid: `godot -- --autopilot=<plan>` drives the game with fake input (see scripts/dev/autopilot.gd).
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--text-audit="):
			var audit: Node = load("res://scripts/dev/text_fit_audit.gd").new()
			audit.out_path = arg.get_slice("=", 1)
			add_child(audit)
		if arg.begins_with("--autopilot="):
			var pilot: Node = load("res://scripts/dev/autopilot.gd").new()
			pilot.plan = arg.get_slice("=", 1)
			autopilot = true
			add_child(pilot)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		var w := get_window()
		if w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
			w.mode = Window.MODE_WINDOWED
		else:
			w.mode = Window.MODE_FULLSCREEN


## The punch button for the hint: Cross on a PlayStation pad, A on other pads, U on keyboard.
func punch_button_name() -> String:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return "U"
	var pad_name := Input.get_joy_name(pads[0]).to_lower()
	for tag in ["ps3", "ps4", "ps5", "dualshock", "dualsense", "playstation", "sony"]:
		if pad_name.contains(tag):
			return "U  /  CROSS"
	return "U  /  (A)"


## True for a fresh press of any key, gamepad button, mouse button or touch.
func is_any_button(event: InputEvent) -> bool:
	if event.is_echo() or event.is_action("toggle_fullscreen"):
		return false
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch:
		return event.is_pressed()
	return false


func fade_to(alpha: float, time: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", alpha, time)
	await tw.finished


## Ending cut: the picture freezes like a disc that stopped reading (the right part of the frame
## slips up out of line) with that loud stuck-buffer buzz, then hard cut to black. Everything else is paused while it plays.
func disc_crash(duration := 2.0) -> void:
	# (Headless test runs have no picture to grab.)
	var img: Image = null if DisplayServer.get_name() == "headless" else get_viewport().get_texture().get_image()
	var layer := CanvasLayer.new()
	layer.layer = 99
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = DISC_FREEZE_SHADER
	if img:
		mat.set_shader_parameter("frame", ImageTexture.create_from_image(img))
	rect.material = mat
	layer.add_child(rect)
	get_tree().paused = true
	var sfx := AudioStreamPlayer.new()
	sfx.process_mode = Node.PROCESS_MODE_ALWAYS
	sfx.stream = DISC_ERROR_SOUND
	sfx.volume_db = -2.0
	add_child(sfx)
	# The frame freezes, then the right two thirds slips up and the buzz starts; it just holds there.
	await get_tree().create_timer(0.12, true).timeout
	mat.set_shader_parameter("shift", 0.035)
	sfx.play()
	await get_tree().create_timer(duration, true).timeout
	set_black(true)
	sfx.stop()
	sfx.queue_free()
	layer.queue_free()
	get_tree().paused = false


func set_black(on: bool) -> void:
	_fade.modulate.a = 1.0 if on else 0.0


## Fades out, swaps scene, fades back in. Pass fade_in < 0 to stay black (the new scene fades itself).
func change_scene(path: String, fade_out := 0.6, fade_in := 0.6) -> void:
	if _changing:
		return
	_changing = true
	if fade_out > 0.0:
		await fade_to(1.0, fade_out)
	else:
		set_black(true)
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	_changing = false
	if fade_in >= 0.0:
		fade_to(0.0, fade_in)


# ------------------------------------------------------------------ saving

## True once the intro (screensaver, title, prologue) has been played to one of its endings.
func intro_done() -> bool:
	return prologue_outcome != ""


## True once a main game has been started (the menu then says CONTINUE instead of NEW GAME).
func has_game() -> bool:
	return chapter != ""


## Where the game opens: the intro on the very first launch, the main menu after that.
func boot_scene() -> String:
	return MAIN_MENU if intro_done() else SCREENSAVER


## The scene "Continue" opens.
func chapter_scene() -> String:
	return CHAPTER_SCENES.get(chapter, CHAPTER_SCENES["courtyard"])


func set_prologue_outcome(outcome: String) -> void:
	prologue_outcome = outcome
	save()


func set_player_character(id: String) -> void:
	player_character = id
	save()


func set_chapter(id: String) -> void:
	chapter = id
	save()


## The intro is over: the main game starts from nothing (menu says NEW GAME, empty bag,
## everyone back to waking up in the courtyard). The prologue ending is kept.
func start_fresh_game() -> void:
	chapter = ""
	player_character = PARTY[0]
	RPG.clear()
	save()


## One save file holds everything: the intro ending, the chapter, who you play, and the RPG
## state (bag, levels, flags, where you are). Sections:
##   [story] prologue_outcome   [progress] chapter, character
##   [bag] items, silver   [party] progress   [world] flags, area, x   (written by RPG)
func save() -> void:
	write_save(save_path())


func write_save(path: String) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("story", "prologue_outcome", prologue_outcome)
	cfg.set_value("progress", "chapter", chapter)
	cfg.set_value("progress", "character", player_character)
	RPG.write_to(cfg)
	cfg.save(path)


## Loads a whole save file (a player's save or a test preset) into the game and makes it the
## current save. Returns false if the file can't be read.
func load_save_file(path: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		push_warning("Can't read save file " + path)
		return false
	_read(cfg)
	RPG.read_from(cfg)
	save()
	return true


## Forget everything, as if the game was just installed.
func wipe_save() -> void:
	prologue_outcome = ""
	chapter = ""
	player_character = PARTY[0]
	RPG.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path()))
	# Old builds kept the RPG part in its own file.
	if not autopilot:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RPG.OLD_SAVE_PATH))


func save_path() -> String:
	if autopilot:
		return AUTOPILOT_SAVE_PATH
	return save_override if save_override != "" else SAVE_PATH


## The checkpoint: a copy of the save made each time the player enters a room. After a lost
## fight the game over screen puts it back, so CONTINUE starts from that room as it was then.
func checkpoint_path() -> String:
	return save_path().replace(".cfg", "_checkpoint.cfg")


func write_checkpoint() -> void:
	write_save(checkpoint_path())


## Makes the checkpoint the current save again. False if there is none yet.
func restore_checkpoint() -> bool:
	if not FileAccess.file_exists(checkpoint_path()):
		return false
	return load_save_file(checkpoint_path())


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path()) == OK:
		_read(cfg)


func _read(cfg: ConfigFile) -> void:
	prologue_outcome = cfg.get_value("story", "prologue_outcome", "")
	chapter = cfg.get_value("progress", "chapter", "")
	player_character = cfg.get_value("progress", "character", PARTY[0])


# ------------------------------------------------------------------ test start

## The test menu (F9) and `-- --start=<point>` only exist in debug runs (playing from the
## Godot editor), never in an exported release build.
func _start_dev_menu() -> void:
	if not OS.is_debug_build():
		return
	var menu: Node = load("res://scripts/dev/test_menu.gd").new()
	add_child(menu)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--start="):
			menu.call_deferred("jump", arg.get_slice("=", 1))


var _clock := 0.0


func _process(delta: float) -> void:
	_clock += delta


func log_beat(text: String) -> void:
	if autopilot:
		print("[%6.1fs] %s" % [_clock, text])
