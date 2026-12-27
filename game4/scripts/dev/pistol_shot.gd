extends SceneTree
## Dev only: Greyson's pistol fired twice in the Mother Goblin fight (2 rounds -> 1 -> EMPTY), then
## thrown once empty. Saves a frame every 1/30 s of the first shot and stills of the rest.
##   godot --path game4 -s res://scripts/dev/pistol_shot.gd -- --shots=DIR [--who=joseph|ben|sanjeev]
func _initialize() -> void:
	_go.call_deferred()


var out := "/tmp"


func _go() -> void:
	var who := "ben"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		if a.begins_with("--who="):
			who = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true   # saves go to save_autopilot.cfg, never the real save
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	rpg.add_item("Pistol", 1)
	rpg.pistol_rounds = 2
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"%s\"\nvar player: Node\n" % who
	lv.reload()
	var level: Node = lv.new()
	level.player = lv.new()
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"]["tunnel_goblins"]\n\t_build()\n\t_setup()\n'
	sub.reload()
	var bt = sub.new()
	bt.level = level
	root.add_child(bt)
	await create_timer(1.5).timeout
	var shooter: Dictionary = bt.party[0]
	for c in bt.party:
		if c["id"] == who:
			shooter = c
	var foe: Dictionary = bt.enemies[0]
	for e in bt.enemies:
		e["max"] = 60
		e["hp"] = 60
	print("shooter ", shooter["id"], " target ", foe["id"], " label ", rpg.item_label("Pistol"))
	_save("0_before")
	# the first shot, frame by frame
	var done := [false]
	var run := func() -> void:
		await bt._pistol_shot(shooter, foe, 15)
		done[0] = true
	run.call()
	var i := 0
	while not done[0] and i < 120:
		await create_timer(1.0 / 30.0).timeout
		_save("1_shot_%03d" % i)
		i += 1
	print("after shot 1: ", rpg.item_label("Pistol"), " rounds ", rpg.pistol_rounds, " hp ", foe["hp"], " desc: ", rpg.item_desc("Pistol") if rpg.has_method("item_desc") else "")
	await create_timer(1.0).timeout
	await bt._pistol_shot(shooter, foe, 15)
	print("after shot 2: ", rpg.item_label("Pistol"), " rounds ", rpg.pistol_rounds, " hp ", foe["hp"], " items ", rpg.items)
	_save("2_empty")
	quit()


func _save(name: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.9)
