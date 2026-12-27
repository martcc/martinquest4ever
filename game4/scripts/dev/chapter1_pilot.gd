extends Node
## Testing aid (never loaded in normal play): plays ALL of chapter 1 by itself, like a completionist.
##   godot --path game4 -- --autopilot=ch1 [--who=joseph|ben|sanjeev] [--shots=DIR] [--minutes=90]
## Starts at the main menu with a fresh save (NEW GAME, character select), then keeps going through
## every room it can reach: walks each one end to end (triggers), uses every thing that's there
## (inspect, loot, doors, hidden things after a crouch), answers every question with its first
## option, and fights every battle (party stats raised so mashing the first move wins).
## Writes DIR/transcript.txt (every line said, every question asked, every room entered) and a JPEG
## for each new dialogue line, question, battle and anything that looks stuck.

var plan := "ch1"
var shots := ""
var who := "joseph"
var minutes := 90.0
var lvl: Node
var _n := 0
var _log: FileAccess
var _last_line := ""
var _last_ask := ""
var _visits := {}
var _start_ms := 0
var _stuck_shots := 0
## Ways between rooms that aren't doors: "from": {"to": thing to use}.
const PORTALS := {"gym": {"tunnel": "rubble"}, "boys_lobby": {"dorm3_hall": "elevator_ride"}, "dorm3_hall": {"boys_lobby": "elevator_ride"}}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.get_slice("=", 1)
		elif arg.begins_with("--who="):
			who = arg.get_slice("=", 1)
		elif arg.begins_with("--minutes="):
			minutes = float(arg.get_slice("=", 1))
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
		_log = FileAccess.open(shots + "/transcript.txt", FileAccess.WRITE)
	_start_ms = Time.get_ticks_msec()
	Engine.time_scale = float(OS.get_environment("CH1_SPEED")) if OS.get_environment("CH1_SPEED") != "" else 1.0
	_run()


func _note(s: String) -> void:
	var line := "[%6.1f] %s" % [(Time.get_ticks_msec() - _start_ms) / 1000.0, s]
	print("[ch1] ", line)
	if _log:
		_log.store_line(line)
		_log.flush()


# --- watching -------------------------------------------------------------------------------

func _process(_d: float) -> void:
	var tb := get_tree().get_first_node_in_group(&"talk_box")
	if tb and tb.is_open and not tb.typing():
		var key := "%s|%s" % [tb._speaker, tb._text.get_parsed_text()]
		if key != _last_line:
			_last_line = key
			_note("SAY %s: %s" % [tb._speaker, tb._text.get_parsed_text()])
			_shot("say")
	elif tb and not tb.is_open:
		_last_line = ""
	var dice := _dice()
	if dice and dice._ask_open:
		var q := "%s | %s" % [dice._ask_q.text, ", ".join(dice._ask_names)]
		if q != _last_ask:
			_last_ask = q
			_note("ASK %s" % q)
			_shot("ask")
	elif dice:
		_last_ask = ""


func _dice() -> Node:
	if lvl and is_instance_valid(lvl) and "dice" in lvl:
		return lvl.dice
	return null


# --- the run --------------------------------------------------------------------------------

