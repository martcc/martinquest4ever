extends CanvasLayer
## Test start menu. Press F9 (or Select / Share on a gamepad) anywhere to jump straight to a
## point of the game, or to change the save, without playing from the start.
## Every point has its own save file in data/test_saves/<id>.cfg. Jumping there loads that file
## as the current save first, so the game afterwards (quotes, main menu, CONTINUE...) behaves as
## if you'd really played up to that point. Edit those files, or use "Save: store current game
## as this point's test save" to capture one from real play.
## Only loaded in debug runs (playing from the Godot editor), never in an exported game.
## From the command line: godot --path game4 -- --start=<point>   (ids in POINTS below; --start=menu just opens this menu)

const POINTS := [
	# [id, label]
	["screensaver", "Screensaver (first launch)"],
	["title", "Title screen"],
	["prologue", "Prologue: from the start"],
	["prologue_jace", "Prologue: walking up to Jace (intro skipped)"],
	["prologue_stall", "Prologue: at Jace, Mary loses patience fast (3 s waits)"],
	["prologue_win", "Prologue: next to Jace, he has 1 HP (win ending)"],
	["prologue_lose", "Prologue: next to Jace, Martin has 1 HP (death ending)"],
	["quotes", "Transition: black screen + quotes after the intro, then main menu"],
	["main_menu", "Main menu (no game yet: NEW GAME)"],
	["main_menu_continue", "Main menu (game in the main office: CONTINUE)"],
	["character_select", "Chapter 1: character select"],
	["courtyard", "Chapter 1: GSSM, wake up in the courtyard (as Joseph, bag emptied)"],
	["courtyard_sanjeev", "Chapter 1: GSSM, wake up in the courtyard (as Sanjeev, bag emptied)"],
	["courtyard_ben", "Chapter 1: GSSM, wake up in the courtyard (as Ben, bag emptied)"],
	["gssm_battle", "Chapter 1: gym, right before the fight (2 bananas)"],
	["gssm_free_roam", "Chapter 1: gym right after Coach's tutorial and the level up: free roam (talk to Coach, Mabel, Kevius)"],
	["gssm_key", "Chapter 1: gym by the SAC rubble, fight won, Office Key in the bag, tunnel already explored, office door still locked"],
	["gssm_tunnel", "Chapter 1: the tunnel to Dr. Parshall's office (Joseph went in)"],
	["gssm_tunnel_ben", "Chapter 1: the tunnel to Dr. Parshall's office (Ben went in)"],
	["gssm_tunnel_sanjeev", "Chapter 1: the tunnel to Dr. Parshall's office (Sanjeev went in)"],
	["gssm_west_hall", "Chapter 1: Vishnu hallway (gym fight won)"],
	["gssm_rotunda", "Chapter 1: main office (gym fight won)"],
	["gssm_east_hall", "Chapter 1: east hall (gym fight won)"],
	["gssm_south_hall", "Chapter 1: south hall, stairs to Dr. Monkey (gym fight won)"],
]

const SAVE_ACTIONS := [
	["wipe", "Save: wipe everything (like a fresh install)"],
	["outcome:protect_yes", "Save: prologue ending = protect YES"],
	["outcome:protect_no", "Save: prologue ending = protect NO"],
	["outcome:martin_died", "Save: prologue ending = Martin died"],
	["outcome:skinwalker", "Save: prologue ending = skinwalker"],
	["chapter:", "Save: no game started (menu says NEW GAME)"],
	["chapter:courtyard", "Save: game at chapter 1 (menu says CONTINUE)"],
	["store", "Save: store current game as the test save of the last point jumped to"],
]

const PRESET_DIR := "res://data/test_saves/"
var _last_point := ""

var _panel: PanelContainer
var _status: Label
var _list: VBoxContainer
var _was_paused := false


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_panel.visible = false


func _input(event: InputEvent) -> void:
	var toggle := false
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F9:
		toggle = true
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK:
		toggle = true
	elif _panel.visible and event.is_action_pressed(&"ui_cancel"):
		toggle = true
	if toggle:
		get_viewport().set_input_as_handled()
		if _panel.visible:
			close()
		else:
			open()
	elif _panel.visible and not (event is InputEventMouse):
		# The menu reads the game's own controls itself (see _process), so the GUI's
		# built-in arrow/Enter handling must not move or press a second time.
		get_viewport().set_input_as_handled()


## Same buttons as the rest of the game: W/S, arrows, stick or d-pad to move;
## U, Enter, Space, Cross/A or Start to pick. The mouse works too.
func _process(_delta: float) -> void:
	if not _panel.visible:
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
	return Input.is_action_just_pressed(action)


func _move_focus(step: int) -> void:
	var buttons: Array[Button] = []
	for c in _list.get_children():
		if c is Button:
			buttons.append(c)
	var i := buttons.find(get_viewport().gui_get_focus_owner())
	i = 0 if i < 0 else wrapi(i + step, 0, buttons.size())
	buttons[i].grab_focus()


func open() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	_refresh_status()
	_panel.visible = true
	_focus_first.call_deferred()


## Some setups (the game embedded in the editor's Game tab) drop the first grab_focus;
## the menu also picks the first button itself on the first move if nothing has focus.
func _focus_first() -> void:
	(_list.get_child(0) as Button).grab_focus()


func close() -> void:
	_panel.visible = false
	get_tree().paused = _was_paused


## Jump to a point of the game (ids from POINTS).
func jump(point: String) -> void:
	if point == "menu":
		open()
		return
	if _panel.visible:
		_panel.visible = false
	get_tree().paused = false
	Game.test_start = ""
	_last_point = point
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
		_:
			if point.begins_with("courtyard") or point.begins_with("gssm"):
				Game.change_scene(Game.chapter_scene(), 0.2, -1.0)
			else:
				push_warning("Unknown test start point: " + point)


func _save_action(action: String) -> void:
	if action == "store":
		if _last_point == "":
			_status.text = "Jump to a point first, then play, then store."
			return
		Game.write_save(PRESET_DIR + _last_point + ".cfg")
		_refresh_status()
		_status.text += "\nStored as data/test_saves/%s.cfg" % _last_point
		return
	if action == "wipe":
		Game.wipe_save()
	elif action.begins_with("outcome:"):
		Game.set_prologue_outcome(action.get_slice(":", 1))
	elif action.begins_with("chapter:"):
		Game.set_chapter(action.get_slice(":", 1))
	_refresh_status()


func _refresh_status() -> void:
	_status.text = "Save:  prologue ending = %s    chapter = %s    as %s    place = %s    last jump = %s" % [
		Game.prologue_outcome if Game.intro_done() else "(none, intro plays on launch)",
		Game.chapter if Game.has_game() else "(none, NEW GAME)",
		Game.player_character, RPG.area if RPG.area != "" else "(start)",
		_last_point if _last_point != "" else "(none)",
	]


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
	title.text = "TEST START  (F9 / Esc to close)"
	var help := Label.new()
	help.text = "W/S or stick to move, U / Enter / Cross to pick, or click"
	help.add_theme_font_size_override("font_size", 11)
	title.add_theme_font_size_override("font_size", 18)
	col.add_child(title)
	col.add_child(help)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 11)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.modulate = Color(1, 0.85, 0.4)
	col.add_child(_status)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)

	for p in POINTS:
		_add_button(p[1], jump.bind(p[0]))
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	_list.add_child(gap)
	for a in SAVE_ACTIONS:
		_add_button(a[1], _save_action.bind(a[0]))


func _add_button(text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(action)
	_list.add_child(b)
