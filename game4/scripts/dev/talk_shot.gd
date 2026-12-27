extends SceneTree
## Dev only: the talk box and the choice box in the NIGHT SHIFT look, over a world screenshot.
##   godot --path game4 -s res://scripts/dev/talk_shot.gd -- --shots=DIR [--bg=world.png]

var out_dir := "/tmp"


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var bg := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out_dir = a.get_slice("=", 1)
		elif a.begins_with("--bg="):
			bg = a.get_slice("=", 1)
	if bg != "":
		var l := CanvasLayer.new()
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(Image.load_from_file(bg))
		tr.size = Vector2(1024, 600)
		l.add_child(tr)
		root.add_child(l)
	var tb = load("res://scripts/ui/talk_box.gd").new()
	root.add_child(tb)
	await process_frame
	tb.say("KEVIUS", Color.WHITE, "Like... a year? You guys DO know [b]I'm a Junior[/b], right?", 1.0, "kevius")
	await create_timer(2.6).timeout
	_save("talk_1")
	var cb = load("res://scripts/ui/choice_box.gd").new()
	root.add_child(cb)
	cb.choose(["What happened in the gym last night?", "Have you seen Coach O'Connor anywhere? He was here a minute ago and he left his whistle on the bleachers.", "Never mind."])
	await create_timer(0.4).timeout
	_save("talk_2")
	quit()


func _save(name: String) -> void:
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, name])
