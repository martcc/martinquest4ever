extends CanvasLayer
## Saves menu. Press F9 (or Select / Share on a gamepad) anywhere to open it.
##   NEW SAVE: asks for a name and stores the game as it is right now (room and where you
##   stand included) in user://saves/. Saves stay there between launches.
##   START OVER: a brand new game from the character select screen (also on a copy).
##   Below them, one line per named save, newest first: pick one to load it.
## Loading a named save never touches the real save (user://save.cfg): from then on, until the
## game is closed, the game keeps saving into user://saves/_playing.cfg instead. The next
## launch starts from the real save again; load a named save again from here to go back to it.
## Named saves themselves are never changed after they are made.
## Only loaded in debug runs (playing from the Godot editor), never in an exported game.
## From the command line, test points still work: godot --path game4 -- --start=<point>
## (ids in POINTS below, presets in data/test_saves/; --start=menu just opens this menu)

const POINTS := [
	"screensaver", "title", "prologue", "prologue_jace", "prologue_stall", "prologue_win",
	"prologue_lose", "quotes", "main_menu", "main_menu_continue", "character_select",
	"courtyard", "courtyard_sanjeev", "courtyard_ben", "gssm_battle", "gssm_free_roam",
	"gssm_key", "gssm_tunnel", "gssm_tunnel_ben", "gssm_tunnel_sanjeev", "gssm_west_hall",
	"gssm_rotunda", "gssm_east_hall", "gssm_south_hall", "martin_leads", "goodwill", "goodwill_inside",
	"titan_fight", "brawler_test", "temple_fight",
]

const PRESET_DIR := "res://data/test_saves/"
const SAVES_DIR := "user://saves/"
const PLAYING_PATH := SAVES_DIR + "_playing.cfg"

var _panel: PanelContainer
var _status: Label
var _list: VBoxContainer
var _name_row: HBoxContainer
var _name_edit: LineEdit
var _was_paused := false
var _naming := false
var _loaded_name := ""
## Frames to ignore the menu keys after the name box closes (the Enter that closed it
## must not also press a button).
var _cooldown := 0


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVES_DIR))
	_build()
	_panel.visible = false


func _input(event: InputEvent) -> void:
	if not _panel.visible:
		if _is_toggle(event):
			get_viewport().set_input_as_handled()
			open()
		return
	if _naming:
		# The name box gets the keyboard. Esc backs out of naming, F9 closes everything,
		# A / Cross on a pad saves with the name as it is.
		if event.is_action_pressed(&"ui_cancel"):
			get_viewport().set_input_as_handled()
			_cancel_naming()
		elif _is_toggle(event):
			get_viewport().set_input_as_handled()
			_cancel_naming()
			close()
		elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
			get_viewport().set_input_as_handled()
			_create_save(_name_edit.text)
		return
	if _is_toggle(event) or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif not (event is InputEventMouse):
		# The menu reads the game's own controls itself (see _process), so the GUI's
		# built-in arrow/Enter handling must not move or press a second time.
		get_viewport().set_input_as_handled()