func _run() -> void:
	if OS.get_cmdline_user_args().has("--resume"):
		await _wait(1.0)
		_note("RESUME from the save: chapter %s as %s" % [Game.chapter, Game.player_character])
		Game.change_scene(Game.chapter_scene() if Game.has_method("chapter_scene") else Game.CHAPTER_SCENES["gssm"], 0.1, -1.0)
		await _wait(3.0)
		lvl = get_tree().current_scene
		_note("ROOM %s as %s" % [lvl.area_id, Game.player_character])
		await _handle(20.0)
		await _explore()
		_note("DONE")
		get_tree().quit()
		return
	RPG.reset()
	Game.set_prologue_outcome("protect_yes")
	Game.set_chapter("")
	Game.set_player_character(who)
	Game.change_scene(Game.MAIN_MENU, 0.1, -1.0)
	await _wait(2.5)
	_shot("main_menu")
	await _tap(KEY_ENTER)
	await _wait(4.0)
	_shot("character_select")
	await _tap(KEY_ENTER)
	await _wait(1.5)
	await _tap(KEY_ENTER)
	# the opening shot over the campus; let it play (it's part of the chapter)
	var t := 0.0
	while t < 40.0:
		await _wait(1.0)
		t += 1.0
		var cs := get_tree().current_scene
		if cs and cs.get_script() and String(cs.get_script().resource_path).ends_with("level.gd") and cs.area_id != "":
			lvl = cs
			break
		if int(t) % 3 == 0:
			_shot("opening")
	if lvl == null:
		_note("NO LEVEL after the opening: scene is %s" % get_tree().current_scene)
		_shot("no_level")
		get_tree().quit()
		return
	_note("ROOM %s as %s" % [lvl.area_id, Game.player_character])
	await _handle(20.0)
	await _explore()
	_note("DONE after %.0f min. flags: %d, silver %d, items %s" % [(Time.get_ticks_msec() - _start_ms) / 60000.0, RPG.flags.size() if "flags" in RPG else -1, RPG.silver, RPG.items])
	_shot("end")
	get_tree().quit()


func _time_left() -> bool:
	return (Time.get_ticks_msec() - _start_ms) / 60000.0 < minutes


## Keeps sweeping every reachable room until a whole sweep changes nothing.
func _explore() -> void:
	var skip := {}
	var idle := 0
	while _time_left() and idle < 3:
		var order := _reachable_order()
		var target := ""
		for a in order:
			if _pending(a) and not skip.has("%s@%s" % [a, _items_sig()]):
				target = a
				break
		if _chapter_over():
			_note("CHAPTER OVER: the CHAPTER 1 card is up")
			_shot("chapter_over")
			return
		if target == "" and not _allow_last:
			_allow_last = true
			_note("EVERYTHING ELSE DONE: now the ending")
			continue
		if target == "":
			_note("NOTHING LEFT TO DO from %s (rooms reachable: %s)" % [lvl.area_id, ", ".join(order)])
			idle += 1
			# talk to the party / walk around once more in case a trigger needs it
			await _work_room()
			continue
		idle = 0
		if not _scene_ok():
			return
		if not await _go_to_area(target):
			_note("COULDN'T REACH %s" % target)
			skip["%s@%s" % [target, _items_sig()]] = true
			continue
		await _work_room()
		var hops := 0
		var here: String = target
		while _scene_ok() and lvl.area_id != here and hops < 6 and _time_left():
			here = lvl.area_id
			hops += 1
			await _work_room()
		if lvl.area_id == target and _pending(target):
			# worked it and it still looks pending (something we can't use yet): don't loop on it
			skip["%s@%s" % [target, _items_sig()]] = true


func _items_sig() -> String:
	var k: Array = RPG.items.keys()
	k.sort()
	return ",".join(k)


## Something left to do in a room: a thing not used yet (with the bag as it is now), a trigger not
## walked past, a battle not fought, a hidden spot not crouched on.
## The Warden scene ends the chapter: everything else gets done first.
const LAST_STORIES := ["warden", "mabel_spell", "kevius_spell"]
var _allow_last := false


func _held_back(t: Dictionary) -> bool:
	return not _allow_last and (String(t.get("story", "")) in LAST_STORIES or String(t.get("id", "")) in LAST_STORIES)


## The CHAPTER 1 card is up: the chapter is over.
func _chapter_over() -> bool:
	for n in get_tree().root.find_children("*", "", true, false):
		if n.has_meta("chapter_title"):
			return true
	return false


