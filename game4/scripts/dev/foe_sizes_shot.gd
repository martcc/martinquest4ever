extends SceneTree
## Dev only: every beat 'em up foe in every one of its animations, side by side on one floor line, as the
## game draws them (brawl_fighter.gd), so a size jump between animations shows at a glance.
##   godot --path game4 -s res://scripts/dev/foe_sizes_shot.gd -- --shots=DIR [--foe=titan]
const FIGHTER := preload("res://scripts/brawler/brawl_fighter.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.trim_prefix("--shots=")
		elif a.begins_with("--foe="):
			only = a.trim_prefix("--foe=")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/brawler.json"))
	var foes: Dictionary = data["foes"]
	for key: String in foes:
		if only != "" and key != only:
			continue
		var holder := Node2D.new()   # the whole row shrunk to fit the window
		root.add_child(holder)
		var bg := ColorRect.new()
		bg.color = Color(0.35, 0.32, 0.3)
		bg.size = Vector2(4000, 600)
		holder.add_child(bg)
		var f := FIGHTER.new()
		f.setup(key, foes[key])
		var names: Array = []
		for n in f.sprite.sprite_frames.get_animation_names():
			names.append(String(n))
		names.sort()
		f.queue_free()
		var nodes: Array = []
		var x := 150.0
		for n: String in names:
			var c := FIGHTER.new()
			c.setup(key, foes[key])
			holder.add_child(c)
			c.position = Vector2(x, 520)
			c.sprite.play(StringName(n))
			c.sprite.pause()
			c.sprite.frame = c.sprite.sprite_frames.get_frame_count(StringName(n)) - 1
			var l := Label.new()
			l.text = n
			l.position = Vector2(x - 30, 540)
			holder.add_child(l)
			nodes.append(c)
			nodes.append(l)
			x += 300.0
		var line := ColorRect.new()
		line.color = Color(1, 1, 0, 0.6)
		line.size = Vector2(x, 2)
		line.position = Vector2(0, 520)
		holder.add_child(line)
		holder.scale = Vector2.ONE * minf(1.0, float(root.get_visible_rect().size.x) / x)
		for i in 4:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/sizes_%s.png" % [out, key])
		holder.queue_free()
		await process_frame
	quit()