func _is_toggle(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F9:
		return true
	return event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK


## Same buttons as the rest of the game: W/S, arrows, stick or d-pad to move;
## U, Enter, Space, Cross/A or Start to pick. The mouse works too.
func _process(_delta: float) -> void:
	if not _panel.visible or _naming:
		return
	if _cooldown > 0:
		_cooldown -= 1
		return
	if _just(&"move_up") or _just(&"ui_up"):
		_move_focus(-1)
	elif _just(&"crouch") or _just(&"ui_down"):
		_move_focus(1)
	elif _just(&"confirm") or _just(&"attack") or _just(&"ui_accept"):
		var b := get_viewport().gui_get_focus_owner() as Button
		if b and b.get_parent() == _list:
			b.pressed.emit()
		else:
			_focus_first()


func _just(action: StringName) -> bool:
	return InputMap.has_action(action) and Input.is_action_just_pressed(action)


func _buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for c in _list.get_children():
		if c is Button and not c.is_queued_for_deletion():
			buttons.append(c)
	return buttons


func _move_focus(step: int) -> void:
	var buttons := _buttons()
	var i := buttons.find(get_viewport().gui_get_focus_owner())
	i = 0 if i < 0 else wrapi(i + step, 0, buttons.size())
	buttons[i].grab_focus()


func open() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	_refresh()
	_panel.visible = true
	_focus_first.call_deferred()


## Some setups (the game embedded in the editor's Game tab) drop the first grab_focus;
## the menu also picks the first button itself on the first move if nothing has focus.
func _focus_first() -> void:
	var buttons := _buttons()
	if not buttons.is_empty():
		buttons[0].grab_focus()


func close() -> void:
	_panel.visible = false
	get_tree().paused = _was_paused


# ------------------------------------------------------------------ named saves

## Every named save: [{path, name, created, chapter, area}], newest first.
func list_saves() -> Array:
	var out := []
	for f in DirAccess.get_files_at(SAVES_DIR):
		if not f.ends_with(".cfg") or f.begins_with("_"):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(SAVES_DIR + f) != OK:
			continue
		out.append({
			"path": SAVES_DIR + f,
			"name": cfg.get_value("meta", "name", f.get_basename()),
			"created": cfg.get_value("meta", "created", 0.0),
			"chapter": cfg.get_value("progress", "chapter", ""),
			"area": cfg.get_value("world", "area", ""),
		})
	out.sort_custom(func(a, b): return a["created"] > b["created"])
	return out


func _start_naming() -> void:
	_naming = true
	_name_edit.text = "Save %d" % (list_saves().size() + 1)
	_name_row.visible = true
	_name_edit.grab_focus()
	_name_edit.select_all()


func _cancel_naming() -> void:
	_naming = false
	_name_row.visible = false
	_cooldown = 2
	_focus_first.call_deferred()


## Stores the game as it is right now under a new file. Never overwrites: a name that's
## already taken gets " (2)", " (3)"... on its file.
func _create_save(save_name: String) -> void:
	save_name = save_name.strip_edges()
	if save_name == "":
		save_name = "Save %d" % (list_saves().size() + 1)
	# Mid-room: keep where the player stands, as closing the game would.
	var scene := get_tree().current_scene
	if scene and "player" in scene and is_instance_valid(scene.get("player")) \
			and not scene.get("busy"):
		RPG.area_x = scene.get("player").position.x
	var base := save_name.validate_filename().strip_edges()
	if base == "" or base.begins_with("_"):
		base = "save" + base
	var path := SAVES_DIR + base + ".cfg"
	var n := 2
	while FileAccess.file_exists(path):
		path = SAVES_DIR + "%s (%d).cfg" % [base, n]
		n += 1
	Game.write_save(path)
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("meta", "name", save_name)
	cfg.set_value("meta", "created", Time.get_unix_time_from_system())
	cfg.save(path)
	_naming = false
	_name_row.visible = false
	_cooldown = 2
	_refresh()
	_status.text += "\nSaved \"%s\"." % save_name
	_focus_first.call_deferred()


## Loads a named save and goes where it was made. From here on the game saves into
## _playing.cfg, so the named save and the real save stay as they are.
func load_save(entry: Dictionary) -> void:
	Game.save_override = PLAYING_PATH
	if not Game.load_save_file(entry["path"]):
		_status.text = "Couldn't read %s" % entry["path"]
		return
	Game.write_checkpoint()
	_loaded_name = entry["name"]
	_panel.visible = false
	get_tree().paused = false
	Game.test_start = ""
	if Game.has_game():
		Game.change_scene(Game.chapter_scene(), 0.2, -1.0)
	elif Game.intro_done():
		Game.change_scene(Game.MAIN_MENU, 0.2, 0.4)
	else:
		Game.change_scene(Game.SCREENSAVER, 0.2, 0.4)


## A brand new main game from the character select screen: nothing found, nobody leveled,
## everyone back to waking up in the courtyard. Like loading a named save, this plays on
## _playing.cfg, so the real save stays as it is.
func start_over() -> void:
	Game.save_override = PLAYING_PATH
	if not Game.intro_done():
		Game.prologue_outcome = "protect_yes"
	Game.start_fresh_game()
	Game.write_checkpoint()
	_loaded_name = "a fresh start"
	_panel.visible = false
	get_tree().paused = false
	Game.test_start = ""
	Game.change_scene(Game.CHARACTER_SELECT, 0.2, 0.4)


func _describe(e: Dictionary) -> String:
	var where: String = e["area"] if e["area"] != "" else (e["chapter"] if e["chapter"] != "" else "menu")
	var when := ""
	if e["created"] > 0:
		var t := Time.get_datetime_dict_from_unix_time(int(e["created"]) + _utc_offset())
		when = "%d/%d %02d:%02d" % [t["month"], t["day"], t["hour"], t["minute"]]
	return "%s   -   %s, %s" % [e["name"], where.replace("_", " "), when]


func _utc_offset() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


func _refresh() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_add_button("+ NEW SAVE (name it, then Enter)", _start_naming)
	_add_button("START OVER from character select (fresh party, empty bag)", start_over)
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	_list.add_child(gap)
	var saves := list_saves()
	for e in saves:
		_add_button(_describe(e), load_save.bind(e))
	if saves.is_empty():
		var none := Label.new()
		none.text = "No named saves yet."
		none.add_theme_font_size_override("font_size", 12)
		none.modulate = Color(1, 1, 1, 0.6)
		_list.add_child(none)
	if Game.save_override != "" and _loaded_name != "":
		_status.text = "Playing a copy of \"%s\". Your normal save isn't touched; it comes back on the next launch." % _loaded_name
	else:
		_status.text = "Playing your normal save."


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.88)
	bg.content_margin_left = 40
	bg.content_margin_right = 40
	bg.content_margin_top = 24
	bg.content_margin_bottom = 24
	_panel.add_theme_stylebox_override("panel", bg)
	add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_panel.add_child(col)

	var title := Label.new()
	title.text = "SAVES  (F9 / Esc to close)"
	title.add_theme_font_size_override("font_size", 18)
	var help := Label.new()
	help.text = "W/S or stick to move, U / Enter / Cross to pick, or click"
	help.add_theme_font_size_override("font_size", 11)
	col.add_child(title)
	col.add_child(help)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 11)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.modulate = Color(1, 0.85, 0.4)
	col.add_child(_status)

	_name_row = HBoxContainer.new()
	_name_row.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.text = "Name:"
	label.add_theme_font_size_override("font_size", 14)
	_name_row.add_child(label)
	_name_edit = LineEdit.new()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.max_length = 60
	_name_edit.add_theme_font_size_override("font_size", 14)
	_name_edit.text_submitted.connect(_create_save)
	_name_row.add_child(_name_edit)
	var hint := Label.new()
	hint.text = "Enter to save, Esc to cancel"
	hint.add_theme_font_size_override("font_size", 11)
	_name_row.add_child(hint)
	_name_row.visible = false
	col.add_child(_name_row)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)


