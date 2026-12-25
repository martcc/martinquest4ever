extends SceneTree
## Dev only: the enemy AI's choices in Dr. Monkey's real fight, scenario by scenario, printed.
##   godot --headless --path game4 -s res://scripts/dev/ai_check.gd
var bt: Node


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	lvl._enter_area("monkey_jungle", 1650.0)
	await create_timer(1.0).timeout
	lvl.start_battle_spec({"id": "dr_monkey", "battle": "dr_monkey"})
	await create_timer(4.0).timeout
	for n in root.find_children("*", "", true, false):
		if n.get("enemies") != null and n.get("party") != null and n.has_method("_enemy_turn"):
			bt = n
	for i in 300:
		if String(bt._current.get("side", "")) == "party":
			break
		await create_timer(0.2).timeout
	var e: Dictionary = bt.enemies[0]
	var all: Array = e["attacks"]
	print("PARTY: ", bt.party.map(func(p: Dictionary) -> String: return "%s hp %d/%d atk %d int %d def %d" % [p["name"], p["hp"], p["max"], p["atk"], p["int"], p["def"]]))
	_scen("fresh fight", e, func() -> void: pass)
	_scen("Ben on 2 HP", e, func() -> void: _p("ben")["hp"] = 2)
	_scen("Sanjeev dealt 14", e, func() -> void: _p("sanjeev")["dealt"] = 14)
	_scen("Sanjeev dealt 14 but guarding", e, func() -> void:
		_p("sanjeev")["dealt"] = 14
		_p("sanjeev")["guard"] = true)
	_scen("Joseph hit her last", e, func() -> void: e["hit_by"] = "joseph")
	_scen("party already -DEF", e, func() -> void:
		for p: Dictionary in bt.party:
			bt._add_effect(p, "def_down", "def_down", 2, {"def_bonus": -0.3}))
	var mg: Dictionary = root.get_node("RPG").stats["enemies"]["mother_goblin"]
	e["attacks"] = mg["attacks"]
	_scen("mother goblin moves, fresh", e, func() -> void: pass)
	_scen("mother goblin moves, Ben on 3 HP", e, func() -> void: _p("ben")["hp"] = 3)
	# a plain goblin (no "smart"): picks someone loosely at random, no ganging up on the weakest
	var gob: Dictionary = root.get_node("RPG").stats["enemies"]["goblin"]
	e["attacks"] = gob["attacks"]
	e["smart"] = false
	_scen("goblin, fresh", e, func() -> void: pass)
	_scen("goblin, Ben on 1 HP", e, func() -> void: _p("ben")["hp"] = 1)
	_scen("goblin, Joseph hit it last", e, func() -> void: e["hit_by"] = "joseph")
	_scen("goblin, another goblin already went for Ben this round", e, func() -> void:
		bt._grunt_hits["ben"] = bt.round_no)
	e["smart"] = true
	e["attacks"] = all
	# and a real turn, start to end, to make sure nothing breaks
	_reset(e)
	_p("ben")["hp"] = 2
	await bt._enemy_turn(e)
	print("REAL TURN done; Ben hp ", _p("ben")["hp"], " down ", _p("ben")["down"])
	quit()


func _p(id: String) -> Dictionary:
	for p: Dictionary in bt.party:
		if p["id"] == id:
			return p
	return {}


func _reset(e: Dictionary) -> void:
	e.erase("hit_by")
	e["cool"] = {}
	bt._grunt_hits = {}
	for p: Dictionary in bt.party:
		p["hp"] = p["max"]
		p["dealt"] = 0
		p["guard"] = false
		p["stun"] = false
		p["down"] = false
		bt._clear_effects(p)


func _scen(title: String, e: Dictionary, setup: Callable) -> void:
	var tally := {}
	for i in 200:
		_reset(e)
		setup.call()
		var plan: Dictionary = bt._pick_attack(e, bt._alive(bt.party))
		var k: String = plan["atk"]["name"] + ("" if plan["atk"].get("all", false) else " -> " + String(plan["victim"]["name"]))
		tally[k] = int(tally.get(k, 0)) + 1
	var keys := tally.keys()
	keys.sort_custom(func(a, b) -> bool: return tally[a] > tally[b])
	print("== ", title)
	for k in keys:
		print("   %3d%%  %s" % [int(tally[k]) / 2, k])
