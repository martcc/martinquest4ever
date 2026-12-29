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
## Chapters the player has finished, e.g. [1]. Saved, and carried over by a chapter save.
var chapters_done: Array = []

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
	_ui_sound.bus = "UI"
	add_child(_ui_sound)
	_start_dev_autopilot()
	_load()
	_start_dev_menu()
	# Dragging a chapter save file onto the game window loads it (see import_chapter_save).
	get_window().files_dropped.connect(_on_files_dropped)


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
	sfx.bus = "SFX"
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
	cfg.set_value("progress", "chapters_done", chapters_done)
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
	chapters_done = []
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


# ------------------------------------------------------------------ chapter saves

## The newest chapter this build has. Raise it when Chapter 2 ships: a chapter save can only be
## loaded into a build that has the chapter after it, and the main menu only offers to load one then.
const LATEST_CHAPTER := 1
## Where finished-chapter saves are kept, inside the player's Documents folder. They're plain text
## (the same ConfigFile format as save.cfg), so they can be copied, emailed or backed up.
const CHAPTER_SAVE_FOLDER := "MartinQuest4Ever Saves"

## Shown for a few seconds after a chapter save is written. Empty = no notice.
@export var chapter_save_notice := "Your save was kept in Documents\\%s\nKeep it for Chapter %d!"


func chapter_save_name(n: int) -> String:
	return "MartinQuest4Ever - Chapter %d save.txt" % n


## The Documents folder copy (where players look), or the game's own data folder if the system
## has no Documents folder.
func chapter_save_path(n: int) -> String:
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs == "":
		return ProjectSettings.globalize_path("user://" + chapter_save_name(n))
	return docs.path_join(CHAPTER_SAVE_FOLDER).path_join(chapter_save_name(n))


## A second copy in the game's data folder (%APPDATA%\Godot\app_userdata\MartinQuest4Ever), in case
## the Documents one is moved or deleted.
func chapter_backup_path(n: int) -> String:
	return "user://chapter%d_save.cfg" % n


## Call at the very end of a chapter: marks it finished, saves, and writes the whole save (story,
## who you play, party levels and stats, bag, flags) to a text file the player can keep and load
## into the next chapter. Returns the Documents path written ("" if nothing could be written).
func export_chapter_save(n: int) -> String:
	if not chapters_done.has(n):
		chapters_done.append(n)
	save()
	if autopilot:
		return ""
	var cfg := ConfigFile.new()
	cfg.set_value("story", "prologue_outcome", prologue_outcome)
	cfg.set_value("progress", "chapter", chapter)
	cfg.set_value("progress", "character", player_character)
	cfg.set_value("progress", "chapters_done", chapters_done)
	RPG.write_to(cfg)
	cfg.set_value("chapter_save", "chapter", n)
	cfg.set_value("chapter_save", "saved_at", Time.get_datetime_string_from_system(false, true))
	cfg.set_value("chapter_save", "game_version", str(ProjectSettings.get_setting("application/config/version", "")))
	cfg.save(chapter_backup_path(n))
	var path := chapter_save_path(n)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if cfg.save(path) != OK:
		push_warning("Couldn't write the chapter save to " + path)
		return ""
	log_beat("chapter %d save written to %s" % [n, path])
	if chapter_save_notice != "":
		_show_notice(chapter_save_notice % [CHAPTER_SAVE_FOLDER, n + 1])
	return path


## Finds a saved end-of-chapter file: the Documents copy, one next to the game's .exe, or the
## backup in the game's data folder. "" if there's none.
func find_chapter_save(n: int) -> String:
	var spots := [chapter_save_path(n),
		OS.get_executable_path().get_base_dir().path_join(chapter_save_name(n)),
		ProjectSettings.globalize_path(chapter_backup_path(n))]
	for p: String in spots:
		if FileAccess.file_exists(p) and _chapter_of(p) == n:
			return p
	return ""


## Which chapter a save file finished (0 if it isn't a chapter save).
func _chapter_of(path: String) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return 0
	return int(cfg.get_value("chapter_save", "chapter", 0))


## True when this build can start the chapter after chapter n from its save.
func can_import_chapter(n: int) -> bool:
	return n >= 1 and n < LATEST_CHAPTER


## Loads a finished chapter n save (found automatically if no path is given) and makes it the
## current save, ready to start chapter n + 1: same story, character, levels, stats and bag.
## `chapter` is set to "chapter<n+1>", so add that to CHAPTER_SCENES when the chapter exists.
## Returns false if there's no such save or this build doesn't have the next chapter yet.
func import_chapter_save(n: int, path := "") -> bool:
	if path == "":
		path = find_chapter_save(n)
	if path == "" or not can_import_chapter(n) or _chapter_of(path) != n:
		return false
	if not load_save_file(path):
		return false
	if not chapters_done.has(n):
		chapters_done.append(n)
	chapter = "chapter%d" % (n + 1)
	save()
	return true


## A chapter save dropped onto the game window: load it and go to the main menu (CONTINUE).
func _on_files_dropped(files: PackedStringArray) -> void:
	for f in files:
		var n := _chapter_of(f)
		if n == 0:
			continue
		if import_chapter_save(n, f):
			_show_notice("Chapter %d save loaded!" % n)
			change_scene(MAIN_MENU)
		else:
			_show_notice("That's a Chapter %d save. It loads into Chapter %d." % [n, n + 1])
		return


## A short line of text at the bottom of the screen, above everything, that fades out by itself.
func _show_notice(text: String, hold := 5.0) -> void:
	if DisplayServer.get_name() == "headless":
		print("[notice] " + text.replace("\n", " / "))
	var layer := CanvasLayer.new()
	layer.layer = 101
	add_child(layer)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.offset_bottom = -24.0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.offset_left = 24.0
	label.offset_right = -24.0
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.modulate.a = 0.0
	layer.add_child(label)
	var tw := create_tween()
	tw.tween_property(label, "modulate:a", 1.0, 0.5)
	tw.tween_interval(hold)
	tw.tween_property(label, "modulate:a", 0.0, 1.0)
	tw.tween_callback(layer.queue_free)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path()) == OK:
		_read(cfg)


func _read(cfg: ConfigFile) -> void:
	prologue_outcome = cfg.get_value("story", "prologue_outcome", "")
	chapter = cfg.get_value("progress", "chapter", "")
	player_character = cfg.get_value("progress", "character", PARTY[0])
	chapters_done = cfg.get_value("progress", "chapters_done", [])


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
