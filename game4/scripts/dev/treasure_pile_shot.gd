extends SceneTree
## Dev only: frames of the mother goblin blowing up into her treasure pile.
##   godot --path game4 -s res://scripts/dev/treasure_pile_shot.gd -- --shots=DIR
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"joseph\"\nvar player: Node\nfunc say_lines(_l) -> void:\n\tawait get_tree().create_timer(0.2).timeout\n"
	lv.reload()
	var level: Node = lv.new()
	level.player = lv.new()
	root.add_child(level)
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"]["mother_goblin"]\n\t_build()\n\t_setup()\n'
	sub.reload()
	var bt = sub.new()
	bt.level = level
	root.add_child(bt)
	await create_timer(0.5).timeout
	bt._explode_into_treasure()
	var t := 0.0
	var i := 0
	while t < 4.2:
		await create_timer(0.15).timeout
		t += 0.15
		root.get_viewport().get_texture().get_image().save_png("%s/pile_%02d.png" % [out, i])
		i += 1
	quit()