func _pending(room: String) -> bool:
	var areas: Dictionary = _areas()
	for t: Dictionary in areas[room]["things"]:
		if not lvl._present(t) or _held_back(t):
			continue
		var id := String(t["id"])
		match String(t["kind"]):
			"door", "npc", "pass_ball", "blocked", "stairs":
				if t["kind"] == "blocked" and not _visits.has("used/%s/%s" % [room, id]):
					return true
				continue
			"trigger":
				if t.has("story") and not _visits.has("trig/%s/%s" % [room, id]) and absf(float(t.get("x", 0))) < 50000.0:
					return true
			"battle":
				if not RPG.has_flag("%s/%s" % [room, id]) and absf(float(t["x"])) < 50000.0:
					return true
			"loot", "hidden":
				if not RPG.has_flag("%s/%s" % [room, id]) and not _visits.has("used/%s/%s@%s" % [room, id, _items_sig()]):
					if t["kind"] == "hidden" and _visits.has("crouch/%s/%s" % [room, id]) and not RPG.has_flag("%s/%s/seen" % [room, id]):
						continue
					return true
			_:
				if int(_visits.get("n/%s/%s@%s" % [room, id, _items_sig()], 0)) < 3 and not _visits.has("used/%s/%s@%s" % [room, id, _items_sig()]):
					return true
	return false


var _areas_cache := {}
func _areas() -> Dictionary:
	if _areas_cache.is_empty():
		_areas_cache = JSON.parse_string(FileAccess.get_file_as_string("res://data/gssm_level.json"))["areas"]
	return _areas_cache


func _scene_ok() -> bool:
	var cs := get_tree().current_scene
	if cs != lvl:
		if cs and cs.get_script() and String(cs.get_script().resource_path).ends_with("level.gd"):
			lvl = cs
			_note("LEVEL RELOADED in %s" % lvl.area_id)
			return true
		_note("LEFT THE LEVEL: now %s" % (cs.scene_file_path if cs else "nothing"))
		_shot("left_level")
		return false
	return true


func _state_sig() -> String:
	var f: Variant = RPG.get("flags")
	return "%s|%s|%s" % [str(f.size()) if f is Dictionary or f is Array else "?", RPG.silver, str(RPG.items)]


## Areas in the order a breadth-first walk from here meets them, through doors that are there now.
func _reachable_order() -> Array:
	var areas: Dictionary = lvl.data["areas"] if "data" in lvl else {}
	if areas.is_empty():
		areas = JSON.parse_string(FileAccess.get_file_as_string("res://data/gssm_level.json"))["areas"]
	var seen := [lvl.area_id]
	var q := [lvl.area_id]
	while not q.is_empty():
		var a: String = q.pop_front()
		for t: Dictionary in areas[a]["things"]:
			if not _door_open(t):
				continue
			var to := String(t["to"]).get_slice(":", 0)
			if not seen.has(to) and areas.has(to):
				seen.append(to)
				q.append(to)
		for to: String in PORTALS.get(a, {}):
			if not seen.has(to) and _portal_ok(areas, a, PORTALS[a][to]):
				seen.append(to)
				q.append(to)
	return seen


## A door you can actually go through now: there, and no "holds" line that would stop you.
func _door_open(t: Dictionary) -> bool:
	if t["kind"] != "door" or not t.has("to") or not lvl._present(t):
		return false
	for h: Dictionary in t.get("holds", []):
		if h.has("if") and not RPG.has_flag(String(h["if"])):
			continue
		var until = h["until"]
		var met := false
		for f in (until if until is Array else [until]):
			met = met or RPG.has_flag(String(f))
		# a hold that sets its own "until" flag only stops you once
		if not met and String(h.get("set", "")) not in (until if until is Array else [until]):
			return false
	return true


## A non-door route (inspect that moves you) whose thing is there right now.
func _portal_ok(areas: Dictionary, a: String, id: String) -> bool:
	for t: Dictionary in areas[a]["things"]:
		if t["id"] == id:
			if t.has("if") and not RPG.has_flag(String(t["if"])):
				return false
			if t.has("unless") and RPG.has_flag(String(t["unless"])):
				return false
			return true
	return false


