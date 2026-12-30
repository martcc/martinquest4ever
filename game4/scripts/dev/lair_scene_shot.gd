extends SceneTree
## Dev only: the Goodwill lair's end scene (Mirror Mary walks in, the beatdown, Jorja walks in and
## stabs him) without the waves or the talk box (no level, so the lines are skipped). Saves a frame
## every 0.15 s.
##   godot --path game4 -s res://scripts/dev/lair_scene_shot.gd -- --shots=DIR [--secs=40]
var out := "/tmp"
var n := 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var secs := 40.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		elif a.begins_with("--secs="):
			secs = a.get_slice("=", 1).to_float()
	root.get_node("Game").autopilot = true   # never touch the real save
	var b: CanvasLayer = load("res://scripts/brawler/brawler.gd").new()
	root.add_child(b)
	b.play(root, "goodwill_lair")
	await create_timer(3.0).timeout
	# skip the waves: the scene starts as if the last one was just cleared
	for f in b.foes:
		f.queue_free()
	b.foes.clear()
	b.wave_i = (b.stage["waves"] as Array).size() - 1
	b.wave_on = true
	var t := 0.0
	while t < secs:
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/s_%04d.png" % [out, n])
		n += 1
		await create_timer(0.15).timeout
		t += 0.15
	quit()
