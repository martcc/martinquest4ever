extends SceneTree
## Dev only: the temple's scene after Mickey Liu (the victory, the detransform, the fursonas, Ben and
## Joseph fading out, the walk-off, the bus) without the fight or the talk box (no level, so the lines
## are skipped). Saves a frame every 0.15 s.
##   godot --path game4 -s res://scripts/dev/fursona_scene_shot.gd -- --shots=DIR [--secs=60]
var out := "/tmp"
var n := 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var secs := 60.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		elif a.begins_with("--secs="):
			secs = a.get_slice("=", 1).to_float()
	root.get_node("Game").autopilot = true   # never touch the real save
	print("party: ", root.get_node("RPG").active_party())
	var b: CanvasLayer = load("res://scripts/brawler/brawler.gd").new()
	root.add_child(b)
	b.play(root, "temple")
	await create_timer(2.6).timeout
	b._bandage()
	b._spawn_watchers()
	b.hero.gpos = Vector2(420, 500)
	b.wave_on = true   # as if Mickey Liu just went down
	var t := 0.0
	while t < secs:
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/s_%04d.png" % [out, n])
		n += 1
		await create_timer(0.15).timeout
		t += 0.15
	quit()
