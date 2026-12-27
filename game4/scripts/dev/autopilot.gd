extends Node
## Testing aid, never loaded in normal play. Plays through the prologue with fake key presses:
##   godot --path game4 -- --autopilot=<plan>
## Plans: boot (keep the last run's save and just report where the game opens),
##        stall (never fight: skinwalker ending), whiff (punch too early, then win, answer YES),
##        win_no (win, answer NO), die (lose the fight),
##        party (main menu -> pick Sanjeev -> courtyard, talk to Ben and Joseph with E),
##        gssm (chapter 1 loop: courtyard, pile check, gym battle, halls; see scripts/dev/gssm_pilot.gd).

var plan := "stall"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("[autopilot] plan: ", plan)
	if plan == "boot":
		await _report(3.0)
		return
	if plan == "ch1" and OS.get_cmdline_user_args().has("--resume"):
		var resume: Node = load("res://scripts/dev/chapter1_pilot.gd").new()
		resume.plan = plan
		add_child(resume)
		return
	Game.wipe_save()  # always start like a fresh install (own save file)
	if plan == "ch1":
		var ch1: Node = load("res://scripts/dev/chapter1_pilot.gd").new()
		ch1.plan = plan
		add_child(ch1)
	elif plan.begins_with("gssm"):
		var pilot: Node = load("res://scripts/dev/gssm_pilot.gd").new()
		pilot.plan = plan
		add_child(pilot)
	elif plan == "party":
		_run_party()
	else:
		_run()


func _run_party() -> void:
	Game.set_prologue_outcome("protect_yes")
	Game.change_scene(Game.MAIN_MENU, 0.1, 0.1)
	await _wait(1.5)
	await _tap(KEY_E)            # NEW GAME -> character select
	await _wait(1.5)
	print("[autopilot] scene: ", get_tree().current_scene.name)
	await _tap(KEY_D)            # Joseph -> Sanjeev
	await _wait(0.3)
	await _tap(KEY_E)            # pick
	await _wait(2.0)
	var c := get_tree().current_scene
	print("[autopilot] scene: %s, playing as %s" % [c.name, c.player.id])
	while not c.player.controllable:
		await _wait(0.2)
	var last := ""
	for target_key in [KEY_D, KEY_A]:   # Ben is right of the start, Joseph left
		_press(target_key)
		while c._near == null or c._near.id == last:
			await _wait(0.05)
		last = c._near.id
		_release(target_key)
		print("[autopilot] next to ", c._near.id)
		await _tap(KEY_E)
		await _wait(0.2)
		print("[autopilot] talk box open: ", c._talk_box.is_open)
		await _wait(1.5)
		await _tap(KEY_E)
		await _wait(0.2)
		print("[autopilot] talk box open: %s, can move: %s" % [c._talk_box.is_open, c.player.controllable])
	print("[autopilot] done")
	await _report(1.0)


func _run() -> void:
	await _wait(2.5)
	await _tap(KEY_E)            # screensaver -> title
	await _wait(2.5)
	await _tap(KEY_E)            # title -> tutorial
	await _wait(2.0)
	var t := get_tree().current_scene
	while t == null or t.name != "Tutorial":
		await _wait(0.2)
		t = get_tree().current_scene
	print("[autopilot] in tutorial")
	await _finish_dialogue(t)    # intro
	await _wait(1.5)
	# Walk right until Mary's warning starts.
	_press(KEY_D)
	while not t.dialogue.is_open:
		await _wait(0.1)
	_release(KEY_D)
	await _finish_dialogue(t)    # approach
	await _wait(0.5)
	match plan:
		"stall":
			while is_instance_valid(t) and get_tree().current_scene == t:
				if t.dialogue.is_open and is_instance_valid(t):
					await _wait(1.0)
					await _tap(KEY_E)
				await _wait(0.2)
		"whiff", "win_no":
			if plan == "whiff":
				await _tap(KEY_U)    # far away: easter egg
				await _wait(1.0)
				await _finish_dialogue(t)
			await _fight(t)
			await _finish_dialogue(t)
			while not t.dialogue.is_choosing:
				await _wait(0.1)
			await _wait(1.0)
			if plan == "win_no":
				await _tap(KEY_D)
				await _wait(0.5)
			await _tap(KEY_E)
			await _wait(0.5)
			await _finish_dialogue(t)
		"die":
			t.martin.health = 25
			_press(KEY_D)
			while absf(t.martin.position.x - t.jake.position.x) > 80.0:
				await _wait(0.05)
			_release(KEY_D)
			await _tap(KEY_U)        # one punch to start the fight, then stand still
			while not t.martin.dead:
				await _wait(0.2)
			await _finish_dialogue(t)
	print("[autopilot] done")
	await _report(40.0)  # the ending crash, then the quotes, then the menu


## Prints which scene the game is on and what the save says.
func _report(after: float) -> void:
	await _wait(after)
	var scene := get_tree().current_scene
	print("[autopilot] scene: %s, prologue ending: '%s', chapter: '%s'" % [
		scene.name if scene else "?", Game.prologue_outcome, Game.chapter])


func _fight(t: Node) -> void:
	while not t.jake.dead:
		var dx: float = t.jake.position.x - t.martin.position.x
		if absf(dx) > 85.0:
			var k := KEY_D if dx > 0 else KEY_A
			_press(k)
			await _wait(0.1)
			_release(k)
		else:
			if signf(dx) != t.martin.facing:
				await _tap(KEY_D if dx > 0 else KEY_A)
			await _tap(KEY_U)
			await _wait(0.45)
		await _wait(0.02)


## Waits for a dialogue to open, then advances it until it closes.
func _finish_dialogue(t: Node) -> void:
	var waited := 0.0
	while is_instance_valid(t) and not t.dialogue.is_open and waited < 30.0:
		await _wait(0.1)
		waited += 0.1
	while is_instance_valid(t) and t.dialogue.is_open and not t.dialogue.is_choosing:
		await _wait(0.9)
		await _tap(KEY_E)   # finish typing
		await _wait(0.4)
		if is_instance_valid(t) and t.dialogue.is_open and not t.dialogue.is_choosing:
			await _tap(KEY_E)   # next line


func _key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)


func _press(code: Key) -> void:
	_key(code, true)


func _release(code: Key) -> void:
	_key(code, false)


func _tap(code: Key) -> void:
	_press(code)
	await _wait(0.08)
	_release(code)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
