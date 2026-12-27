extends SceneTree
## Dev only: VISOR LASER played in the lab fight, a frame saved every 50 ms (for a preview GIF).
##   godot --path game4 -s res://scripts/dev/visor_laser_shot.gd -- --shots=/tmp/x

var out := "/tmp"
var bt
var n := 0
var rolling := true


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	rpg.set_flag(rpg.KIRTI_FLAG)
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"joseph\"\nvar player: Node\nfunc say_lines(_l) -> void:\n\tawait get_tree().process_frame\n"
	lv.reload()
	var level: Node = lv.new()
	level.player = lv.new()
	root.add_child(level)
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"]["lab_bots"]\n\t_build()\n\t_setup()\n'
	sub.reload()
	bt = sub.new()
	bt.level = level
	root.add_child(bt)
	await create_timer(1.0).timeout
	var jo: Dictionary = bt._member("joseph")
	bt._current = jo
	var act: Dictionary = rpg.stats["kirtinator"]["moves"][1]
	var target: Dictionary = bt.enemies[0]
	_roll()
	await bt._do_party_action(jo, act, target)
	await create_timer(0.3).timeout
	rolling = false
	print("frames ", n, " hp ", target["hp"], "/", target["max"])
	quit()


func _roll() -> void:
	while rolling:
		await create_timer(0.05).timeout
		root.get_viewport().get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [out, n], 0.85)
		n += 1