func _path_to(target: String) -> Array:
	var areas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/gssm_level.json"))["areas"]
	var prev := {lvl.area_id: ""}
	var q := [lvl.area_id]
	while not q.is_empty():
		var a: String = q.pop_front()
		if a == target:
			break
		for t: Dictionary in areas[a]["things"]:
			if not _door_open(t):
				continue
			var to := String(t["to"]).get_slice(":", 0)
			if not prev.has(to):
				prev[to] = [a, t["id"]]
				q.append(to)
		for to: String in PORTALS.get(a, {}):
			if not prev.has(to) and _portal_ok(areas, a, PORTALS[a][to]):
				prev[to] = [a, PORTALS[a][to]]
				q.append(to)
	if not prev.has(target):
		return []
	var steps := []
	var cur := target
	while cur != lvl.area_id:
		steps.push_front(prev[cur][1])
		cur = prev[cur][0]
	return steps


func _go_to_area(target: String) -> bool:
	var tries := 0
	var fails := 0
	while lvl.area_id != target and tries < 20:
		tries += 1
		var steps := _path_to(target)
		if steps.is_empty():
			return false
		var door_id: String = steps[0]
		var from: String = lvl.area_id
		var px: float = lvl.player.position.x
		await _use_thing(door_id)
		await _handle(8.0)
		if not _scene_ok():
			return false
		if lvl.area_id == from:
			# a trigger on the way (the tunnel's rumble) stops the walk: keep going unless we're stuck
			if absf(lvl.player.position.x - px) < 4.0:
				fails += 1
			if fails >= 3:
				_note("DOOR %s in %s didn't take us through" % [door_id, from])
				_shot("door_stuck")
				return false
	return lvl.area_id == target


func _thing(id: String) -> Dictionary:
	for t: Dictionary in lvl.area["things"]:
		if t["id"] == id and lvl._present(t):
			return t
	return {}


## Walks to the thing (or right onto it for doors and seamless exits) and presses E.
func _use_thing(id: String) -> void:
	var t := _thing(id)
	if t.is_empty():
		return
	var seamless: bool = lvl._seamless(t)
	var target := float(t["x"])
	if seamless:
		target += (60.0 if target > lvl.player.position.x else -60.0)
	await _walk_x(target, id)
	if lvl.busy:
		return
	if not seamless and not lvl._near.is_empty() and lvl._near["id"] == id:
		await _tap(KEY_E)
		await _wait(0.4)


## Walks toward x, stopping when something starts (a trigger, a battle) or when the thing is in reach.
func _walk_x(x: float, stop_at_id := "") -> void:
	var timeout := 25.0
	while timeout > 0.0:
		if lvl.busy or not lvl.player.controllable:
			break
		var px: float = lvl.player.position.x
		if stop_at_id != "" and not lvl._near.is_empty() and lvl._near["id"] == stop_at_id and absf(px - x) < 30.0:
			break
		if absf(px - x) < 12.0:
			break
		var key := KEY_D if x > px else KEY_A
		var other := KEY_A if key == KEY_D else KEY_D
		_release(other)
		_press(key)
		var before := px
		await _wait(0.1)
		timeout -= 0.1
		if absf(lvl.player.position.x - before) < 0.5 and not lvl.busy:
			# blocked (room edge, a wall line)
			_release(key)
			await _wait(0.2)
			if absf(lvl.player.position.x - before) < 0.5:
				break
	_release(KEY_A)
	_release(KEY_D)
	await _wait(0.15)


