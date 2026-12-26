extends SceneTree
## Dev only: Sanjeev's three spirit spells in a fight (battle.gd _rise_from_bones, _blood_pact,
## _spring_break), filmed a frame every 0.1 s. A stand-in level, the goblins of the blue room.
##   godot --path game4 -s res://scripts/dev/spirit_spells_shot.gd -- --shots=DIR
var out := "/tmp"
var n := 0
var filming := false


func _initialize() -> void:
	_go.call_deferred()


func _film() -> void:
	while filming:
		await create_timer(0.1).timeout
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/f_%04d.png" % [out, n])
		n += 1


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"sanjeev\"\nvar player: Node\n"
	lv.reload()
	var level: Node = lv.new()
	level.player = lv.new()
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"]["blue_room_goblins"]\n\t_build()\n\t_setup()\n'
	sub.reload()
	var bt = sub.new()
	bt.level = level
	root.add_child(bt)
	await create_timer(0.5).timeout
	var sj: Dictionary = {}
	for c in bt.party:
		if c["id"] == "sanjeev":
			sj = c
	var ben: Dictionary = {}
	for c in bt.party:
		if c["id"] == "ben":
			ben = c
	bt._refresh()
	filming = true
	_film()
	# RISE FROM BONES on Ben, knocked out first
	ben["hp"] = 0
	ben["down"] = true
	(ben["node"]).knock_down()
	await create_timer(1.0).timeout
	await bt._rise_from_bones(sj, ben)
	print("ben hp ", ben["hp"], "/", ben["max"], " down ", ben["down"])
	# BLOOD PACT on a goblin
	var gob: Dictionary = bt.enemies[1]
	var before := [int(sj["hp"]), int(gob["hp"])]
	await bt._blood_pact(sj, gob)
	print("pact ", before, " -> ", [sj["hp"], gob["hp"]])
	# SPRING BREAK, then a hit from Ben shows double
	await bt._spring_break(sj)
	var plain: int = bt._damage(4, 2, gob, false, 0, {})
	var doubled: int = bt._damage(4, 2, gob, false, 0, ben)
	print("spring break dmg ", plain, " -> ", doubled)
	await create_timer(0.8).timeout
	filming = false
	quit()
