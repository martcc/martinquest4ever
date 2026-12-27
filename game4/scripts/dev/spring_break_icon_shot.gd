extends SceneTree
## Dev only: SPRING BREAK's icon on the fighters' HP tags and party cards, after the spell (one still). A stand-in level, the goblins of the blue room.
##   godot --path game4 -s res://scripts/dev/spring_break_icon_shot.gd -- --shots=DIR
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
	# SPRING BREAK: the icon shows on every fighter's HP tag and on the party cards
	await bt._spring_break(sj)
	bt._refresh()
	await create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/spring_break_icons.png" % out)
	for c in bt.party:
		print(c["id"], " effects ", c.get("effects", []).map(func(e): return e["kind"]))
	quit()