## One room: walk it end to end, then use every usable thing once per change of state.
func _work_room() -> void:
	var room: String = lvl.area_id
	_note("WORK %s" % room)
	_shot("room_" + room)
	await _handle(6.0)
	# walk past every trigger that's still waiting (not to the edges: those can be exits)
	for t: Dictionary in lvl.area["things"]:
		if t["kind"] != "trigger" or not lvl._present(t) or lvl._searched.has(t["id"]) or t.has("far_from") or t.has("away"):
			continue
		var tx := float(lvl._trigger_x.get(t["id"], t.get("x", 0.0)))
		if tx > 50000.0 or tx < -50000.0:
			continue
		_visits["trig/%s/%s" % [room, t["id"]]] = true
		var left := String(t.get("dir", "right")) == "left"
		tx = clampf(tx + (-30.0 if left else 30.0), lvl._room_left() + 20.0, lvl._room_right() - 20.0)
		await _walk_x(tx)
		await _handle(10.0)
		if lvl.area_id != room or not _scene_ok():
			return
	# battles that start when you walk past them
	for t: Dictionary in lvl.area["things"]:
		if t["kind"] == "battle" and lvl._present(t) and not lvl._done(t) and absf(float(t["x"])) < 50000.0:
			await _walk_x(maxf(float(t["x"]) - 20.0, lvl._room_left() + 10.0))
			await _handle(10.0)
			if lvl.area_id != room or not _scene_ok():
				return
	var guard := 0
	while guard < 40 and _time_left():
		guard += 1
		var picked := {}
		var sig := _items_sig()
		for t: Dictionary in lvl.area["things"]:
			if not lvl._present(t) or _held_back(t) or t["kind"] in ["door", "trigger", "battle", "npc", "pass_ball"]:
				continue
			if t["kind"] == "hidden" and not lvl._seen(t):
				continue
			if not lvl._usable(t) and t["kind"] != "hidden":
				continue
			if t["kind"] in ["loot", "hidden"] and lvl._done(t):
				continue
			var vk := "used/%s/%s@%s" % [room, t["id"], sig]
			var uses := int(_visits.get("n/%s/%s@%s" % [room, t["id"], _items_sig()], 0))
			if _visits.has(vk) or uses >= 3:
				continue
			_visits["n/%s/%s@%s" % [room, t["id"], _items_sig()]] = uses + 1
			picked = t
			_visits[vk] = true
			_visits["used/%s/%s" % [room, t["id"]]] = true
			break
		if picked.is_empty():
			# hidden things nobody noticed: crouch on each spot
			for t: Dictionary in lvl.area["things"]:
				if lvl._present(t) and t["kind"] == "hidden" and not lvl._seen(t) and not _visits.has("crouch/%s/%s" % [room, t["id"]]):
					_visits["crouch/%s/%s" % [room, t["id"]]] = true
					await _walk_x(float(t["x"]))
					_press(KEY_S)
					await _wait(0.6)
					_release(KEY_S)
					await _handle(8.0)
					if lvl._seen(t):
						_note("CROUCH found %s/%s" % [room, t["id"]])
			break
		_note("USE %s/%s (%s)" % [room, picked["id"], picked["kind"]])
		await _use_thing(picked["id"])
		await _handle(30.0)
		if lvl.area_id != room or not _scene_ok():
			return
	# talk to each follower once per room
	for f in lvl.followers:
		var fk := "talk/%s/%s@%s" % [room, f.id, _state_sig()]
		if _visits.has(fk) or not is_instance_valid(f):
			continue
		_visits[fk] = true
		await _walk_x(f.position.x + 30.0)
		if lvl._near.is_empty() and lvl._near_friend == f:
			await _tap(KEY_E)
			await _handle(10.0)


# --- handling whatever is going on ----------------------------------------------------------