func _add_button(text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(action)
	_list.add_child(b)


# ------------------------------------------------------------------ command-line test start

## Jump to a test point of the game (ids from POINTS), from `-- --start=<point>`.
func jump(point: String) -> void:
	if point == "menu":
		open()
		return
	if _panel.visible:
		_panel.visible = false
	get_tree().paused = false
	Game.test_start = ""
	# Each point starts from its own save file.
	Game.load_save_file(PRESET_DIR + point + ".cfg")
	if point.begins_with("prologue"):
		Game.test_start = point.trim_prefix("prologue").trim_prefix("_")
		Game.change_scene(Game.PROLOGUE, 0.2, -1.0)
		return
	match point:
		"screensaver":
			Game.change_scene(Game.SCREENSAVER, 0.2, 0.4)
		"title":
			Game.change_scene(Game.TITLE, 0.2, 0.4)
		"quotes":
			Game.change_scene(Game.QUOTES, 0.2, -1.0)
		"main_menu", "main_menu_continue":
			Game.change_scene(Game.MAIN_MENU, 0.2, 0.4)
		"character_select":
			Game.change_scene(Game.CHARACTER_SELECT, 0.2, 0.4)
		"titan_fight":
			# the Titan fight (Martin 2026-12-28): turn-based, attacks do nothing, Martin transforms,
			# then the beat 'em up (scripts/brawler/)
			Game.change_scene(Game.chapter_scene(), 0.2, -1.0)
			await get_tree().create_timer(1.5).timeout
			get_tree().current_scene.start_battle_spec({"id": "titan", "battle": "titan"})
		"brawler_test":
			# straight into the beat 'em up's test stage: two waves of goons, then Titan
			Game.change_scene(Game.chapter_scene(), 0.2, -1.0)
			await get_tree().create_timer(1.5).timeout
			var b: CanvasLayer = load("res://scripts/brawler/brawler.gd").new()
			await b.play(get_tree().current_scene, "test_goons")
			b.queue_free()
		"temple_fight":
			# Mickey Liu at the temple, then the fursona scene and the bus (Martín 2026-12-30)
			Game.change_scene(Game.chapter_scene(), 0.2, -1.0)
			await get_tree().create_timer(1.5).timeout
			var b: CanvasLayer = load("res://scripts/brawler/brawler.gd").new()
			b.play(get_tree().current_scene, "temple")
			await get_tree().create_timer(2.6).timeout
			b._bandage()
			b._spawn_watchers()
			b._start_wave({"foes": [["mickey_lu", 1]], "boss": true})
		_:
			if point.begins_with("courtyard") or point.begins_with("gssm") or point == "martin_leads" or point.begins_with("goodwill"):
				Game.change_scene(Game.chapter_scene(), 0.2, -1.0)
			else:
				push_warning("Unknown test start point: " + point)
