extends SceneTree
## Dev only: shows the battle's LOOT FOUND box on its own (two pages' worth of items) and saves a
## screenshot of each page.   godot --path game4 -s res://scripts/dev/loot_shot.gd -- --shots=/tmp/x
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true
	# a battle that skips its own setup, so only the loot box is drawn
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n'
	sub.reload()
	var bt: CanvasLayer = sub.new()
	root.add_child(bt)
	var found := [["Small Health Potion", 2, ""], ["Silver", 4, ""], ["Shiny Silver Whistle", 1, ""],
		["Coach O'Connor's Key Ring", 1, ""], ["Arrow", 3, "(recovered)"], ["Banana", 2, ""],
		["Power Cell", 1, ""], ["Greyson's Note", 1, ""]]
	bt._loot_screen(found)
	for i in 2:
		await create_timer(0.8).timeout
		root.get_viewport().get_texture().get_image().save_png("%s/loot_%d.png" % [out, i])
		await create_timer(0.8).timeout
	quit()