## Deals with talk, questions, rolls, battles, menus and cut scenes until the player can walk again
## (and has for `settle` seconds of nothing happening, up to a long cap).
func _handle(settle := 4.0) -> void:
	var calm := 0.0
	var stuck := 0.0
	var total := 0.0
	while total < 900.0:
		if not _scene_ok():
			# a scene change away from the level (game over, chapter end): note it and let it run
			await _wait(1.0)
			total += 1.0
			if total > 30.0:
				return
			continue
		var b := _battle()
		if b:
			await _fight(b)
			calm = 0.0
			continue
		var tb: Node = lvl._talk_box
		var dice := _dice()
		var free: bool = not lvl.busy and lvl.player.controllable and not tb.is_open and not _menu_open()
		if free:
			calm += 0.1
			stuck = 0.0
			if calm >= minf(settle, 1.0):
				return
			await _wait(0.1)
			total += 0.1
			continue
		calm = 0.0
		if tb.is_open:
			stuck = 0.0
			if tb.typing():
				await _wait(0.1)
			else:
				await _wait(0.25)
				await _tap(KEY_E)
				await _wait(0.1)
			total += 0.35
			continue
		if dice and dice._ask_open:
			await _wait(0.4)
			# CH1_PICK="QUESTION PART=OPTION;...": pick that option instead of the first
			for rule in OS.get_environment("CH1_PICK").split(";", false):
				if dice._ask_q.text.contains(rule.get_slice("=", 0)):
					var want: int = dice._ask_names.find(rule.get_slice("=", 1))
					for i in maxi(want, 0):
						await _tap(KEY_D)
			await _tap(KEY_E)   # first option (or the picked one)
			await _wait(0.3)
			total += 0.7
			continue
		if _menu_open():
			await _menu_step()
			total += 0.5
			continue
		# a cut scene, a die rolling, something else: wait, and poke it if it stays like this
		stuck += 0.2
		await _wait(0.2)
		total += 0.2
		if stuck > 2.0 and fmod(stuck, 2.0) < 0.2:
			await _tap(KEY_TAB)   # "PRESS TAB TO OPEN THE MENU" (the level-up lesson)
		if stuck > 6.0 and fmod(stuck, 3.0) < 0.2:
			if _stuck_shots < 400:
				_stuck_shots += 1
				_shot("busy")
			await _tap(KEY_E)
		if stuck > 45.0 and fmod(stuck, 10.0) < 0.2:
			_note("STUCK %.0fs in %s: %s" % [stuck, lvl.area_id, _ui_summary()])
			await _tap(KEY_ENTER)
			await _tap(KEY_ESCAPE)
		if stuck > 180.0:
			_note("GAVE UP waiting in %s: %s" % [lvl.area_id, _ui_summary()])
			_shot("gave_up")
			return


func _ui_summary() -> String:
	var out := []
	for c in lvl.get_children():
		if c is CanvasLayer and c.visible and c.get_script():
			out.append(String(c.get_script().resource_path).get_file())
	return ", ".join(out)


func _menu_open() -> bool:
	for c in lvl.get_children():
		if c.get_script() == lvl.GAME_MENU:
			return true
		var s: Script = c.get_script()
		if s and String(s.resource_path).get_file() in ["shop_menu.gd", "pin_pad.gd", "computer_quiz.gd", "spirit_pick.gd", "spell_prep.gd"]:
			if not (c is CanvasItem) or c.visible or (c is CanvasLayer and c.visible):
				return true
	return false


## Game menu (level-up tutorials) and the special screens: a few sensible presses each.
func _menu_step() -> void:
	for c in lvl.get_children():
		var s: Script = c.get_script()
		if s == null:
			continue
		var f := String(s.resource_path).get_file()
		if s == lvl.GAME_MENU:
			await _menu_drive(c)
			return
		if f in ["shop_menu.gd", "pin_pad.gd", "computer_quiz.gd", "spirit_pick.gd", "spell_prep.gd"]:
			_note("SCREEN %s" % f)
			_shot(f.get_basename())
			var n := int(_visits.get("screen/%d" % c.get_instance_id(), 0)) + 1
			_visits["screen/%d" % c.get_instance_id()] = n
			if f == "spell_prep.gd":
				# keep what's prepared, go down to DONE: START THE DAY
				for i in 5:
					await _tap(KEY_S)
				await _tap(KEY_E)
				await _wait(0.4)
				return
			if f == "shop_menu.gd" and n > 4:
				_note("SHOP leave")
				await _tap(KEY_Q)
				await _wait(0.4)
				return
			if n > 40:
				_note("SCREEN %s: still open after 40 presses, Escape" % f)
				await _tap(KEY_ESCAPE)
				await _tap(KEY_Q)
				await _wait(0.4)
				return
			await _tap(KEY_E)
			await _wait(0.4)
			return


