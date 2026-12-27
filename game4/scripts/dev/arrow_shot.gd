extends SceneTree
## Dev only: frames of Ben's LONGBOW shot over the gym fight (checks the flying arrow sprite).
##   godot --path game4 -s res://scripts/dev/arrow_shot.gd -- --shots=DIR
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true   # saves go to save_autopilot.cfg, never the real save
	root.get_node("RPG").clear()
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"ben\"\nvar player: Node\n"
	lv.reload()
	var level: Node = lv.new()
	level.player = lv.new()
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"]["gym"]\n\t_build()\n\t_setup()\n'
	sub.reload()
	var bt = sub.new()
	bt.level = level
	root.add_child(bt)
	await create_timer(0.5).timeout
	var ben: Dictionary = {}
	for c in bt.party:
		if c["id"] == "ben":
			ben = c
	bt._attack_anim(ben, {"ranged": true, "kind": "physical"}, bt.enemies[0])
	await create_timer(0.48).timeout
	for k in 16:
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/arrow_%02d.png" % [out, k])
	await create_timer(0.6).timeout
	quit()