## Level-up lessons and LEVEL UP: open whoever has points, go into their stats, put every point
## in (W, D to the next stat when one is full), confirm, back out.
func _menu_drive(m: Node) -> void:
	var ids: Array = m._party_ids()
	_shot("menu")
	if m._page == "":
		if m._tab != 0:
			await _tap(KEY_A)
		elif m._index < ids.size() and RPG.points_of(ids[m._index]) > 0:
			_note("MENU open %s's page" % ids[m._index])
			await _tap(KEY_E)
		elif RPG.any_level_up():
			await _tap(KEY_S)
		else:
			_note("MENU close")
			await _tap(KEY_ESCAPE)
	elif m._focus == "":
		await _tap(KEY_E if RPG.points_of(m._page) > 0 else KEY_ESCAPE)
	elif m._focus == "stats" and RPG.points_of(m._page) > 0:
		var used := 0
		for k in m._pending:
			used += int(m._pending[k])
		if used < RPG.points_of(m._page):
			await _tap(KEY_W)
			var used2 := 0
			for k in m._pending:
				used2 += int(m._pending[k])
			if used2 == used:
				await _tap(KEY_D)
		else:
			_note("MENU %s spends %s" % [m._page, m._pending])
			await _tap(KEY_E)
	else:
		await _tap(KEY_ESCAPE)
	await _wait(0.25)


# --- battles --------------------------------------------------------------------------------

func _battle() -> Node:
	for c in lvl.get_children():
		if c.get_script() == lvl.BATTLE and is_instance_valid(c):
			return c
	return null


func _fight(b: Node) -> void:
	_note("BATTLE start in %s" % lvl.area_id)
	var boosted := false
	var t := 0.0
	var next_shot := 2.0
	while t < 600.0 and is_instance_valid(b) and b.is_inside_tree():
		if not boosted and not b.party.is_empty():
			boosted = true
			_note("BATTLE party %s vs %s" % [b.party.map(func(p): return "%s %d/%d" % [p["id"], p["hp"], p["max"]]), b.enemies.map(func(e): return "%s %d" % [e["id"], e["hp"]])])
			for p: Dictionary in b.party:
				p["hp"] = 60
				p["max"] = 60
				p["atk"] = 25
		if t >= next_shot:
			next_shot = t + 4.0
			_shot("battle")
		if lvl._talk_box.is_open:
			await _wait(0.3)
			await _tap(KEY_E)
			t += 0.3
			continue
		var dice := _dice()
		if dice and dice._ask_open:
			await _tap(KEY_E)
			t += 0.1
			continue
		if "_choosing" in b and b._choosing == "menu" and not b._options.is_empty() and b._options[b._index].has("blocked"):
			for i in 3:
				await _tap(KEY_Q)
				await _wait(0.1)
			await _tap(KEY_S)
			await _tap(KEY_S)
		await _tap(KEY_E)
		await _wait(0.12)
		t += 0.2
	_note("BATTLE over in %s (%.0fs)" % [lvl.area_id if is_instance_valid(lvl) else "?", t])
	if t >= 600.0:
		_shot("battle_timeout")


# --- input and shots ------------------------------------------------------------------------

func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	_n += 1
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	img.save_jpg("%s/%05d_%s.jpg" % [shots, _n, name], 0.8)


func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _press(code: Key) -> void:
	_key(code, true)


func _release(code: Key) -> void:
	_key(code, false)


func _tap(code: Key) -> void:
	_press(code)
	await _wait(0.06)
	_release(code)
	await _wait(0.04)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
